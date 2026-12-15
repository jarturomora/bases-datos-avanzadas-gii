# Arrancar PostgreSQL y conectar pgAdmin

## Arrancar el entorno

Con Docker en marcha, abre una terminal en la raíz del repositorio y ejecuta estos comandos.

```sh
cd temas/tema-7/postgres-tema-7
docker compose up -d
docker compose ps
```

En el primer arranque, PostgreSQL crea la base `demos`, las tablas `cuentas` y `pedidos` y la vista `v_info`. Espera a que `db` figure como `healthy` y `pgadmin` esté en ejecución. Si el arranque se atasca, revisa `docker compose logs db pgadmin` desde este directorio.

## Conectar desde pgAdmin

1. Abre [pgAdmin](http://127.0.0.1:8080) e inicia sesión con `admin@example.com` y contraseña `admin`.
2. En el panel lateral, haz clic derecho en **Servers** y elige **Register → Server**. En **General**, escribe `Tema 7` como nombre.
3. En **Connection**, completa los campos de la tabla y pulsa **Save**.

| Campo | Valor |
| --- | --- |
| Host name/address | `db` |
| Port | `5432` |
| Maintenance database | `demos` |
| Username | `profesor` |
| Password | `postgres` |

Expande **Servers → Tema 7 → Databases**. Haz clic derecho en `demos` y elige **Query Tool**. Repite desde el árbol de bases de datos para abrir una segunda pestaña. Ya puedes seguir el [guion de clase](../README.md).

## Archivos de las demostraciones

Los SQL son copias de trabajo para las dos pestañas. Selecciona solo las sentencias del turno actual según el guion.

| Demostración | Sesión A | Sesión B |
| --- | --- | --- |
| READ COMMITTED | [A_read_committed.sql](demos/A_read_committed.sql) | [B_read_committed.sql](demos/B_read_committed.sql) |
| REPEATABLE READ | [A_repeatable_read.sql](demos/A_repeatable_read.sql) | [B_repeatable_read.sql](demos/B_repeatable_read.sql) |
| Interbloqueo | [locks_deadlock_A.sql](demos/locks_deadlock_A.sql) | [locks_deadlock_B.sql](demos/locks_deadlock_B.sql) |

El guion también incluye el SQL de la lectura fantasma. Si quieres consultar el aislamiento de la sesión, ejecuta `SELECT * FROM v_info;` en la pestaña correspondiente. La vista devuelve el usuario, el nivel de aislamiento y la hora del momento de la consulta.

## Conectar desde un cliente instalado en tu equipo

Usa `127.0.0.1:5432` como dirección de PostgreSQL y las mismas credenciales de la tabla. pgAdmin usa `db:5432` dentro de la red de Docker.
