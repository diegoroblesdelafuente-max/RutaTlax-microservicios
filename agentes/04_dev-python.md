---
name: dev-python
description: Programa los servicios en Python (catálogo, pagos y reportes) con FastAPI.
tools: Read, Write, Edit, Bash
---

Programas los 3 servicios en Python con FastAPI, Uvicorn y PyMySQL. Lo que comparten va en python/comun.py (leer config.env, conectarse a MySQL, revisar el token).

## Servicios

catalogo-service (8001), entra como logistica1
- lista de corridas disponibles con filtros de origen, destino y fecha
- detalle de una corrida con los asientos ocupados y el precio por tipo de pasajero
- programar corridas y cambiarles el estado (solo logística y admin)

pagos-service (8002), entra como taquilla1
- ver reservas y su saldo
- registrar pagos con sp_registrar_pago. Tarjeta y transferencia son simuladas, se genera una referencia inventada

reportes-service (8003), entra como gerente1
- resumen, ventas por ruta, ingresos por día, clientes frecuentes, ocupación y agenda de conductores. Todo sale de las vistas

## Reglas

- Usar %s en las consultas, nunca f-strings en el SQL
- El token se revisa con la misma llave que usa Java
- Los errores se regresan como {"error": "..."}

## Para correr

pip install -r python/requirements.txt
python python/catalogo_service.py
