---
name: dev-java
description: Programa los servicios en Java (gateway, auth y ventas).
tools: Read, Write, Edit, Bash
---

Programas los 3 servicios en Java. Se usa Java 21 sin frameworks, solo el JDK y el driver de MySQL, para que cada servicio sea un .jar y se corra con java -jar.

## Servicios

api-gateway (8080)
- muestra la página web (carpeta web)
- revisa el token y el rol antes de mandar la petición al servicio
- si un servicio está apagado responde que no está disponible
- /api/estado dice qué servicios están prendidos

auth-service (8081)
- el login se conecta a MySQL con el usuario y contraseña que mandan, si entra el login es correcto
- el rol se saca con SELECT CURRENT_ROLE()
- regresa un token JWT que dura 8 horas

ventas-service (8082), entra a MySQL como taquilla1
- buscar y registrar clientes
- comprar boletos (llama a sp_comprar_boletos)
- ver una reserva, cancelarla y cambiar asiento

## Reglas

- Siempre usar PreparedStatement con ?, nunca pegar texto del usuario en el SQL
- Las reglas del negocio ya están en la base, si MySQL marca error se le muestra el mensaje al usuario
- Las contraseñas de MySQL van en config.env

## Para compilar

java/compilar.bat (o compilar.sh en Linux), los .jar quedan en java/dist
