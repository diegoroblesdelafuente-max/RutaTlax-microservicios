USE boletos_autobus;

SELECT * FROM v_corridas_detalle;
SELECT * FROM v_reservas_saldo;
SELECT * FROM v_pasajeros_corrida WHERE id_corrida = 2;
SELECT * FROM v_ventas_por_ruta ORDER BY ingresos DESC;
SELECT * FROM v_ingresos_por_dia ORDER BY dia, metodo;
SELECT * FROM v_clientes_frecuentes ORDER BY total_comprado DESC;
SELECT * FROM v_agenda_conductores WHERE id_conductor = 1;

SELECT fn_precio_boleto(2, 1) AS adulto_corrida_2,
       fn_precio_boleto(2, 2) AS estudiante_corrida_2,
       fn_lugares_libres(2)   AS libres_corrida_2,
       fn_ocupacion(2)        AS ocupacion_corrida_2,
       fn_duracion_viaje(3)   AS duracion_corrida_3,
       fn_total_reserva(2)    AS total_reserva_2,
       fn_pagado_reserva(3)   AS pagado_reserva_3,
       fn_saldo_reserva(3)    AS saldo_reserva_3,
       fn_nombre_cliente(1)   AS cliente_1;

INSERT INTO CORRIDA (fecha, hora_salida, hora_llegada, precio_base, estado, id_ruta, id_autobus, id_conductor)
VALUES (CURDATE() + INTERVAL 7 DAY, '08:00:00', '10:00:00', 260.00, 'Programada', 1, 4, 4);
SET @corrida = LAST_INSERT_ID();
SELECT * FROM v_corridas_disponibles;

CALL sp_vender_boleto(NULL, 2, @corrida, 10, 1, 'Ana Karen Pérez Morales', @folio, @boleto);
SELECT @folio AS folio_nuevo, @boleto AS boleto_nuevo;
CALL sp_vender_boleto(@folio, 2, @corrida, 11, 2, 'Jorge Pérez Morales', @folio, @boleto2);
SELECT * FROM v_reservas_saldo WHERE folio = @folio;

DROP PROCEDURE IF EXISTS prueba_transacciones;
DELIMITER //
CREATE PROCEDURE prueba_transacciones(IN p_corrida INT)
BEGIN
  DECLARE v_msg VARCHAR(255) DEFAULT 'sin error';
  DECLARE v_res_antes INT;
  DECLARE v_bol_antes INT;
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;

  SELECT COUNT(*) INTO v_res_antes FROM RESERVA;
  SELECT COUNT(*) INTO v_bol_antes FROM BOLETO;
  CALL sp_vender_boleto(NULL, 3, p_corrida, 10, 1, 'Luis Martínez Rojas', @f_x, @b_x);
  SELECT 'Venta en asiento ocupado' AS prueba, v_msg AS error_de_mysql,
         v_res_antes AS reservas_antes, (SELECT COUNT(*) FROM RESERVA) AS reservas_despues,
         v_bol_antes AS boletos_antes, (SELECT COUNT(*) FROM BOLETO) AS boletos_despues;

  SET v_msg = 'sin error';
  SELECT COUNT(*) INTO v_res_antes FROM RESERVA;
  SELECT COUNT(*) INTO v_bol_antes FROM BOLETO;
  CALL sp_vender_grupo(4, p_corrida, '20,21,10', 1, 'García Sánchez', @f_g);
  SELECT 'Venta de grupo con un asiento ocupado' AS prueba, v_msg AS error_de_mysql,
         v_res_antes AS reservas_antes, (SELECT COUNT(*) FROM RESERVA) AS reservas_despues,
         v_bol_antes AS boletos_antes, (SELECT COUNT(*) FROM BOLETO) AS boletos_despues;

  SET v_msg = 'sin error';
  CALL sp_registrar_pago(@folio, 'Tarjeta', 99999.00, 'AUT-PRUEBA9');
  SELECT 'Pago mayor al saldo' AS prueba, v_msg AS error_de_mysql,
         fn_pagado_reserva(@folio) AS pagado_sigue_en;
END//
DELIMITER ;
CALL prueba_transacciones(@corrida);
DROP PROCEDURE prueba_transacciones;

CALL sp_vender_grupo(4, @corrida, '20,21,22', 2, 'García Sánchez', @folio_grupo);
SELECT * FROM v_pasajeros_corrida WHERE folio = @folio_grupo;

CALL sp_registrar_pago(@folio, 'Efectivo', 200.00, NULL);
CALL sp_registrar_pago(@folio, 'Tarjeta', 190.00, 'AUT-770011');
SELECT folio, estado, total, pagado, saldo FROM v_reservas_saldo WHERE folio = @folio;
SELECT id_boleto, nombre_pasajero, num_asiento, estado FROM BOLETO WHERE folio = @folio;

CALL sp_cambiar_asiento(@boleto, 15);
SELECT id_boleto, nombre_pasajero, num_asiento FROM BOLETO WHERE id_boleto = @boleto;

CALL sp_cancelar_reserva(@folio_grupo);
SELECT folio, estado FROM RESERVA WHERE folio = @folio_grupo;
SELECT id_boleto, num_asiento, estado FROM BOLETO WHERE folio = @folio_grupo;
SELECT @corrida AS corrida, fn_lugares_libres(@corrida) AS libres_despues_de_cancelar;

SELECT COUNT(*) AS clientes_antes FROM CLIENTE;
START TRANSACTION;
  INSERT INTO CLIENTE (nombre, apellidos, correo, telefono) VALUES ('Prueba', 'Rollback Total', 'rollback@correo.com', NULL);
  SELECT COUNT(*) AS clientes_dentro_de_la_transaccion FROM CLIENTE;
ROLLBACK;
SELECT COUNT(*) AS clientes_despues_del_rollback FROM CLIENTE;

START TRANSACTION;
  INSERT INTO CLIENTE (nombre, apellidos, correo, telefono) VALUES ('Valeria', 'Torres Ruiz', 'valeria.tr@correo.com', '2417778899');
  SAVEPOINT despues_de_valeria;
  INSERT INTO CLIENTE (nombre, apellidos, correo, telefono) VALUES ('Mario', 'Torres Ruiz', 'mario.tr@correo.com', NULL);
  ROLLBACK TO SAVEPOINT despues_de_valeria;
COMMIT;
SELECT id_cliente, nombre, apellidos FROM CLIENTE WHERE apellidos = 'Torres Ruiz';

SELECT FROM_USER AS rol, TO_USER AS usuario FROM mysql.role_edges ORDER BY FROM_USER;
SHOW GRANTS FOR 'taquilla1'@'localhost' USING 'rol_taquilla';
SHOW GRANTS FOR 'gerente1'@'localhost' USING 'rol_gerente';
SHOW GRANTS FOR 'logistica1'@'localhost' USING 'rol_logistica';
SHOW GRANTS FOR 'admin_bd'@'localhost' USING 'rol_admin';
