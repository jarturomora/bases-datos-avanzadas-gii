-- Ejecuta estas consultas antes y después de index_creation.sql.
-- La opción ANALYZE de EXPLAIN ejecuta cada SELECT y mide filas y tiempos reales.
-- BUFFERS muestra cuántos bloques se encontraron en caché o se leyeron.

-- 1) Igualdad por correo. El B-tree permite localizar un único cliente.
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, nombre, email
FROM clientes
WHERE email = 'cliente500@example.com';

-- 2) Rango por fecha. El límite se calcula una sola vez a partir de clientes,
-- de modo que el rango sigue cubriendo los mismos datos al repetir la práctica otro día.
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*)
FROM llamadas
WHERE fecha_llamada >= (SELECT max(fecha_alta) FROM clientes) - INTERVAL '7 days';

-- 3) JOIN selectivo. La igualdad sobre cliente_id y el rango por fecha coinciden
-- con el orden del índice compuesto en llamadas.
EXPLAIN (ANALYZE, BUFFERS)
SELECT c.nombre, l.id, l.fecha_llamada
FROM clientes AS c
JOIN llamadas AS l ON l.cliente_id = c.id
WHERE c.id = 500
  AND l.fecha_llamada >= (SELECT max(fecha_alta) FROM clientes) - INTERVAL '30 days';

-- 4) Índice parcial. El predicado de estado permite buscar el cliente dentro
-- del subconjunto de llamadas atendidas.
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, fecha_llamada
FROM llamadas
WHERE cliente_id = 500
  AND estado = 'ATENDIDA';

-- 5) Índice de expresión. El filtro debe aplicar lower() a la columna.
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, nombre, email
FROM clientes
WHERE lower(email) = lower('CLIENTE500@EXAMPLE.COM');

-- 6) Trigramas. El patrón '%999%' encuentra a Cliente 999 y permite
-- observar un Bitmap Index Scan con el índice GIN en la carga de la práctica.
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, nombre
FROM clientes
WHERE nombre ILIKE '%999%';

-- 7) JOIN de todas las llamadas. La agregación necesita examinar toda la
-- tabla, por lo que un Seq Scan puede ser más barato. Compáralo con la consulta 3.
EXPLAIN (ANALYZE, BUFFERS)
SELECT c.pais, l.estado, avg(l.duracion_seg)::int AS dur_media
FROM llamadas AS l
JOIN clientes AS c ON c.id = l.cliente_id
GROUP BY c.pais, l.estado
ORDER BY c.pais, l.estado;
