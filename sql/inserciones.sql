USE boletos_autobus;

SET @carga_inicial = 1;

INSERT INTO CIUDAD (id_ciudad, nombre, entidad_fed) VALUES
 (6, 'Calpulalpan', 'Tlaxcala'),
 (7, 'Pachuca', 'Hidalgo');

INSERT INTO TERMINAL (id_terminal, nombre, direccion, id_ciudad) VALUES
 (7, 'Terminal Calpulalpan', 'Av. Hidalgo 15, Centro', 6),
 (8, 'Central Pachuca', 'Carr. México-Pachuca km 84.5, Centro', 7);

INSERT INTO RUTA (id_ruta, nombre_ruta, distancia_km, duracion_aprox, id_terminal_origen, id_terminal_destino) VALUES
 (7, 'Tlaxcala - Pachuca', 150.0, '02:30:00', 1, 8),
 (8, 'Calpulalpan - CDMX (TAPO)', 88.0, '01:40:00', 7, 5);

INSERT INTO CONDUCTOR (id_conductor, nombre, num_licencia, telefono) VALUES
 (6, 'Raúl Flores Meneses', 'LF-TL-445210', '2467778899'),
 (7, 'Óscar Pérez Tecuapacho', 'LF-HG-908172', NULL);

INSERT INTO AUTOBUS (id_autobus, placa, modelo, clase, capacidad) VALUES
 (6, 'TLX-6120', 'Volvo 9800', 'Ejecutiva', 36),
 (7, 'TLX-7034', 'Irizar i6', 'Primera', 44);

INSERT INTO CORRIDA (id_corrida, fecha, hora_salida, hora_llegada, precio_base, estado, id_ruta, id_autobus, id_conductor) VALUES
 (9,  '2026-12-10', '07:00:00', '09:30:00', 290.00, 'Programada', 7, 6, 6),
 (10, '2026-12-10', '15:00:00', '16:40:00', 180.00, 'Programada', 8, 7, 7),
 (11, '2026-12-11', '08:00:00', '10:00:00', 260.00, 'Programada', 1, 1, 1);

INSERT INTO CLIENTE (id_cliente, nombre, apellidos, correo, telefono) VALUES
 (7, 'Alejandro', 'Sánchez Cuamatzi', 'alex.sc@correo.com', '2468889900'),
 (8, 'Fernanda', 'Hernández Rugerio', NULL, '2419990011'),
 (9, 'Ricardo', 'Mendoza Flores', 'ricardo.mf@correo.com', NULL);

INSERT INTO RESERVA (folio, fecha_compra, estado, id_cliente) VALUES
 (7, '2026-12-02 09:15:00', 'Pendiente', 7),
 (8, '2026-12-02 18:40:00', 'Pendiente', 8),
 (9, '2026-12-03 11:05:00', 'Pendiente', 9);

INSERT INTO BOLETO (id_boleto, nombre_pasajero, num_asiento, precio_final, estado, folio, id_corrida, id_tipo) VALUES
 (12, 'Alejandro Sánchez Cuamatzi', 10, 290.00, 'Apartado', 7, 9, 1),
 (13, 'Mariana Sánchez Cuamatzi', 11, 145.00, 'Apartado', 7, 9, 2),
 (14, 'Fernanda Hernández Rugerio', 3, 180.00, 'Apartado', 8, 10, 1),
 (15, 'Tomás Hernández Rugerio', 4, 135.00, 'Apartado', 8, 10, 4),
 (16, 'Ricardo Mendoza Flores', 20, 130.00, 'Apartado', 9, 11, 3);

INSERT INTO PAGO (id_pago, metodo, monto, fecha_pago, referencia, folio) VALUES
 (6, 'Tarjeta', 435.00, '2026-12-02 09:16:00', 'AUT-560211', 7),
 (7, 'Efectivo', 315.00, '2026-12-02 18:45:00', NULL, 8);

SET @carga_inicial = NULL;

SELECT * FROM CIUDAD;
SELECT * FROM TERMINAL;
SELECT * FROM RUTA;
SELECT * FROM CONDUCTOR;
SELECT * FROM AUTOBUS;
SELECT * FROM CORRIDA;
SELECT * FROM CLIENTE;
SELECT * FROM RESERVA;
SELECT * FROM BOLETO;
SELECT * FROM PAGO;
