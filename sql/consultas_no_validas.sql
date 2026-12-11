USE boletos_autobus;

INSERT INTO CLIENTE (id_cliente, nombre, apellidos, correo, telefono)
VALUES (1, 'Jorge', 'Ramírez Luna', 'jorge.rl@correo.com', '2461237890');

INSERT INTO CORRIDA (fecha, hora_salida, hora_llegada, precio_base, estado, id_ruta, id_autobus, id_conductor)
VALUES ('2026-12-12', '09:00:00', '11:00:00', 260.00, 'Programada', 50, 1, 1);

INSERT INTO RESERVA (fecha_compra, estado, id_cliente)
VALUES ('2026-12-04 10:00:00', 'Pendiente', NULL);

INSERT INTO CONDUCTOR (nombre, num_licencia, telefono)
VALUES ('Pedro Juárez Cano', 'LF-TL-102938', '2465551234');

INSERT INTO CLIENTE (nombre, apellidos, correo, telefono)
VALUES ('Laura', 'Pérez Morales', 'ana.perez@correo.com', NULL);

INSERT INTO AUTOBUS (placa, modelo, clase, capacidad)
VALUES ('TLX-8800', 'Volvo 9700', 'Primera', 0);

INSERT INTO TIPO_PASAJERO (nombre, porcentaje_descuento)
VALUES ('Maestro', 120);

INSERT INTO CORRIDA (fecha, hora_salida, hora_llegada, precio_base, estado, id_ruta, id_autobus, id_conductor)
VALUES ('2026-12-12', '09:00:00', '11:00:00', 260.00, 'Retrasada', 1, 1, 1);

INSERT INTO BOLETO (nombre_pasajero, num_asiento, precio_final, estado, folio, id_corrida, id_tipo)
VALUES ('Jorge Ramírez Luna', 10, 290.00, 'Apartado', 9, 9, 1);

INSERT INTO BOLETO (nombre_pasajero, num_asiento, precio_final, estado, folio, id_corrida, id_tipo)
VALUES ('Jorge Ramírez Luna', 45, 290.00, 'Apartado', 9, 9, 1);

UPDATE BOLETO SET num_asiento = 6 WHERE id_boleto = 2;

UPDATE CORRIDA SET id_conductor = 99 WHERE id_corrida = 1;

DELETE FROM AUTOBUS WHERE id_autobus = 1;

DELETE FROM TIPO_PASAJERO WHERE id_tipo = 2;
