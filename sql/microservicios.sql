USE boletos_autobus;

DROP PROCEDURE IF EXISTS sp_comprar_boletos;
DROP PROCEDURE IF EXISTS sp_programar_corridas_demo;
DROP VIEW IF EXISTS v_boletos_reserva;

DELIMITER //

CREATE PROCEDURE sp_comprar_boletos(
  IN  p_cliente   INT,
  IN  p_corrida   INT,
  IN  p_pasajeros JSON,
  OUT p_folio     INT)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;
  IF p_pasajeros IS NULL OR JSON_LENGTH(p_pasajeros) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Debes elegir al menos un asiento';
  END IF;
  IF JSON_LENGTH(p_pasajeros) > 10 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Maximo 10 boletos por compra';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM CLIENTE WHERE id_cliente = p_cliente) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cliente no existe';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM CORRIDA WHERE id_corrida = p_corrida) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La corrida no existe';
  END IF;
  IF EXISTS (SELECT 1 FROM JSON_TABLE(p_pasajeros, '$[*]' COLUMNS (tipo INT PATH '$.id_tipo')) j
              WHERE j.tipo IS NULL OR j.tipo NOT IN (SELECT id_tipo FROM TIPO_PASAJERO)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de pasajero no valido';
  END IF;
  START TRANSACTION;
    INSERT INTO RESERVA (estado, id_cliente) VALUES ('Pendiente', p_cliente);
    SET p_folio = LAST_INSERT_ID();
    INSERT INTO BOLETO (nombre_pasajero, num_asiento, precio_final, estado, folio, id_corrida, id_tipo)
    SELECT j.nombre, j.asiento, fn_precio_boleto(p_corrida, j.tipo), 'Apartado', p_folio, p_corrida, j.tipo
      FROM JSON_TABLE(p_pasajeros, '$[*]' COLUMNS (
             n       FOR ORDINALITY,
             nombre  VARCHAR(100) PATH '$.nombre',
             asiento INT          PATH '$.asiento',
             tipo    INT          PATH '$.id_tipo')) j
     ORDER BY j.n;
  COMMIT;
END//

CREATE PROCEDURE sp_programar_corridas_demo()
BEGIN
  DECLARE d INT DEFAULT 1;
  WHILE d <= 6 DO
    INSERT INTO CORRIDA (fecha, hora_salida, hora_llegada, precio_base, estado, id_ruta, id_autobus, id_conductor)
    SELECT CURDATE() + INTERVAL d DAY, x.hs, x.hl, x.precio, 'Programada', x.ruta, x.bus, x.cond
      FROM (SELECT '06:00:00' hs, '08:00:00' hl, 260.00 precio, 1 ruta, 1 bus, 1 cond
            UNION ALL SELECT '18:00:00', '20:00:00', 260.00, 2, 1, 1
            UNION ALL SELECT '07:00:00', '07:50:00',  95.00, 3, 3, 3
            UNION ALL SELECT '12:00:00', '12:50:00',  95.00, 4, 3, 3
            UNION ALL SELECT '08:00:00', '10:20:00', 280.00, 5, 4, 4
            UNION ALL SELECT '10:00:00', '11:05:00', 110.00, 6, 5, 5
            UNION ALL SELECT '09:00:00', '11:30:00', 290.00, 7, 6, 6
            UNION ALL SELECT '15:00:00', '16:40:00', 180.00, 8, 7, 7) x
     WHERE NOT EXISTS (SELECT 1 FROM CORRIDA c
                        WHERE c.fecha = CURDATE() + INTERVAL d DAY
                          AND (c.id_autobus = x.bus OR c.id_conductor = x.cond));
    SET d = d + 1;
  END WHILE;
END//

DELIMITER ;

CALL sp_programar_corridas_demo();
DROP PROCEDURE sp_programar_corridas_demo;

CREATE VIEW v_boletos_reserva AS
SELECT b.id_boleto, b.folio, b.id_corrida, c.fecha, c.hora_salida, c.hora_llegada, r.nombre_ruta,
       a.placa, a.clase, b.num_asiento, b.nombre_pasajero, t.nombre AS tipo_pasajero,
       b.precio_final, b.estado
FROM BOLETO b
JOIN CORRIDA c       ON c.id_corrida = b.id_corrida
JOIN RUTA r          ON r.id_ruta = c.id_ruta
JOIN AUTOBUS a       ON a.id_autobus = c.id_autobus
JOIN TIPO_PASAJERO t ON t.id_tipo = b.id_tipo;

GRANT EXECUTE ON PROCEDURE boletos_autobus.sp_comprar_boletos TO 'rol_taquilla';
GRANT SELECT ON boletos_autobus.v_boletos_reserva TO 'rol_taquilla';

SELECT id_corrida, fecha, hora_salida, ciudad_origen, ciudad_destino, lugares_libres
  FROM v_corridas_disponibles ORDER BY fecha, hora_salida;
