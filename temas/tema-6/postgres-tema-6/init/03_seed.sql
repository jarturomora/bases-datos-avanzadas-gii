-- Carga inicial para un volumen vacío. La transacción agrupa las dos inserciones.
BEGIN;

-- Una semilla fija facilita repetir la distribución en la misma versión de PostgreSQL.
SELECT setseed(0.42);

-- generate_series aporta un identificador ficticio para cada uno de los 1.000 clientes.
-- La fecha de alta más reciente coincide con el día de la carga y sirve de
-- referencia estable para los rangos de la práctica.
INSERT INTO clientes (nombre, email, pais, fecha_alta)
SELECT
  'Cliente ' || n,
  'cliente' || n || '@example.com',
  (ARRAY['ES', 'PT', 'FR', 'DE', 'IT', 'MX', 'AR', 'CO', 'CL', 'PE'])[1 + floor(random() * 10)::int],
  CURRENT_DATE - ((n - 1) % 366)
FROM generate_series(1, 1000) AS serie(n);

-- Cada llamada tiene un cliente del 1 al 1.000, un número ficticio y una fecha
-- en los 60 días anteriores al comienzo del día de carga. floor() reparte
-- las opciones discretas en intervalos de igual amplitud antes de convertirlas a enteros.
INSERT INTO llamadas (cliente_id, numero_destino, fecha_llamada, duracion_seg, estado, costo_eur)
SELECT
  1 + floor(random() * 1000)::int,
  '+34' || (100000000 + floor(random() * 900000000)::int)::text,
  CURRENT_DATE - random() * INTERVAL '60 days',
  floor(random() * 601)::int,
  (ARRAY['ATENDIDA', 'PERDIDA', 'OCUPADO'])[1 + floor(random() * 3)::int],
  round((0.05 + random() * 1.50)::numeric, 2)
FROM generate_series(1, 50000);

-- El planificador usa estas estadísticas para estimar la proporción de filas
-- que cumplen cada filtro y decidir si compensa usar un índice.
ANALYZE clientes;
ANALYZE llamadas;

COMMIT;
