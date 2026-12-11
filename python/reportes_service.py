import uvicorn

from comun import Bd, config, crear_app, requiere

bd = Bd(config("BD_USUARIO_REPORTES", "gerente1"), config("BD_PASS_REPORTES", "ElJefeDeJefes$777"))
app = crear_app("reportes-service", bd)

VEN = ("gerente", "admin")


@app.get("/resumen")
def resumen(usuario=requiere(*VEN)):
    fila = bd.consultar(
        """
        SELECT
          (SELECT IFNULL(SUM(monto), 0) FROM PAGO) AS ingresos_totales,
          (SELECT COUNT(*) FROM BOLETO WHERE estado <> 'Cancelado') AS boletos_vendidos,
          (SELECT COUNT(*) FROM RESERVA WHERE estado = 'Pendiente') AS reservas_pendientes,
          (SELECT IFNULL(SUM(saldo), 0) FROM v_reservas_saldo WHERE estado = 'Pendiente') AS saldo_por_cobrar,
          (SELECT COUNT(*) FROM CLIENTE) AS clientes,
          (SELECT COUNT(*) FROM v_corridas_disponibles) AS corridas_a_la_venta,
          (SELECT ROUND(IFNULL(AVG(ocupacion_pct), 0), 1) FROM v_corridas_detalle
            WHERE estado <> 'Cancelada') AS ocupacion_promedio
        """
    )
    return fila[0]


@app.get("/ventas-ruta")
def ventas_por_ruta(usuario=requiere(*VEN)):
    return bd.consultar("SELECT * FROM v_ventas_por_ruta ORDER BY ingresos DESC")


@app.get("/ingresos-dia")
def ingresos_por_dia(usuario=requiere(*VEN)):
    return bd.consultar("SELECT * FROM v_ingresos_por_dia ORDER BY dia DESC, metodo")


@app.get("/clientes-frecuentes")
def clientes_frecuentes(usuario=requiere(*VEN)):
    return bd.consultar("SELECT * FROM v_clientes_frecuentes ORDER BY total_comprado DESC LIMIT 10")


@app.get("/ocupacion")
def ocupacion(usuario=requiere(*VEN)):
    return bd.consultar(
        "SELECT id_corrida, fecha, hora_salida, nombre_ruta, clase, capacidad, lugares_libres, ocupacion_pct, estado "
        "FROM v_corridas_detalle ORDER BY ocupacion_pct DESC, fecha LIMIT 15"
    )


@app.get("/agenda-conductores")
def agenda(usuario=requiere(*VEN)):
    return bd.consultar(
        "SELECT * FROM v_agenda_conductores WHERE fecha >= CURDATE() AND estado <> 'Cancelada' "
        "ORDER BY fecha, hora_salida"
    )


if __name__ == "__main__":
    uvicorn.run(app, host="127.0.0.1", port=int(config("PUERTO_REPORTES", "8003")), log_level="warning")
