-- Crea los índices secundarios después de tomar las medidas de referencia.
-- IF NOT EXISTS permite volver a ejecutar el script con los mismos nombres.
-- ANALYZE recoge también estadísticas de la expresión lower(email).
BEGIN;

-- 1) Un B-tree simple admite búsquedas por igualdad y por rango.
CREATE INDEX IF NOT EXISTS idx_clientes_email ON clientes (email);

-- 2) Con la fecha como primera clave, el motor puede acotar el intervalo
-- aunque la consulta incluya llamadas de todos los clientes.
CREATE INDEX IF NOT EXISTS idx_llamadas_fecha ON llamadas (fecha_llamada);

-- 3) Primero se localiza el cliente y luego se recorre su rango de fechas.
CREATE INDEX IF NOT EXISTS idx_llamadas_cliente_fecha ON llamadas (cliente_id, fecha_llamada);

-- 4) Solo se indexan llamadas atendidas. El planificador puede usar el índice
-- cuando el filtro de la consulta implica este predicado.
CREATE INDEX IF NOT EXISTS idx_llamadas_atendidas ON llamadas (cliente_id)
WHERE estado = 'ATENDIDA';

-- 5) Se indexa el resultado de lower(email) para búsquedas sin distinguir
-- mayúsculas de minúsculas.
CREATE INDEX IF NOT EXISTS idx_clientes_lower_email ON clientes (lower(email));

-- 6) gin_trgm_ops se instala con pg_trgm y permite localizar candidatos
-- para búsquedas como ILIKE '%999%' aunque el patrón empiece con un comodín.
CREATE INDEX IF NOT EXISTS idx_clientes_nombre_trgm ON clientes USING gin (nombre gin_trgm_ops);

ANALYZE clientes;

COMMIT;
