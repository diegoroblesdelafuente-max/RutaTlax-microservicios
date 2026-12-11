import random
from typing import Optional

import uvicorn
from fastapi import HTTPException
from pydantic import BaseModel, Field

from comun import Bd, config, crear_app, limpiar, requiere

bd = Bd(config("BD_USUARIO_PAGOS", "taquilla1"), config("BD_PASS_PAGOS", "ChambeaNoLlores#2026"))
app = crear_app("pagos-service", bd)

COBRAN = ("taquilla", "admin")
CONSULTAN = ("taquilla", "gerente", "admin")


class Pago(BaseModel):
    folio: int
    metodo: str
    monto: float = Field(gt=0)
    recibido: Optional[float] = None


def referencia_simulada(metodo):
    if metodo == "Tarjeta":
        return f"AUT-{random.randint(100000, 999999)}"
    if metodo == "Transferencia":
        return f"SPEI-{random.randint(10000000, 99999999)}"
    return None


@app.get("/reservas")
def reservas(estado: str = "", q: str = "", usuario=requiere(*CONSULTAN)):
    sql = "SELECT * FROM v_reservas_saldo WHERE 1=1"
    params = []
    if estado:
        sql += " AND estado = %s"
        params.append(estado)
    if q:
        sql += " AND (cliente LIKE %s OR folio = %s)"
        params += [f"%{q}%", q if q.isdigit() else -1]
    return bd.consultar(sql + " ORDER BY folio DESC LIMIT 200", params)


@app.get("/reservas/{folio}")
def reserva(folio: int, usuario=requiere(*CONSULTAN)):
    filas = bd.consultar("SELECT * FROM v_reservas_saldo WHERE folio = %s", (folio,))
    if not filas:
        raise HTTPException(404, f"No existe la reserva {folio}")
    return filas[0]


@app.post("/pagos")
def registrar_pago(p: Pago, usuario=requiere(*COBRAN)):
    if p.metodo not in ("Efectivo", "Tarjeta", "Transferencia"):
        raise HTTPException(400, "Metodo de pago no valido")
    cambio = 0.0
    if p.metodo == "Efectivo" and p.recibido is not None:
        if p.recibido < p.monto:
            raise HTTPException(400, "El efectivo recibido es menor al monto a pagar")
        cambio = round(p.recibido - p.monto, 2)
    ref = referencia_simulada(p.metodo)

    con = bd.conectar()
    try:
        with con.cursor() as cur:
            cur.execute("CALL sp_registrar_pago(%s, %s, %s, %s)", (p.folio, p.metodo, p.monto, ref))
            fila = cur.fetchone()
            while cur.nextset():
                pass
        con.commit()
    finally:
        con.close()

    resultado = limpiar(fila) if fila else {"folio": p.folio}
    resultado["metodo"] = p.metodo
    resultado["monto"] = p.monto
    resultado["referencia"] = ref
    resultado["cambio"] = cambio
    resultado["cajero"] = usuario.get("sub")
    return resultado


if __name__ == "__main__":
    uvicorn.run(app, host="127.0.0.1", port=int(config("PUERTO_PAGOS", "8002")), log_level="warning")
