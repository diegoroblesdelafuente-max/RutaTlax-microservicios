USE boletos_autobus;

INSERT INTO AUTOBUS (placa, modelo, clase, capacidad) VALUES (NULL, 'Volvo 9700', 'Primera', 40);

INSERT INTO AUTOBUS (placa, modelo, clase, capacidad) VALUES ('', 'Volvo 9700', 'Primera', 40);

INSERT INTO AUTOBUS (placa, modelo, clase, capacidad) VALUES ('tlx-555', 'Volvo 9700', 'Primera', 40);

INSERT INTO AUTOBUS (placa, modelo, clase, capacidad) VALUES ('TLX-5555', 'Volvo 9700', 'Primera', 200);

INSERT INTO CORRIDA (fecha, hora_salida, hora_llegada, precio_base, estado, id_ruta, id_autobus, id_conductor)
VALUES ('2086-05-10', '08:00:00', '10:00:00', 260.00, 'Programada', 1, 1, 1);

INSERT INTO CORRIDA (fecha, hora_salida, hora_llegada, precio_base, estado, id_ruta, id_autobus, id_conductor)
VALUES ('2019-05-10', '08:00:00', '10:00:00', 260.00, 'Finalizada', 1, 1, 1);

INSERT INTO CORRIDA (fecha, hora_salida, hora_llegada, precio_base, estado, id_ruta, id_autobus, id_conductor)
VALUES ('2026-12-20', '08:00:00', '08:00:00', 260.00, 'Programada', 1, 1, 1);

INSERT INTO CORRIDA (fecha, hora_salida, hora_llegada, precio_base, estado, id_ruta, id_autobus, id_conductor)
VALUES ('2026-12-20', '08:00:00', '10:00:00', 0, 'Programada', 1, 1, 1);

INSERT INTO CORRIDA (fecha, hora_salida, hora_llegada, precio_base, estado, id_ruta, id_autobus, id_conductor)
VALUES ('2026-12-05', '06:00:00', '08:00:00', 260.00, 'Programada', 1, 1, 2);

UPDATE CORRIDA SET estado = 'Programada' WHERE id_corrida = 8;

INSERT INTO RUTA (nombre_ruta, distancia_km, duracion_aprox, id_terminal_origen, id_terminal_destino)
VALUES ('Apizaco - Puebla (CAPU)', 0, '00:00:00', 2, 4);

INSERT INTO CONDUCTOR (nombre, num_licencia, telefono) VALUES ('Mario Juárez Cano', '12345', '2465551234');

INSERT INTO CONDUCTOR (nombre, num_licencia, telefono) VALUES ('Mario Juárez Cano', 'LF-TL-777777', '24655512');

INSERT INTO CLIENTE (nombre, apellidos, correo, telefono) VALUES ('Jorge', 'Ramírez Luna', 'jorge.correo.com', NULL);

INSERT INTO CLIENTE (nombre, apellidos, correo, telefono) VALUES ('Jorge', 'Ramírez Luna', NULL, '24612AB890');

INSERT INTO CLIENTE (nombre, apellidos, correo, telefono) VALUES ('Jorge', 'Ramírez Luna', NULL, NULL);

INSERT INTO CLIENTE (nombre, apellidos, correo, telefono) VALUES ('J0rge', 'R4mírez', 'jorge.rl@correo.com', NULL);

INSERT INTO CLIENTE (nombre, apellidos, correo, telefono) VALUES ('   ', 'Ramírez Luna', 'jorge.rl@correo.com', NULL);

INSERT INTO RESERVA (fecha_compra, estado, id_cliente) VALUES ('2086-01-15 10:00:00', 'Pendiente', 3);

INSERT INTO BOLETO (nombre_pasajero, num_asiento, precio_final, estado, folio, id_corrida, id_tipo)
VALUES ('Ricardo Mendoza Flores', 31, 500.00, 'Apartado', 9, 9, 1);

INSERT INTO BOLETO (nombre_pasajero, num_asiento, precio_final, estado, folio, id_corrida, id_tipo)
VALUES ('Ricardo Mendoza Flores', 30, 290.00, 'Usado', 9, 9, 1);

INSERT INTO BOLETO (nombre_pasajero, num_asiento, precio_final, estado, folio, id_corrida, id_tipo)
VALUES ('Ricardo Mendoza Flores', 30, 260.00, 'Apartado', 9, 8, 1);

