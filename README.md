# RutaTlax

Proyecto de venta de boletos de autobús.
Diego Robles de la Fuente - Ingeniería en IA, UPIIT IPN

## De qué trata

Es un sistema para vender boletos de autobús en rutas de Tlaxcala, Puebla, CDMX y Pachuca. Tiene la base de datos en MySQL y una app web hecha con microservicios en Java y Python.

## La base de datos

La base boletos_autobus la hice yo en MySQL Workbench, paso a paso:

1. Primero hice el diagrama y lo normalicé
2. Luego creé las tablas con sus llaves primarias y foráneas
3. Le agregué restricciones para que no se puedan meter datos sin lógica (autobuses sin placa, clientes sin nombre, fechas imposibles, etc.) con CHECK y triggers
4. Metí datos de prueba y también probé inserciones que no deberían entrar
5. Después le agregué funciones, vistas y procedimientos con transacciones
6. Al final los roles y usuarios: admin, gerente, taquilla y logística, cada uno con sus permisos

## La app

La pensé con microservicios para que cada parte (ventas, pagos, corridas, reportes) fuera un servicio aparte, y usar Java y Python.

La desarrollé con agentes, como vimos en clase, los .md están en la carpeta agentes. Me ayudé de Claude para entender cómo armar el flujo de trabajo con los agentes y para ir haciendo la app.

Para la app le agregué a la base el procedimiento sp_comprar_boletos, que compra varios boletos en una transacción, y una vista para los boletos de cada reserva.

### Servicios

- api-gateway (Java, puerto 8080): la entrada, revisa el token y el rol
- auth-service (Java, 8081): login con los usuarios de MySQL
- ventas-service (Java, 8082): clientes y compra de boletos
- catalogo-service (Python, 8001): corridas y asientos
- pagos-service (Python, 8002): cobros
- reportes-service (Python, 8003): reportes

Cada servicio se conecta a MySQL con un usuario diferente que solo tiene los permisos que necesita.

## Usuarios

- taquilla1 / ChambeaNoLlores#2026 - vende y cobra
- gerente1 / ElJefeDeJefes$777 - ve reportes
- logistica1 / AhiVieneElCamion#88 - programa corridas
- admin_bd / SoyElAdmin#XD2026 - todo

## Cómo correrlo

1. En Workbench correr sql/boletos_autobus.sql, sql/inserciones.sql y sql/microservicios.sql
2. Abrir instalar.bat (instala Java y Python si no los tienes)
3. Abrir iniciar.bat, se abre en http://localhost:8080
4. Para cerrar todo, detener.bat

La configuración está en config.env.

## Carpetas

- agentes: los agentes que usé
- java: gateway, auth y ventas
- python: catálogo, pagos y reportes
- web: la página
- sql: la base, las pruebas y lo que agregué para la app
