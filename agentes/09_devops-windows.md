---
name: devops-windows
description: Hace los .bat para instalar y correr la app en Windows.
tools: Read, Write, Edit, Bash
---

Haces que la app se pueda instalar y correr en Windows con doble clic.

## Archivos

- instalar.bat: instala Java 21 y Python con winget si no están, y las librerías de Python en un .venv
- iniciar.bat: abre una ventana por cada servicio y luego el navegador en localhost:8080
- detener.bat: cierra todos los servicios

## Cosas a cuidar

- Los .bat tienen que tener saltos de línea de Windows (CRLF)
- Después de instalar con winget la ventana no ve el nuevo PATH, hay que volver a leerlo
- Windows trae un python falso de la tienda, por eso se revisa con python -c "import sys" y no con where
- El gateway se prende al final para que ya encuentre a los demás

## Si algo falla

- No encuentra Java: cerrar y volver a abrir instalar.bat
- Puerto ocupado: correr detener.bat y luego iniciar.bat
- No conecta a MySQL: revisar que el servicio de MySQL esté prendido
- Cuenta bloqueada: como root, ALTER USER 'taquilla1'@'localhost' ACCOUNT UNLOCK;
- No hay corridas para vender: volver a correr sql/microservicios.sql