UPDATE BOLETO SET estado = 'Pagado' WHERE id_boleto = 9;

INSERT INTO PAGO (metodo, monto, fecha_pago, referencia, folio) VALUES ('Tarjeta', 130.00, '2026-12-04 10:00:00', NULL, 9);

INSERT INTO PAGO (metodo, monto, fecha_pago, referencia, folio) VALUES ('Efectivo', 130.00, '2026-12-04 10:00:00', 'AUT-123456', 9);

INSERT INTO PAGO (metodo, monto, fecha_pago, referencia, folio) VALUES ('Tarjeta', 500.00, '2026-12-04 10:00:00', 'AUT-999001', 9);

INSERT INTO PAGO (metodo, monto, fecha_pago, referencia, folio) VALUES ('Efectivo', 50.00, '2026-12-01 10:00:00', NULL, 9);

INSERT INTO PAGO (metodo, monto, fecha_pago, referencia, folio) VALUES ('Efectivo', 50.00, '2086-01-01 10:00:00', NULL, 9);

INSERT INTO PAGO (metodo, monto, fecha_pago, referencia, folio) VALUES ('Efectivo', 100.00, '2026-12-01 10:00:00', NULL, 5);

INSERT INTO CLIENTE (nombre, apellidos, correo, telefono) VALUES ('@@@@', 'Ramírez Luna', 'jorge.rl@correo.com', NULL);

INSERT INTO CLIENTE (nombre, apellidos, correo, telefono) VALUES ('jorge', 'ramírez luna', 'jorge.rl@correo.com', NULL);

INSERT INTO CONDUCTOR (nombre, num_licencia, telefono) VALUES ('Mario', 'LF-TL-777777', '2465551234');

INSERT INTO CORRIDA (fecha, hora_salida, hora_llegada, precio_base, estado, id_ruta, id_autobus, id_conductor)
VALUES ('2026-12-20', '08:00:00', '10:00:00', 260.00, 'Finalizada', 1, 4, 4);

INSERT INTO CORRIDA (fecha, hora_salida, hora_llegada, precio_base, estado, id_ruta, id_autobus, id_conductor)
VALUES ('2026-12-20', '08:00:00', '08:10:00', 260.00, 'Programada', 1, 4, 4);

INSERT INTO CORRIDA (fecha, hora_salida, hora_llegada, precio_base, estado, id_ruta, id_autobus, id_conductor)
VALUES ('2026-12-05', '07:00:00', '09:00:00', 260.00, 'Programada', 1, 1, 5);

INSERT INTO CORRIDA (fecha, hora_salida, hora_llegada, precio_base, estado, id_ruta, id_autobus, id_conductor)
VALUES ('2026-12-05', '07:00:00', '09:00:00', 260.00, 'Programada', 1, 5, 1);

INSERT INTO RESERVA (fecha_compra, estado, id_cliente) VALUES ('2026-12-04 10:00:00', 'Pagada', 3);

UPDATE RESERVA SET estado = 'Pagada' WHERE folio = 9;

UPDATE RESERVA SET estado = 'Pendiente' WHERE folio = 5;

UPDATE RESERVA SET estado = 'Pendiente' WHERE folio = 1;

INSERT INTO BOLETO (nombre_pasajero, num_asiento, precio_final, estado, folio, id_corrida, id_tipo)
VALUES ('Ricardo Mendoza Flores', 32, 290.00, 'Pagado', 9, 9, 1);

INSERT INTO BOLETO (nombre_pasajero, num_asiento, precio_final, estado, folio, id_corrida, id_tipo)
VALUES ('Alejandro Sánchez Cuamatzi', 33, 290.00, 'Apartado', 7, 9, 1);

INSERT INTO BOLETO (nombre_pasajero, num_asiento, precio_final, estado, folio, id_corrida, id_tipo)
VALUES ('Ricardo Mendoza Flores', 34, 0.00, 'Apartado', 9, 9, 1);

UPDATE BOLETO SET estado = 'Pagado' WHERE id_boleto = 16;

INSERT INTO PAGO (metodo, monto, fecha_pago, referencia, folio) VALUES ('Efectivo', 10.00, '2026-11-29 10:00:00', NULL, 1);

UPDATE PAGO SET monto = 1.00 WHERE id_pago = 1;

DELETE FROM PAGO WHERE id_pago = 1;
