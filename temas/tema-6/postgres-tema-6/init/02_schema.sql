-- Un cliente puede tener muchas llamadas. La PK identifica cada cliente y
-- PostgreSQL crea automáticamente un índice B-tree único para garantizarla.
CREATE TABLE IF NOT EXISTS clientes (
  id           BIGSERIAL PRIMARY KEY,
  nombre       TEXT NOT NULL,
  email        TEXT NOT NULL,
  pais         TEXT NOT NULL,
  fecha_alta   DATE NOT NULL DEFAULT CURRENT_DATE
);

-- La FK impide registrar llamadas de clientes inexistentes. PostgreSQL no
-- crea un índice en llamadas.cliente_id al declarar esta restricción.
CREATE TABLE IF NOT EXISTS llamadas (
  id             BIGSERIAL PRIMARY KEY,
  cliente_id     BIGINT NOT NULL REFERENCES clientes(id),
  numero_destino TEXT NOT NULL,
  fecha_llamada  TIMESTAMP NOT NULL,
  duracion_seg   INTEGER NOT NULL,
  estado         TEXT NOT NULL CHECK (estado IN ('ATENDIDA','PERDIDA','OCUPADO')),
  costo_eur      NUMERIC(6,2) NOT NULL
);

-- La tabla llamadas también empieza con su índice de PK. Ejecuta las consultas
-- de referencia antes de añadir los índices secundarios de la práctica.
