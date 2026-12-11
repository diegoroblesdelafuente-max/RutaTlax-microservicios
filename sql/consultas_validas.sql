USE boletos_autobus;

SELECT * FROM CLIENTE;

SELECT nombre, apellidos, telefono
FROM CLIENTE
ORDER BY apellidos;

SELECT placa, modelo, clase, capacidad
FROM AUTOBUS
WHERE clase = 'Ejecutiva';

SELECT id_corrida, fecha, hora_salida, precio_base
FROM CORRIDA
WHERE fecha BETWEEN '2026-12-05' AND '2026-12-07'
ORDER BY fecha, hora_salida;

SELECT nombre_ruta, distancia_km, duracion_aprox
FROM RUTA
WHERE nombre_ruta LIKE '%CDMX%';

SELECT nombre_pasajero, num_asiento, precio_final, estado
FROM BOLETO
WHERE estado IN ('Pagado', 'Apartado')
ORDER BY precio_final DESC;

SELECT nombre, apellidos
FROM CLIENTE
WHERE correo IS NULL;

SELECT COUNT(*) AS total_boletos,
       SUM(precio_final) AS total_vendido,
       AVG(precio_final) AS precio_promedio,
       MAX(precio_final) AS boleto_mas_caro,
       MIN(precio_final) AS boleto_mas_barato
FROM BOLETO
WHERE estado <> 'Cancelado';

SELECT t.nombre AS terminal, c.nombre AS ciudad, c.entidad_fed
FROM TERMINAL t
JOIN CIUDAD c ON c.id_ciudad = t.id_ciudad
ORDER BY c.entidad_fed, c.nombre;

SELECT b.nombre_pasajero, b.num_asiento, r.nombre_ruta, c.fecha, c.hora_salida
FROM BOLETO b
JOIN CORRIDA c ON c.id_corrida = b.id_corrida
JOIN RUTA r ON r.id_ruta = c.id_ruta
WHERE b.estado <> 'Cancelado'
ORDER BY c.fecha, c.hora_salida, b.num_asiento;

SELECT cl.nombre, cl.apellidos, r.folio, r.fecha_compra, r.estado
FROM CLIENTE cl
JOIN RESERVA r ON r.id_cliente = cl.id_cliente
ORDER BY r.fecha_compra;

SELECT a.placa, a.modelo, COUNT(c.id_corrida) AS corridas
FROM AUTOBUS a
LEFT JOIN CORRIDA c ON c.id_autobus = a.id_autobus
GROUP BY a.id_autobus, a.placa, a.modelo
ORDER BY corridas DESC;

SELECT r.folio, SUM(b.precio_final) AS total_reserva
FROM RESERVA r
JOIN BOLETO b ON b.folio = r.folio
WHERE b.estado <> 'Cancelado'
GROUP BY r.folio
HAVING SUM(b.precio_final) > 300
ORDER BY total_reserva DESC;

SELECT nombre_pasajero, precio_final
FROM BOLETO
WHERE precio_final > (SELECT AVG(precio_final) FROM BOLETO WHERE estado <> 'Cancelado')
  AND estado <> 'Cancelado';

SELECT nombre, apellidos
FROM CLIENTE
WHERE id_cliente NOT IN (SELECT id_cliente FROM RESERVA WHERE estado = 'Pagada');
