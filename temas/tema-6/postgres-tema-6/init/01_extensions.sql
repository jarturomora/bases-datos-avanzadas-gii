-- pg_trgm añade funciones de similitud y clases de operadores para índices de texto.
-- El índice GIN se crea después de medir las consultas de referencia.
CREATE EXTENSION IF NOT EXISTS pg_trgm;
