import datetime

import uvicorn
from fastapi import HTTPException
from pydantic import BaseModel, Field

from comun import TODOS, Bd, config, crear_app, limpiar, requiere

bd = Bd(config("BD_USUARIO_CATALOGO", "logistica1"), config("BD_PASS_CATALOGO", "AhiVieneElCamion#88"))
app = crear_app("catalogo-service", bd)

LOGISTICA = ("logistica", "admin")


class NuevaCorrida(BaseModel):
    fecha: datetime.date
    hora_salida: str = Field(pattern=r"^\d{2}:\d{2}(:\d{2})?$")
    hora_llegada: str = Field(pattern=r"^\d{2}:\d{2}(:\d{2})?$")
    precio_base: float = Field(gt=0)
    id_ruta: int
    id_autobus: int
    id_conductor: int


class CambioEstado(BaseModel):
    estado: str


@app.get("/corridas")
def corridas_disponibles(origen: str = "", destino: str = "", fecha: str = "", usuario=requiere(*TODOS)):
    sql = "SELECT * FROM v_corridas_disponibles WHERE 1=1"
    params = []
    if origen:
        sql += " AND ciudad_origen = %s"
        params.append(origen)
    if destino:
        sql += " AND ciudad_destino = %s"
        params.append(destino)
    if fecha:
        sql += " AND fecha = %s"
        params.append(fecha)
    return bd.consultar(sql + " ORDER BY fecha, hora_salida", params)


@app.get("/corridas/todas")
def todas_las_corridas(usuario=requiere(*TODOS)):
    return bd.consultar("SELECT * FROM v_corridas_detalle ORDER BY fecha DESC, hora_salida DESC")


@app.get("/ciudades")
def ciudades(usuario=requiere(*TODOS)):
    return bd.consultar("SELECT id_ciudad, nombre, entidad_fed FROM CIUDAD ORDER BY nombre")


@app.get("/corridas/{id_corrida}")
def detalle_corrida(id_corrida: int, usuario=requiere(*TODOS)):
    con = bd.conectar()
    try:
        with con.cursor() as cur:
            cur.execute("SELECT * FROM v_corridas_detalle WHERE id_corrida = %s", (id_corrida,))
            fila = cur.fetchone()
            if not fila:
                raise HTTPException(404, f"No existe la corrida {id_corrida}")
            corrida = limpiar(fila)
            cur.execute(
                "SELECT num_asiento FROM BOLETO WHERE id_corrida = %s AND estado <> 'Cancelado' ORDER BY num_asiento",
                (id_corrida,),
            )
            corrida["asientos_ocupados"] = [f["num_asiento"] for f in cur.fetchall()]
            cur.execute(
                "SELECT id_tipo, nombre, porcentaje_descuento, "
                "ROUND(%s * (1 - porcentaje_descuento / 100), 2) AS precio "
                "FROM TIPO_PASAJERO ORDER BY id_tipo",
                (corrida["precio_base"],),
            )
            corrida["precios"] = [limpiar(f) for f in cur.fetchall()]
        return corrida
    finally:
        con.close()


@app.get("/opciones")
def opciones_para_programar(usuario=requiere(*TODOS)):
    return {
        "rutas": bd.consultar("SELECT id_ruta, nombre_ruta, duracion_aprox, distancia_km FROM RUTA ORDER BY nombre_ruta"),
        "autobuses": bd.consultar("SELECT id_autobus, placa, modelo, clase, capacidad FROM AUTOBUS ORDER BY placa"),
        "conductores": bd.consultar("SELECT id_conductor, nombre, num_licencia FROM CONDUCTOR ORDER BY nombre"),
    }


@app.post("/corridas")
def programar_corrida(c: NuevaCorrida, usuario=requiere(*LOGISTICA)):
    con = bd.conectar()
    try:
        with con.cursor() as cur:
            cur.execute(
                "INSERT INTO CORRIDA (fecha, hora_salida, hora_llegada, precio_base, estado, id_ruta, id_autobus, id_conductor) "
                "VALUES (%s, %s, %s, %s, 'Programada', %s, %s, %s)",
                (c.fecha, c.hora_salida, c.hora_llegada, c.precio_base, c.id_ruta, c.id_autobus, c.id_conductor),
            )
            nuevo = cur.lastrowid
        con.commit()
    finally:
        con.close()
    return detalle_corrida(nuevo, usuario)


@app.post("/corridas/{id_corrida}/estado")
def cambiar_estado(id_corrida: int, cambio: CambioEstado, usuario=requiere(*LOGISTICA)):
    if cambio.estado not in ("Programada", "En curso", "Finalizada", "Cancelada"):
        raise HTTPException(400, "Estado no valido")
    con = bd.conectar()
    try:
        with con.cursor() as cur:
            cur.execute("UPDATE CORRIDA SET estado = %s WHERE id_corrida = %s", (cambio.estado, id_corrida))
            if cur.rowcount == 0:
                cur.execute("SELECT 1 FROM CORRIDA WHERE id_corrida = %s", (id_corrida,))
                if not cur.fetchone():
                    raise HTTPException(404, f"No existe la corrida {id_corrida}")
        con.commit()
    finally:
        con.close()
    return detalle_corrida(id_corrida, usuario)


if __name__ == "__main__":
    uvicorn.run(app, host="127.0.0.1", port=int(config("PUERTO_CATALOGO", "8001")), log_level="warning")
