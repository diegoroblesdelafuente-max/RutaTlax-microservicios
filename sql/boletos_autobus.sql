DROP DATABASE IF EXISTS boletos_autobus;
CREATE DATABASE boletos_autobus;
USE boletos_autobus;

CREATE TABLE CIUDAD (
  id_ciudad    INT AUTO_INCREMENT,
  nombre       VARCHAR(60) NOT NULL,
  entidad_fed  VARCHAR(40) NOT NULL,
  CONSTRAINT pk_ciudad PRIMARY KEY (id_ciudad),
  CONSTRAINT uq_ciudad UNIQUE (nombre, entidad_fed),
  CONSTRAINT ck_ciudad_nombre CHECK (CHAR_LENGTH(nombre) >= 2 AND REGEXP_LIKE(nombre, '^[[:upper:]][[:alpha:]]*([ .''-][[:alpha:]]+)*[.]?$', 'c')),
  CONSTRAINT ck_ciudad_entidad CHECK (CHAR_LENGTH(entidad_fed) >= 4 AND REGEXP_LIKE(entidad_fed, '^[[:upper:]][[:alpha:]]*([ .''-][[:alpha:]]+)*[.]?$', 'c'))
);

CREATE TABLE TERMINAL (
  id_terminal  INT AUTO_INCREMENT,
  nombre       VARCHAR(80)  NOT NULL,
  direccion    VARCHAR(150) NOT NULL,
  id_ciudad    INT          NOT NULL,
  CONSTRAINT pk_terminal PRIMARY KEY (id_terminal),
  CONSTRAINT uq_terminal_nombre UNIQUE (nombre, id_ciudad),
  CONSTRAINT ck_terminal_nombre CHECK (CHAR_LENGTH(TRIM(nombre)) >= 3),
  CONSTRAINT ck_terminal_direccion CHECK (CHAR_LENGTH(TRIM(direccion)) >= 10),
  CONSTRAINT fk_terminal_ciudad FOREIGN KEY (id_ciudad)
    REFERENCES CIUDAD(id_ciudad) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE RUTA (
  id_ruta              INT AUTO_INCREMENT,
  nombre_ruta          VARCHAR(100) NOT NULL,
  distancia_km         DECIMAL(6,1) NOT NULL,
  duracion_aprox       TIME         NOT NULL,
  id_terminal_origen   INT          NOT NULL,
  id_terminal_destino  INT          NOT NULL,
  CONSTRAINT pk_ruta PRIMARY KEY (id_ruta),
  CONSTRAINT uq_ruta_origen_destino UNIQUE (id_terminal_origen, id_terminal_destino),
  CONSTRAINT uq_ruta_nombre UNIQUE (nombre_ruta),
  CONSTRAINT ck_ruta_nombre CHECK (CHAR_LENGTH(TRIM(nombre_ruta)) >= 5),
  CONSTRAINT ck_ruta_distancia CHECK (distancia_km BETWEEN 1 AND 3000),
  CONSTRAINT ck_ruta_duracion CHECK (duracion_aprox BETWEEN '00:10:00' AND '48:00:00'),
  CONSTRAINT ck_ruta_terminales CHECK (id_terminal_origen <> id_terminal_destino),
  CONSTRAINT fk_ruta_origen FOREIGN KEY (id_terminal_origen)
    REFERENCES TERMINAL(id_terminal) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_ruta_destino FOREIGN KEY (id_terminal_destino)
    REFERENCES TERMINAL(id_terminal) ON UPDATE RESTRICT ON DELETE RESTRICT
);

CREATE TABLE CONDUCTOR (
  id_conductor  INT AUTO_INCREMENT,
  nombre        VARCHAR(100) NOT NULL,
  num_licencia  VARCHAR(20)  NOT NULL,
  telefono      VARCHAR(15)  NULL,
  CONSTRAINT pk_conductor PRIMARY KEY (id_conductor),
  CONSTRAINT uq_conductor_licencia UNIQUE (num_licencia),
  CONSTRAINT uq_conductor_telefono UNIQUE (telefono),
  CONSTRAINT ck_conductor_nombre CHECK (CHAR_LENGTH(nombre) >= 5 AND nombre LIKE '% %' AND REGEXP_LIKE(nombre, '^[[:upper:]][[:alpha:]]*([ .''-][[:alpha:]]+)*[.]?$', 'c')),
  CONSTRAINT ck_conductor_licencia CHECK (REGEXP_LIKE(num_licencia, '^LF-[A-Z]{2}-[0-9]{6}$', 'c')),
  CONSTRAINT ck_conductor_telefono CHECK (telefono IS NULL OR REGEXP_LIKE(telefono, '^[0-9]{10}$'))
);

CREATE TABLE AUTOBUS (
  id_autobus  INT AUTO_INCREMENT,
  placa       VARCHAR(10) NOT NULL,
  modelo      VARCHAR(50) NOT NULL,
  clase       ENUM('Económica','Primera','Ejecutiva') NOT NULL,
  capacidad   TINYINT UNSIGNED NOT NULL,
  CONSTRAINT pk_autobus PRIMARY KEY (id_autobus),
  CONSTRAINT uq_autobus_placa UNIQUE (placa),
  CONSTRAINT ck_autobus_placa CHECK (REGEXP_LIKE(placa, '^[A-Z]{3}-[0-9]{3,4}$', 'c')),
  CONSTRAINT ck_autobus_modelo CHECK (CHAR_LENGTH(TRIM(modelo)) >= 3),
  CONSTRAINT ck_autobus_capacidad CHECK (capacidad BETWEEN 10 AND 60)
);

CREATE TABLE CORRIDA (
  id_corrida    INT AUTO_INCREMENT,
  fecha         DATE         NOT NULL,
  hora_salida   TIME         NOT NULL,
  hora_llegada  TIME         NOT NULL,
  precio_base   DECIMAL(8,2) NOT NULL,
  estado        ENUM('Programada','En curso','Finalizada','Cancelada') NOT NULL DEFAULT 'Programada',
  id_ruta       INT NOT NULL,
  id_autobus    INT NOT NULL,
  id_conductor  INT NOT NULL,
  CONSTRAINT pk_corrida PRIMARY KEY (id_corrida),
  CONSTRAINT uq_corrida_autobus UNIQUE (id_autobus, fecha, hora_salida),
  CONSTRAINT uq_corrida_conductor UNIQUE (id_conductor, fecha, hora_salida),
  CONSTRAINT ck_corrida_fecha CHECK (fecha >= '2024-01-01'),
  CONSTRAINT ck_corrida_horas CHECK (hora_salida BETWEEN '00:00:00' AND '23:59:59'
                                     AND hora_llegada BETWEEN '00:00:00' AND '23:59:59'
                                     AND hora_llegada <> hora_salida),
  CONSTRAINT ck_corrida_precio CHECK (precio_base BETWEEN 10 AND 5000),
  CONSTRAINT fk_corrida_ruta FOREIGN KEY (id_ruta)
    REFERENCES RUTA(id_ruta) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_corrida_autobus FOREIGN KEY (id_autobus)
    REFERENCES AUTOBUS(id_autobus) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_corrida_conductor FOREIGN KEY (id_conductor)
    REFERENCES CONDUCTOR(id_conductor) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE CLIENTE (
  id_cliente  INT AUTO_INCREMENT,
  nombre      VARCHAR(60)  NOT NULL,
  apellidos   VARCHAR(80)  NOT NULL,
  correo      VARCHAR(100) NULL,
  telefono    VARCHAR(15)  NULL,
  CONSTRAINT pk_cliente PRIMARY KEY (id_cliente),
  CONSTRAINT uq_cliente_correo UNIQUE (correo),
  CONSTRAINT ck_cliente_nombre CHECK (CHAR_LENGTH(nombre) >= 2 AND REGEXP_LIKE(nombre, '^[[:upper:]][[:alpha:]]*([ .''-][[:alpha:]]+)*[.]?$', 'c')),
  CONSTRAINT ck_cliente_apellidos CHECK (CHAR_LENGTH(apellidos) >= 2 AND REGEXP_LIKE(apellidos, '^[[:upper:]][[:alpha:]]*([ .''-][[:alpha:]]+)*[.]?$', 'c')),
  CONSTRAINT ck_cliente_correo CHECK (correo IS NULL OR REGEXP_LIKE(correo, '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+[.][A-Za-z]{2,}$')),
  CONSTRAINT ck_cliente_telefono CHECK (telefono IS NULL OR REGEXP_LIKE(telefono, '^[0-9]{10}$')),
  CONSTRAINT ck_cliente_contacto CHECK (correo IS NOT NULL OR telefono IS NOT NULL)
);

CREATE TABLE RESERVA (
  folio         INT AUTO_INCREMENT,
  fecha_compra  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  estado        ENUM('Pendiente','Pagada','Cancelada') NOT NULL DEFAULT 'Pendiente',
  id_cliente    INT NOT NULL,
  CONSTRAINT pk_reserva PRIMARY KEY (folio),
  CONSTRAINT ck_reserva_fecha CHECK (fecha_compra >= '2024-01-01'),
  CONSTRAINT fk_reserva_cliente FOREIGN KEY (id_cliente)
    REFERENCES CLIENTE(id_cliente) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE TIPO_PASAJERO (
  id_tipo               TINYINT AUTO_INCREMENT,
  nombre                VARCHAR(20)  NOT NULL,
  porcentaje_descuento  DECIMAL(5,2) NOT NULL DEFAULT 0,
  CONSTRAINT pk_tipo_pasajero PRIMARY KEY (id_tipo),
  CONSTRAINT uq_tipo_nombre UNIQUE (nombre),
  CONSTRAINT ck_tipo_nombre CHECK (CHAR_LENGTH(nombre) >= 3 AND REGEXP_LIKE(nombre, '^[[:upper:]][[:alpha:]]*([ .''-][[:alpha:]]+)*[.]?$', 'c')),
  CONSTRAINT ck_tipo_descuento CHECK (porcentaje_descuento BETWEEN 0 AND 100)
);

CREATE TABLE BOLETO (
  id_boleto        INT AUTO_INCREMENT,
  nombre_pasajero  VARCHAR(100) NOT NULL,
  num_asiento      TINYINT UNSIGNED NOT NULL,
  precio_final     DECIMAL(8,2) NOT NULL,
  estado           ENUM('Apartado','Pagado','Cancelado','Usado') NOT NULL DEFAULT 'Apartado',
  folio            INT NOT NULL,
  id_corrida       INT NOT NULL,
  id_tipo          TINYINT NOT NULL,
  CONSTRAINT pk_boleto PRIMARY KEY (id_boleto),
  CONSTRAINT ck_boleto_nombre CHECK (CHAR_LENGTH(nombre_pasajero) >= 5 AND nombre_pasajero LIKE '% %' AND REGEXP_LIKE(nombre_pasajero, '^[[:upper:]][[:alpha:]]*([ .''-][[:alpha:]]+)*[.]?$', 'c')),
  CONSTRAINT ck_boleto_asiento CHECK (num_asiento BETWEEN 1 AND 60),
  CONSTRAINT ck_boleto_precio CHECK (precio_final BETWEEN 0 AND 5000),
  CONSTRAINT fk_boleto_reserva FOREIGN KEY (folio)
    REFERENCES RESERVA(folio) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_boleto_corrida FOREIGN KEY (id_corrida)
    REFERENCES CORRIDA(id_corrida) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_boleto_tipo FOREIGN KEY (id_tipo)
    REFERENCES TIPO_PASAJERO(id_tipo) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE PAGO (
  id_pago     INT AUTO_INCREMENT,
  metodo      ENUM('Efectivo','Tarjeta','Transferencia') NOT NULL,
  monto       DECIMAL(8,2) NOT NULL,
  fecha_pago  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  referencia  VARCHAR(30)  NULL,
  folio       INT          NOT NULL,
  CONSTRAINT pk_pago PRIMARY KEY (id_pago),
  CONSTRAINT uq_pago_referencia UNIQUE (referencia),
  CONSTRAINT ck_pago_monto CHECK (monto BETWEEN 1 AND 50000),
  CONSTRAINT ck_pago_fecha CHECK (fecha_pago >= '2024-01-01'),
  CONSTRAINT ck_pago_referencia CHECK ((metodo = 'Efectivo' AND referencia IS NULL)
                                    OR (metodo <> 'Efectivo' AND referencia IS NOT NULL AND CHAR_LENGTH(TRIM(referencia)) >= 6)),
  CONSTRAINT fk_pago_reserva FOREIGN KEY (folio)
    REFERENCES RESERVA(folio) ON UPDATE CASCADE ON DELETE CASCADE
);

DELIMITER //

CREATE TRIGGER trg_corrida_ins BEFORE INSERT ON CORRIDA
FOR EACH ROW
BEGIN
  DECLARE dur INT;
  DECLARE viaje INT;
  DECLARE ini DATETIME;
  DECLARE fin DATETIME;
  SELECT TIME_TO_SEC(duracion_aprox) DIV 60 INTO dur FROM RUTA WHERE id_ruta = NEW.id_ruta;
  SET viaje = (TIME_TO_SEC(NEW.hora_llegada) - TIME_TO_SEC(NEW.hora_salida)) DIV 60;
  IF viaje < 0 THEN SET viaje = viaje + 1440; END IF;
  SET ini = TIMESTAMP(NEW.fecha, NEW.hora_salida);
  SET fin = ini + INTERVAL viaje MINUTE;
  IF NEW.fecha > CURDATE() + INTERVAL 1 YEAR THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pueden programar corridas a mas de un año';
  END IF;
  IF viaje < dur - 15 OR viaje > dur + 120 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La hora de llegada no corresponde con la duracion de la ruta';
  END IF;
  IF NEW.estado IN ('En curso','Finalizada') AND ini > NOW() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una corrida que aun no sale no puede estar En curso o Finalizada';
  END IF;
  IF NEW.estado <> 'Cancelada' AND EXISTS (
       SELECT 1 FROM CORRIDA c
        WHERE c.id_corrida <> IFNULL(NEW.id_corrida, 0)
          AND c.estado <> 'Cancelada'
          AND c.id_autobus = NEW.id_autobus
          AND TIMESTAMP(c.fecha, c.hora_salida) < fin
          AND TIMESTAMP(c.fecha, c.hora_llegada) + INTERVAL (c.hora_llegada < c.hora_salida) DAY > ini) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El autobus ya tiene otra corrida en ese horario';
  END IF;
  IF NEW.estado <> 'Cancelada' AND EXISTS (
       SELECT 1 FROM CORRIDA c
        WHERE c.id_corrida <> IFNULL(NEW.id_corrida, 0)
          AND c.estado <> 'Cancelada'
          AND c.id_conductor = NEW.id_conductor
          AND TIMESTAMP(c.fecha, c.hora_salida) < fin
          AND TIMESTAMP(c.fecha, c.hora_llegada) + INTERVAL (c.hora_llegada < c.hora_salida) DAY > ini) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El conductor ya tiene otra corrida en ese horario';
  END IF;
END//

CREATE TRIGGER trg_corrida_upd BEFORE UPDATE ON CORRIDA
FOR EACH ROW
BEGIN
  DECLARE dur INT;
  DECLARE viaje INT;
  DECLARE ini DATETIME;
  DECLARE fin DATETIME;
  SELECT TIME_TO_SEC(duracion_aprox) DIV 60 INTO dur FROM RUTA WHERE id_ruta = NEW.id_ruta;
  SET viaje = (TIME_TO_SEC(NEW.hora_llegada) - TIME_TO_SEC(NEW.hora_salida)) DIV 60;
  IF viaje < 0 THEN SET viaje = viaje + 1440; END IF;
  SET ini = TIMESTAMP(NEW.fecha, NEW.hora_salida);
  SET fin = ini + INTERVAL viaje MINUTE;
  IF OLD.estado IN ('Finalizada','Cancelada') AND NEW.estado <> OLD.estado THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una corrida finalizada o cancelada ya no puede cambiar de estado';
  END IF;
  IF NEW.fecha > CURDATE() + INTERVAL 1 YEAR THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pueden programar corridas a mas de un año';
  END IF;
  IF viaje < dur - 15 OR viaje > dur + 120 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La hora de llegada no corresponde con la duracion de la ruta';
  END IF;
  IF NEW.estado IN ('En curso','Finalizada') AND NEW.estado <> OLD.estado AND ini > NOW() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una corrida que aun no sale no puede estar En curso o Finalizada';
  END IF;
  IF NEW.estado <> 'Cancelada' AND EXISTS (
       SELECT 1 FROM CORRIDA c
        WHERE c.id_corrida <> NEW.id_corrida
          AND c.estado <> 'Cancelada'
          AND c.id_autobus = NEW.id_autobus
          AND TIMESTAMP(c.fecha, c.hora_salida) < fin
          AND TIMESTAMP(c.fecha, c.hora_llegada) + INTERVAL (c.hora_llegada < c.hora_salida) DAY > ini) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El autobus ya tiene otra corrida en ese horario';
  END IF;
  IF NEW.estado <> 'Cancelada' AND EXISTS (
       SELECT 1 FROM CORRIDA c
        WHERE c.id_corrida <> NEW.id_corrida
          AND c.estado <> 'Cancelada'
          AND c.id_conductor = NEW.id_conductor
          AND TIMESTAMP(c.fecha, c.hora_salida) < fin
          AND TIMESTAMP(c.fecha, c.hora_llegada) + INTERVAL (c.hora_llegada < c.hora_salida) DAY > ini) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El conductor ya tiene otra corrida en ese horario';
  END IF;
END//

CREATE TRIGGER trg_corrida_cancelar AFTER UPDATE ON CORRIDA
FOR EACH ROW
BEGIN
  IF NEW.estado = 'Cancelada' AND OLD.estado <> 'Cancelada' THEN
    UPDATE BOLETO SET estado = 'Cancelado'
     WHERE id_corrida = NEW.id_corrida AND estado IN ('Apartado','Pagado');
  END IF;
END//

CREATE TRIGGER trg_reserva_ins BEFORE INSERT ON RESERVA
FOR EACH ROW
BEGIN
  IF NEW.fecha_compra > NOW() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha de compra no puede ser futura';
  END IF;
  IF NEW.estado <> 'Pendiente' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una reserva nueva debe registrarse como Pendiente';
  END IF;
END//

CREATE TRIGGER trg_reserva_upd BEFORE UPDATE ON RESERVA
FOR EACH ROW
BEGIN
  DECLARE total DECIMAL(10,2);
  DECLARE pagado DECIMAL(10,2);
  IF NEW.fecha_compra > NOW() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha de compra no puede ser futura';
  END IF;
  IF OLD.estado = 'Cancelada' AND NEW.estado <> 'Cancelada' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una reserva cancelada no se puede reactivar';
  END IF;
  IF NEW.estado = 'Pagada' AND OLD.estado <> 'Pagada' THEN
    SELECT IFNULL(SUM(precio_final),0) INTO total FROM BOLETO WHERE folio = NEW.folio AND estado <> 'Cancelado';
    SELECT IFNULL(SUM(monto),0) INTO pagado FROM PAGO WHERE folio = NEW.folio;
    IF total = 0 OR pagado < total THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La reserva no puede quedar Pagada sin boletos o sin pagar el total';
    END IF;
  END IF;
  IF NEW.estado = 'Pendiente' AND OLD.estado = 'Pagada' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una reserva pagada no puede regresar a Pendiente';
  END IF;
END//

CREATE TRIGGER trg_reserva_estado AFTER UPDATE ON RESERVA
FOR EACH ROW
BEGIN
  IF NEW.estado = 'Cancelada' AND OLD.estado <> 'Cancelada' THEN
    UPDATE BOLETO SET estado = 'Cancelado'
     WHERE folio = NEW.folio AND estado IN ('Apartado','Pagado');
  END IF;
  IF NEW.estado = 'Pagada' AND OLD.estado <> 'Pagada' THEN
    UPDATE BOLETO SET estado = 'Pagado'
     WHERE folio = NEW.folio AND estado = 'Apartado';
  END IF;
END//

CREATE TRIGGER trg_boleto_ins BEFORE INSERT ON BOLETO
FOR EACH ROW
BEGIN
  DECLARE cap INT;
  DECLARE base DECIMAL(8,2);
  DECLARE edo VARCHAR(20);
  DECLARE salida DATETIME;
  DECLARE compra DATETIME;
  DECLARE edo_res VARCHAR(20);
  DECLARE descuento DECIMAL(5,2);
  SELECT a.capacidad, c.precio_base, c.estado, TIMESTAMP(c.fecha, c.hora_salida)
    INTO cap, base, edo, salida
    FROM CORRIDA c JOIN AUTOBUS a ON a.id_autobus = c.id_autobus
   WHERE c.id_corrida = NEW.id_corrida;
  SELECT fecha_compra, estado INTO compra, edo_res FROM RESERVA WHERE folio = NEW.folio;
  SELECT porcentaje_descuento INTO descuento FROM TIPO_PASAJERO WHERE id_tipo = NEW.id_tipo;
  IF edo_res <> 'Pendiente' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo se pueden agregar boletos a una reserva Pendiente';
  END IF;
  IF NEW.estado = 'Pagado' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un boleto queda Pagado solo cuando se paga su reserva';
  END IF;
  IF NEW.num_asiento > cap THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El asiento no existe en el autobus de esta corrida';
  END IF;
  IF NEW.precio_final <> ROUND(base * (1 - descuento / 100), 2) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El precio no corresponde al precio base con el descuento del tipo de pasajero';
  END IF;
  IF compra > salida THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se puede comprar un boleto despues de la salida de la corrida';
  END IF;
  IF NEW.estado = 'Apartado' AND NOW() > salida AND @carga_inicial IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La corrida ya salio; ya no se pueden vender boletos';
  END IF;
  IF edo = 'Cancelada' AND NEW.estado <> 'Cancelado' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se pueden vender boletos de una corrida cancelada';
  END IF;
  IF NEW.estado = 'Usado' AND edo <> 'Finalizada' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un boleto solo puede estar Usado si la corrida ya finalizo';
  END IF;
  IF NEW.estado <> 'Cancelado' AND EXISTS (
       SELECT 1 FROM BOLETO b
        WHERE b.id_corrida = NEW.id_corrida
          AND b.num_asiento = NEW.num_asiento
          AND b.estado <> 'Cancelado') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El asiento ya esta ocupado en esta corrida';
  END IF;
END//

CREATE TRIGGER trg_boleto_upd BEFORE UPDATE ON BOLETO
FOR EACH ROW
BEGIN
  DECLARE cap INT;
  DECLARE base DECIMAL(8,2);
  DECLARE edo VARCHAR(20);
  DECLARE edo_res VARCHAR(20);
  DECLARE descuento DECIMAL(5,2);
  SELECT a.capacidad, c.precio_base, c.estado
    INTO cap, base, edo
    FROM CORRIDA c JOIN AUTOBUS a ON a.id_autobus = c.id_autobus
   WHERE c.id_corrida = NEW.id_corrida;
  SELECT estado INTO edo_res FROM RESERVA WHERE folio = NEW.folio;
  SELECT porcentaje_descuento INTO descuento FROM TIPO_PASAJERO WHERE id_tipo = NEW.id_tipo;
  IF OLD.estado IN ('Cancelado','Usado') AND NEW.estado <> OLD.estado THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un boleto cancelado o usado ya no puede cambiar de estado';
  END IF;
  IF NEW.estado = 'Pagado' AND OLD.estado <> 'Pagado' AND edo_res <> 'Pagada' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un boleto queda Pagado solo cuando se paga su reserva';
  END IF;
  IF NEW.num_asiento > cap THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El asiento no existe en el autobus de esta corrida';
  END IF;
  IF (NEW.precio_final <> OLD.precio_final OR NEW.id_tipo <> OLD.id_tipo OR NEW.id_corrida <> OLD.id_corrida)
     AND NEW.precio_final <> ROUND(base * (1 - descuento / 100), 2) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El precio no corresponde al precio base con el descuento del tipo de pasajero';
  END IF;
  IF NEW.estado = 'Usado' AND edo <> 'Finalizada' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un boleto solo puede estar Usado si la corrida ya finalizo';
  END IF;
  IF NEW.estado <> 'Cancelado' AND EXISTS (
       SELECT 1 FROM BOLETO b
        WHERE b.id_corrida = NEW.id_corrida
          AND b.num_asiento = NEW.num_asiento
          AND b.estado <> 'Cancelado'
          AND b.id_boleto <> NEW.id_boleto) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El asiento ya esta ocupado en esta corrida';
  END IF;
END//

CREATE TRIGGER trg_pago_ins BEFORE INSERT ON PAGO
FOR EACH ROW
BEGIN
  DECLARE compra DATETIME;
  DECLARE edo VARCHAR(20);
  DECLARE total DECIMAL(10,2);
  DECLARE pagado DECIMAL(10,2);
  SELECT fecha_compra, estado INTO compra, edo FROM RESERVA WHERE folio = NEW.folio;
  SELECT IFNULL(SUM(precio_final),0) INTO total FROM BOLETO WHERE folio = NEW.folio AND estado <> 'Cancelado';
  SELECT IFNULL(SUM(monto),0) INTO pagado FROM PAGO WHERE folio = NEW.folio;
  IF NEW.fecha_pago > NOW() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha de pago no puede ser futura';
  END IF;
  IF NEW.fecha_pago < compra THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El pago no puede ser anterior a la reserva';
  END IF;
  IF edo = 'Cancelada' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se puede pagar una reserva cancelada';
  END IF;
  IF edo = 'Pagada' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La reserva ya esta pagada';
  END IF;
  IF total = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se puede pagar una reserva sin boletos';
  END IF;
  IF pagado + NEW.monto > total THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El pago excede el total de la reserva';
  END IF;
END//

CREATE TRIGGER trg_pago_completa AFTER INSERT ON PAGO
FOR EACH ROW
BEGIN
  DECLARE total DECIMAL(10,2);
  DECLARE pagado DECIMAL(10,2);
  SELECT IFNULL(SUM(precio_final),0) INTO total FROM BOLETO WHERE folio = NEW.folio AND estado <> 'Cancelado';
  SELECT IFNULL(SUM(monto),0) INTO pagado FROM PAGO WHERE folio = NEW.folio;
  IF pagado >= total THEN
    UPDATE RESERVA SET estado = 'Pagada' WHERE folio = NEW.folio;
  END IF;
END//

CREATE TRIGGER trg_pago_upd BEFORE UPDATE ON PAGO
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un pago registrado no se puede modificar';
END//

CREATE TRIGGER trg_pago_del BEFORE DELETE ON PAGO
FOR EACH ROW
BEGIN
  IF (SELECT estado FROM RESERVA WHERE folio = OLD.folio) = 'Pagada' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se puede borrar un pago de una reserva ya pagada';
  END IF;
END//

DELIMITER ;

DELIMITER //

CREATE FUNCTION fn_precio_boleto(p_corrida INT, p_tipo TINYINT)
RETURNS DECIMAL(8,2)
READS SQL DATA
BEGIN
  DECLARE v_base DECIMAL(8,2);
  DECLARE v_desc DECIMAL(5,2);
  SELECT precio_base INTO v_base FROM CORRIDA WHERE id_corrida = p_corrida;
  SELECT porcentaje_descuento INTO v_desc FROM TIPO_PASAJERO WHERE id_tipo = p_tipo;
  RETURN ROUND(v_base * (1 - v_desc / 100), 2);
END//

CREATE FUNCTION fn_lugares_libres(p_corrida INT)
RETURNS INT
READS SQL DATA
BEGIN
  DECLARE v_cap INT;
  DECLARE v_ocupados INT;
  SELECT a.capacidad INTO v_cap
    FROM CORRIDA c JOIN AUTOBUS a ON a.id_autobus = c.id_autobus
   WHERE c.id_corrida = p_corrida;
  SELECT COUNT(*) INTO v_ocupados FROM BOLETO
   WHERE id_corrida = p_corrida AND estado <> 'Cancelado';
  RETURN v_cap - v_ocupados;
END//

CREATE FUNCTION fn_ocupacion(p_corrida INT)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
  DECLARE v_cap INT;
  SELECT a.capacidad INTO v_cap
    FROM CORRIDA c JOIN AUTOBUS a ON a.id_autobus = c.id_autobus
   WHERE c.id_corrida = p_corrida;
  RETURN ROUND((v_cap - fn_lugares_libres(p_corrida)) * 100 / v_cap, 2);
END//

CREATE FUNCTION fn_total_reserva(p_folio INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
  DECLARE v_total DECIMAL(10,2);
  SELECT IFNULL(SUM(precio_final), 0) INTO v_total FROM BOLETO
   WHERE folio = p_folio AND estado <> 'Cancelado';
  RETURN v_total;
END//

CREATE FUNCTION fn_pagado_reserva(p_folio INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
  DECLARE v_pagado DECIMAL(10,2);
  SELECT IFNULL(SUM(monto), 0) INTO v_pagado FROM PAGO WHERE folio = p_folio;
  RETURN v_pagado;
END//

CREATE FUNCTION fn_saldo_reserva(p_folio INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
  DECLARE v_estado VARCHAR(20);
  SELECT estado INTO v_estado FROM RESERVA WHERE folio = p_folio;
  IF v_estado = 'Cancelada' THEN
    RETURN 0;
  END IF;
  RETURN fn_total_reserva(p_folio) - fn_pagado_reserva(p_folio);
END//

CREATE FUNCTION fn_duracion_viaje(p_corrida INT)
RETURNS TIME
READS SQL DATA
BEGIN
  DECLARE v_sal TIME;
  DECLARE v_lle TIME;
  DECLARE v_min INT;
  SELECT hora_salida, hora_llegada INTO v_sal, v_lle FROM CORRIDA WHERE id_corrida = p_corrida;
  SET v_min = (TIME_TO_SEC(v_lle) - TIME_TO_SEC(v_sal)) DIV 60;
  IF v_min < 0 THEN SET v_min = v_min + 1440; END IF;
  RETURN SEC_TO_TIME(v_min * 60);
END//

CREATE FUNCTION fn_nombre_cliente(p_cliente INT)
RETURNS VARCHAR(141)
READS SQL DATA
BEGIN
  DECLARE v_nombre VARCHAR(141);
  SELECT CONCAT(nombre, ' ', apellidos) INTO v_nombre FROM CLIENTE WHERE id_cliente = p_cliente;
  RETURN v_nombre;
END//

CREATE PROCEDURE sp_vender_boleto(
  IN  p_folio     INT,
  IN  p_cliente   INT,
  IN  p_corrida   INT,
  IN  p_asiento   TINYINT,
  IN  p_tipo      TINYINT,
  IN  p_pasajero  VARCHAR(100),
  OUT p_folio_out INT,
  OUT p_boleto    INT)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;
  START TRANSACTION;
    IF p_folio IS NULL THEN
      INSERT INTO RESERVA (estado, id_cliente) VALUES ('Pendiente', p_cliente);
      SET p_folio = LAST_INSERT_ID();
    END IF;
    INSERT INTO BOLETO (nombre_pasajero, num_asiento, precio_final, estado, folio, id_corrida, id_tipo)
    VALUES (p_pasajero, p_asiento, fn_precio_boleto(p_corrida, p_tipo), 'Apartado', p_folio, p_corrida, p_tipo);
    SET p_boleto = LAST_INSERT_ID();
  COMMIT;
  SET p_folio_out = p_folio;
END//

CREATE PROCEDURE sp_registrar_pago(
  IN p_folio      INT,
  IN p_metodo     VARCHAR(20),
  IN p_monto      DECIMAL(8,2),
  IN p_referencia VARCHAR(30))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;
  START TRANSACTION;
    INSERT INTO PAGO (metodo, monto, referencia, folio)
    VALUES (p_metodo, p_monto, p_referencia, p_folio);
  COMMIT;
  SELECT folio, estado, fn_total_reserva(folio) AS total,
         fn_pagado_reserva(folio) AS pagado, fn_saldo_reserva(folio) AS saldo
    FROM RESERVA WHERE folio = p_folio;
END//

CREATE PROCEDURE sp_cancelar_reserva(IN p_folio INT)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;
  START TRANSACTION;
    IF (SELECT estado FROM RESERVA WHERE folio = p_folio FOR UPDATE) = 'Pagada' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una reserva pagada no se puede cancelar desde taquilla';
    END IF;
    UPDATE RESERVA SET estado = 'Cancelada' WHERE folio = p_folio;
  COMMIT;
END//

CREATE PROCEDURE sp_cambiar_asiento(IN p_boleto INT, IN p_nuevo TINYINT)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;
  START TRANSACTION;
    UPDATE BOLETO SET num_asiento = p_nuevo WHERE id_boleto = p_boleto;
    IF ROW_COUNT() = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ese boleto no existe';
    END IF;
  COMMIT;
END//

CREATE PROCEDURE sp_vender_grupo(
  IN  p_cliente   INT,
  IN  p_corrida   INT,
  IN  p_asientos  VARCHAR(100),
  IN  p_tipo      TINYINT,
  IN  p_apellidos VARCHAR(60),
  OUT p_folio     INT)
BEGIN
  DECLARE v_lista VARCHAR(100);
  DECLARE v_asiento TINYINT;
  DECLARE v_n INT DEFAULT 0;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;
  SET v_lista = REPLACE(p_asientos, ' ', '');
  START TRANSACTION;
    INSERT INTO RESERVA (estado, id_cliente) VALUES ('Pendiente', p_cliente);
    SET p_folio = LAST_INSERT_ID();
    WHILE CHAR_LENGTH(v_lista) > 0 DO
      SET v_asiento = CAST(SUBSTRING_INDEX(v_lista, ',', 1) AS UNSIGNED);
      SET v_n = v_n + 1;
      INSERT INTO BOLETO (nombre_pasajero, num_asiento, precio_final, estado, folio, id_corrida, id_tipo)
      VALUES (CONCAT('Pasajero ', ELT(v_n, 'Uno','Dos','Tres','Cuatro','Cinco','Seis','Siete','Ocho'), ' ', p_apellidos),
              v_asiento, fn_precio_boleto(p_corrida, p_tipo), 'Apartado', p_folio, p_corrida, p_tipo);
      IF LOCATE(',', v_lista) = 0 THEN
        SET v_lista = '';
      ELSE
        SET v_lista = SUBSTRING(v_lista, LOCATE(',', v_lista) + 1);
      END IF;
    END WHILE;
  COMMIT;
END//

DELIMITER ;

CREATE VIEW v_corridas_detalle AS
SELECT c.id_corrida, c.fecha, c.hora_salida, c.hora_llegada, fn_duracion_viaje(c.id_corrida) AS duracion,
       r.nombre_ruta, co.nombre AS ciudad_origen, o.nombre AS terminal_origen,
       cd.nombre AS ciudad_destino, d.nombre AS terminal_destino,
       a.placa, a.clase, a.capacidad, cn.nombre AS conductor,
       c.precio_base, c.estado,
       fn_lugares_libres(c.id_corrida) AS lugares_libres,
       fn_ocupacion(c.id_corrida) AS ocupacion_pct
FROM CORRIDA c
JOIN RUTA r       ON r.id_ruta = c.id_ruta
JOIN TERMINAL o   ON o.id_terminal = r.id_terminal_origen
JOIN TERMINAL d   ON d.id_terminal = r.id_terminal_destino
JOIN CIUDAD co    ON co.id_ciudad = o.id_ciudad
JOIN CIUDAD cd    ON cd.id_ciudad = d.id_ciudad
JOIN AUTOBUS a    ON a.id_autobus = c.id_autobus
JOIN CONDUCTOR cn ON cn.id_conductor = c.id_conductor;

CREATE VIEW v_corridas_disponibles AS
SELECT id_corrida, fecha, hora_salida, hora_llegada, ciudad_origen, ciudad_destino,
       clase, precio_base, lugares_libres
FROM v_corridas_detalle
WHERE estado = 'Programada'
  AND TIMESTAMP(fecha, hora_salida) > NOW()
  AND lugares_libres > 0;

CREATE VIEW v_pasajeros_corrida AS
SELECT b.id_corrida, c.fecha, c.hora_salida, r.nombre_ruta, b.num_asiento,
       b.nombre_pasajero, t.nombre AS tipo_pasajero, b.precio_final, b.estado, b.folio
FROM BOLETO b
JOIN CORRIDA c       ON c.id_corrida = b.id_corrida
JOIN RUTA r          ON r.id_ruta = c.id_ruta
JOIN TIPO_PASAJERO t ON t.id_tipo = b.id_tipo
WHERE b.estado <> 'Cancelado';

CREATE VIEW v_reservas_saldo AS
SELECT r.folio, r.fecha_compra, r.estado, r.id_cliente,
       fn_nombre_cliente(r.id_cliente) AS cliente,
       (SELECT COUNT(*) FROM BOLETO b WHERE b.folio = r.folio AND b.estado <> 'Cancelado') AS boletos,
       fn_total_reserva(r.folio) AS total,
       fn_pagado_reserva(r.folio) AS pagado,
       fn_saldo_reserva(r.folio) AS saldo
FROM RESERVA r;

CREATE VIEW v_ventas_por_ruta AS
SELECT r.id_ruta, r.nombre_ruta,
       COUNT(b.id_boleto) AS boletos_vendidos,
       IFNULL(SUM(b.precio_final), 0) AS ingresos,
       ROUND(IFNULL(AVG(b.precio_final), 0), 2) AS precio_promedio
FROM RUTA r
LEFT JOIN CORRIDA c ON c.id_ruta = r.id_ruta
LEFT JOIN BOLETO b  ON b.id_corrida = c.id_corrida AND b.estado <> 'Cancelado'
GROUP BY r.id_ruta, r.nombre_ruta;

CREATE VIEW v_ingresos_por_dia AS
SELECT DATE(fecha_pago) AS dia, metodo, COUNT(*) AS pagos, SUM(monto) AS total
FROM PAGO
GROUP BY DATE(fecha_pago), metodo;

CREATE VIEW v_clientes_frecuentes AS
SELECT cl.id_cliente, CONCAT(cl.nombre, ' ', cl.apellidos) AS cliente, cl.correo, cl.telefono,
       COUNT(DISTINCT r.folio) AS reservas,
       COUNT(b.id_boleto) AS boletos,
       IFNULL(SUM(b.precio_final), 0) AS total_comprado
FROM CLIENTE cl
LEFT JOIN RESERVA r ON r.id_cliente = cl.id_cliente AND r.estado <> 'Cancelada'
LEFT JOIN BOLETO b  ON b.folio = r.folio AND b.estado <> 'Cancelado'
GROUP BY cl.id_cliente, cl.nombre, cl.apellidos, cl.correo, cl.telefono;

CREATE VIEW v_agenda_conductores AS
SELECT cn.id_conductor, cn.nombre AS conductor, cn.num_licencia,
       c.id_corrida, c.fecha, c.hora_salida, c.hora_llegada, r.nombre_ruta, a.placa, c.estado
FROM CONDUCTOR cn
JOIN CORRIDA c ON c.id_conductor = cn.id_conductor
JOIN RUTA r    ON r.id_ruta = c.id_ruta
JOIN AUTOBUS a ON a.id_autobus = c.id_autobus;

SET @carga_inicial = 1;

INSERT INTO CIUDAD (nombre, entidad_fed) VALUES
 ('Tlaxcala','Tlaxcala'),
 ('Apizaco','Tlaxcala'),
 ('Huamantla','Tlaxcala'),
 ('Puebla','Puebla'),
 ('Ciudad de México','Ciudad de México');

INSERT INTO TERMINAL (nombre, direccion, id_ciudad) VALUES
 ('Central Tlaxcala','Blvd. Revolución 1, Centro',1),
 ('Terminal Apizaco','Av. 16 de Septiembre 45, Centro',2),
 ('Terminal Huamantla','Calle Juárez 210, Centro',3),
 ('CAPU','Blvd. Norte 4222, Las Cuartillas',4),
 ('TAPO','Calz. Ignacio Zaragoza 200, Venustiano Carranza',5),
 ('Central del Norte','Av. de los 100 Metros 4907, Magdalena de las Salinas',5);

INSERT INTO RUTA (nombre_ruta, distancia_km, duracion_aprox, id_terminal_origen, id_terminal_destino) VALUES
 ('Tlaxcala - CDMX (TAPO)',118.0,'02:00:00',1,5),
 ('CDMX (TAPO) - Tlaxcala',118.0,'02:00:00',5,1),
 ('Tlaxcala - Puebla (CAPU)',36.5,'00:50:00',1,4),
 ('Puebla (CAPU) - Tlaxcala',36.5,'00:50:00',4,1),
 ('Apizaco - CDMX (Norte)',137.0,'02:20:00',2,6),
 ('Huamantla - Puebla (CAPU)',48.0,'01:05:00',3,4);

INSERT INTO CONDUCTOR (nombre, num_licencia, telefono) VALUES
 ('Roberto Hernández Flores','LF-TL-102938','2461234567'),
 ('Miguel Ángel Sánchez Pérez','LF-TL-564738','2469876543'),
 ('José Luis Cuapio Torres','LF-PU-778812',NULL),
 ('Arturo Muñoz Rivera','LF-MX-339201','5512345678'),
 ('Fernando Xochitiotzi Luna','LF-TL-120044','2414567890');

INSERT INTO AUTOBUS (placa, modelo, clase, capacidad) VALUES
 ('TLX-1023','Volvo 9800','Ejecutiva',36),
 ('TLX-2045','Irizar i6','Primera',44),
 ('TLX-3310','Mercedes-Benz Boxer OF','Económica',40),
 ('PUE-4521','Scania Irizar i8','Ejecutiva',32),
 ('TLX-5098','Volvo 9700','Primera',42);

INSERT INTO TIPO_PASAJERO (nombre, porcentaje_descuento) VALUES
 ('Adulto',0),
 ('Estudiante',50),
 ('INAPAM',50),
 ('Niño',25);

INSERT INTO CORRIDA (fecha, hora_salida, hora_llegada, precio_base, estado, id_ruta, id_autobus, id_conductor) VALUES
 ('2026-12-05','06:00:00','08:00:00',260.00,'Programada',1,1,1),
 ('2026-12-05','09:30:00','11:30:00',245.00,'Programada',1,2,2),
 ('2026-12-05','18:00:00','20:10:00',260.00,'Programada',2,1,1),
 ('2026-12-05','07:15:00','08:05:00',95.00,'Programada',3,3,3),
 ('2026-12-06','13:00:00','13:50:00',95.00,'Programada',4,3,3),
 ('2026-12-06','08:00:00','10:20:00',280.00,'Programada',5,4,4),
 ('2026-12-07','10:00:00','11:05:00',110.00,'Programada',6,5,5),
 ('2026-12-01','06:00:00','08:00:00',260.00,'Finalizada',1,2,2);

INSERT INTO CLIENTE (nombre, apellidos, correo, telefono) VALUES
 ('Diego','Robles de la Fuente','diego.robles@correo.com','2461112233'),
 ('Ana Karen','Pérez Morales','ana.perez@correo.com','2462223344'),
 ('Luis','Martínez Rojas',NULL,'2463334455'),
 ('María Fernanda','García Sánchez','mafer.garcia@correo.com',NULL),
 ('Carlos','Domínguez Rivera','carlos.dr@correo.com','5554445566'),
 ('Sofía','Zempoalteca Juárez','sofia.zj@correo.com','2415556677');

INSERT INTO RESERVA (fecha_compra, estado, id_cliente) VALUES
 ('2026-11-28 10:15:00','Pendiente',1),
 ('2026-11-28 12:40:00','Pendiente',2),
 ('2026-11-29 09:05:00','Pendiente',3),
 ('2026-11-29 17:30:00','Pendiente',4),
 ('2026-11-30 08:20:00','Pendiente',5),
 ('2026-11-25 19:00:00','Pendiente',6);

INSERT INTO BOLETO (nombre_pasajero, num_asiento, precio_final, estado, folio, id_corrida, id_tipo) VALUES
 ('Diego Robles de la Fuente',12,130.00,'Apartado',1,1,2),
 ('Ana Karen Pérez Morales',5,245.00,'Apartado',2,2,1),
 ('Jorge Pérez Morales',6,122.50,'Apartado',2,2,2),
 ('Valeria Pérez Morales',7,183.75,'Apartado',2,2,4),
 ('Rosa Morales Cano',8,122.50,'Apartado',2,2,3),
 ('Luis Martínez Rojas',20,95.00,'Apartado',3,4,1),
 ('María Fernanda García Sánchez',1,280.00,'Apartado',4,6,1),
 ('Emilio García Sánchez',2,140.00,'Apartado',4,6,2),
 ('Carlos Domínguez Rivera',12,260.00,'Cancelado',5,1,1),
 ('Sofía Zempoalteca Juárez',15,260.00,'Usado',6,8,1),
 ('Andrés Zempoalteca Juárez',16,195.00,'Usado',6,8,4);

INSERT INTO PAGO (metodo, monto, fecha_pago, referencia, folio) VALUES
 ('Tarjeta',130.00,'2026-11-28 10:16:00','AUT-558812',1),
 ('Efectivo',400.00,'2026-11-28 12:45:00',NULL,2),
 ('Tarjeta',273.75,'2026-11-28 12:46:00','AUT-559034',2),
 ('Transferencia',420.00,'2026-11-29 17:35:00','SPEI-88213347',4),
 ('Efectivo',455.00,'2026-11-25 19:05:00',NULL,6);

UPDATE RESERVA SET estado = 'Cancelada' WHERE folio = 5;

SET @carga_inicial = NULL;

DROP USER IF EXISTS 'admin_bd'@'localhost', 'gerente1'@'localhost', 'taquilla1'@'localhost', 'logistica1'@'localhost';
DROP ROLE IF EXISTS 'rol_admin', 'rol_gerente', 'rol_taquilla', 'rol_logistica';

CREATE ROLE 'rol_admin', 'rol_gerente', 'rol_taquilla', 'rol_logistica';

GRANT ALL PRIVILEGES ON boletos_autobus.* TO 'rol_admin';

GRANT SELECT ON boletos_autobus.* TO 'rol_gerente';

GRANT SELECT ON boletos_autobus.v_corridas_disponibles TO 'rol_taquilla';
GRANT SELECT ON boletos_autobus.v_corridas_detalle     TO 'rol_taquilla';
GRANT SELECT ON boletos_autobus.v_pasajeros_corrida    TO 'rol_taquilla';
GRANT SELECT ON boletos_autobus.v_reservas_saldo       TO 'rol_taquilla';
GRANT SELECT ON boletos_autobus.TIPO_PASAJERO          TO 'rol_taquilla';
GRANT SELECT, INSERT, UPDATE ON boletos_autobus.CLIENTE TO 'rol_taquilla';
GRANT EXECUTE ON PROCEDURE boletos_autobus.sp_vender_boleto    TO 'rol_taquilla';
GRANT EXECUTE ON PROCEDURE boletos_autobus.sp_vender_grupo     TO 'rol_taquilla';
GRANT EXECUTE ON PROCEDURE boletos_autobus.sp_registrar_pago   TO 'rol_taquilla';
GRANT EXECUTE ON PROCEDURE boletos_autobus.sp_cancelar_reserva TO 'rol_taquilla';
GRANT EXECUTE ON PROCEDURE boletos_autobus.sp_cambiar_asiento  TO 'rol_taquilla';
GRANT EXECUTE ON FUNCTION boletos_autobus.fn_precio_boleto     TO 'rol_taquilla';
GRANT EXECUTE ON FUNCTION boletos_autobus.fn_lugares_libres    TO 'rol_taquilla';
GRANT EXECUTE ON FUNCTION boletos_autobus.fn_saldo_reserva     TO 'rol_taquilla';

GRANT SELECT ON boletos_autobus.* TO 'rol_logistica';
GRANT INSERT, UPDATE ON boletos_autobus.CORRIDA   TO 'rol_logistica';
GRANT INSERT, UPDATE ON boletos_autobus.AUTOBUS   TO 'rol_logistica';
GRANT INSERT, UPDATE ON boletos_autobus.CONDUCTOR TO 'rol_logistica';
GRANT INSERT, UPDATE ON boletos_autobus.RUTA      TO 'rol_logistica';
GRANT INSERT, UPDATE ON boletos_autobus.TERMINAL  TO 'rol_logistica';
GRANT INSERT, UPDATE ON boletos_autobus.CIUDAD    TO 'rol_logistica';

CREATE USER 'admin_bd'@'localhost'   IDENTIFIED BY 'SoyElAdmin#XD2026'   FAILED_LOGIN_ATTEMPTS 5 PASSWORD_LOCK_TIME 1;
CREATE USER 'gerente1'@'localhost'   IDENTIFIED BY 'ElJefeDeJefes$777'   FAILED_LOGIN_ATTEMPTS 5 PASSWORD_LOCK_TIME 1;
CREATE USER 'taquilla1'@'localhost'  IDENTIFIED BY 'ChambeaNoLlores#2026'  FAILED_LOGIN_ATTEMPTS 5 PASSWORD_LOCK_TIME 1;
CREATE USER 'logistica1'@'localhost' IDENTIFIED BY 'AhiVieneElCamion#88' FAILED_LOGIN_ATTEMPTS 5 PASSWORD_LOCK_TIME 1;

GRANT 'rol_admin'     TO 'admin_bd'@'localhost';
GRANT 'rol_gerente'   TO 'gerente1'@'localhost';
GRANT 'rol_taquilla'  TO 'taquilla1'@'localhost';
GRANT 'rol_logistica' TO 'logistica1'@'localhost';

SET DEFAULT ROLE 'rol_admin'     TO 'admin_bd'@'localhost';
SET DEFAULT ROLE 'rol_gerente'   TO 'gerente1'@'localhost';
SET DEFAULT ROLE 'rol_taquilla'  TO 'taquilla1'@'localhost';
SET DEFAULT ROLE 'rol_logistica' TO 'logistica1'@'localhost';

FLUSH PRIVILEGES;
