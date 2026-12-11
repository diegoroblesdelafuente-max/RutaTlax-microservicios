import datetime
import decimal
import os
import platform
import time
from pathlib import Path

import jwt
import pymysql
from fastapi import Depends, FastAPI, Header, HTTPException, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse


def _cargar_config():
    valores = {}
    carpeta = Path.cwd()
    for _ in range(4):
        f = carpeta / "config.env"
        if f.is_file():
            for linea in f.read_text(encoding="utf-8").splitlines():
                linea = linea.strip()
                if linea and not linea.startswith("#") and "=" in linea:
                    k, v = linea.split("=", 1)
                    valores[k.strip()] = v.strip()
            break
        carpeta = carpeta.parent
    return valores


_CONFIG = _cargar_config()


def config(clave, defecto=None):
    return os.environ.get(clave) or _CONFIG.get(clave, defecto)


JWT_SECRETO = config("JWT_SECRETO", "nadie-se-sabe-esta-llave-ni-yo-xd-2026")
TODOS = {"admin", "gerente", "taquilla", "logistica"}


class Bd:
    def __init__(self, usuario, contrasena):
        self.usuario = usuario
        self.contrasena = contrasena

    def conectar(self):
        return pymysql.connect(
            host=config("BD_HOST", "127.0.0.1"),
            port=int(config("BD_PUERTO", "3306")),
            user=self.usuario,
            password=self.contrasena,
            database=config("BD_NOMBRE", "boletos_autobus"),
            charset="utf8mb4",
            cursorclass=pymysql.cursors.DictCursor,
            connect_timeout=5,
        )

    def consultar(self, sql, params=None):
        con = self.conectar()
        try:
            with con.cursor() as cur:
                cur.execute(sql, params)
                return [limpiar(f) for f in cur.fetchall()]
        finally:
            con.close()


def limpiar(fila):
    r = {}
    for k, v in fila.items():
        if isinstance(v, decimal.Decimal):
            v = float(v)
        elif isinstance(v, datetime.datetime):
            v = v.strftime("%Y-%m-%d %H:%M:%S")
        elif isinstance(v, datetime.date):
            v = v.isoformat()
        elif isinstance(v, datetime.timedelta):
            s = int(v.total_seconds())
            v = f"{s // 3600:02d}:{s % 3600 // 60:02d}:{s % 60:02d}"
        r[k] = v
    return r


def requiere(*roles):
    permitidos = set(roles)

    def verificar(authorization: str = Header(default=None)):
        if not authorization or not authorization.startswith("Bearer "):
            raise HTTPException(401, "Falta el token de sesion")
        try:
            datos = jwt.decode(authorization[7:].strip(), JWT_SECRETO, algorithms=["HS256"])
        except jwt.ExpiredSignatureError:
            raise HTTPException(401, "La sesion expiro, vuelve a iniciar sesion")
        except jwt.InvalidTokenError:
            raise HTTPException(401, "Token no valido")
        if datos.get("rol") not in permitidos:
            raise HTTPException(403, f"Tu rol ({datos.get('rol')}) no tiene permiso para esta operacion")
        return datos

    return Depends(verificar)


def _mensaje_sql(e):
    codigo = e.args[0] if e.args else 0
    texto = e.args[1] if len(e.args) > 1 else str(e)
    if codigo in (1142, 1143, 1370):
        return 403, f"La base de datos nego el permiso: {texto}"
    if codigo == 3819:
        return 409, f"Dato rechazado por una regla de la base: {texto}"
    if codigo == 1062:
        return 409, "Ese registro ya existe (dato duplicado)"
    if codigo in (1644, 1048, 1406, 1265, 1366, 1292, 1452, 1451):
        return 409, texto
    if codigo in (1045, 2003, 2013):
        return 503, f"No se pudo conectar a MySQL: {texto}"
    return 500, texto


def crear_app(nombre, bd):
    app = FastAPI(title=nombre)
    lenguaje = f"Python {platform.python_version()}"

    @app.middleware("http")
    async def registrar(request: Request, call_next):
        t0 = time.perf_counter()
        resp = await call_next(request)
        hora = datetime.datetime.now().strftime("%H:%M:%S")
        ms = int((time.perf_counter() - t0) * 1000)
        print(f"[{hora}] [{nombre}] {request.method} {request.url.path} -> {resp.status_code} ({ms} ms)", flush=True)
        return resp

    @app.exception_handler(pymysql.MySQLError)
    async def error_mysql(request: Request, e: pymysql.MySQLError):
        estado, mensaje = _mensaje_sql(e)
        return JSONResponse({"error": mensaje}, status_code=estado)

    @app.exception_handler(HTTPException)
    async def error_http(request: Request, e: HTTPException):
        return JSONResponse({"error": e.detail}, status_code=e.status_code)

    @app.exception_handler(RequestValidationError)
    async def error_validacion(request: Request, e: RequestValidationError):
        campos = ", ".join(str(x["loc"][-1]) for x in e.errors())
        return JSONResponse({"error": f"Datos incompletos o no validos: {campos}"}, status_code=400)

    @app.exception_handler(Exception)
    async def error_general(request: Request, e: Exception):
        return JSONResponse({"error": f"Error interno: {e}"}, status_code=500)

    @app.get("/salud")
    def salud():
        return {"servicio": nombre, "estado": "OK", "lenguaje": lenguaje}

    print(f"[{nombre}] conectando a MySQL como {bd.usuario}", flush=True)
    return app
