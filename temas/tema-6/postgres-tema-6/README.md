# Arrancar PostgreSQL y conectar pgAdmin

## Arrancar el entorno

Con Docker en marcha, abre una terminal en la raíz del repositorio y ejecuta estos comandos.

```sh
cd temas/tema-6/postgres-tema-6
docker compose up --wait --wait-timeout 120
docker compose ps
```

El primer arranque puede tardar un poco mientras PostgreSQL prepara la base y pgAdmin configura su interfaz. Cuando ambos servicios aparezcan como `healthy`, puedes conectarte. Si el arranque se atasca, revisa `docker compose logs demos-db pgadmin` desde este directorio.

## Conectar desde pgAdmin

1. Abre [pgAdmin](http://127.0.0.1:8086) e inicia sesión con `admin@example.com` y contraseña `admin`.
2. En el panel lateral, haz clic derecho en **Servers** y elige **Register → Server**. En **General**, escribe `Tema 6` como nombre.
3. En **Connection**, completa los campos de la tabla y pulsa **Save**.

| Campo | Valor |
| --- | --- |
| Host name/address | `demos-db` |
| Port | `5432` |
| Maintenance database | `demos` |
| Username | `profesor` |
| Password | `postgres` |

Expande **Servers → Tema 6 → Databases**. Si aparece `demos`, ya puedes abrir su **Query Tool** y seguir el [guion de clase](../README.md).

## Conectar desde un cliente instalado en tu equipo

Usa `127.0.0.1:5436` como dirección de PostgreSQL y las mismas credenciales de la tabla. pgAdmin usa `demos-db:5432` porque se conecta desde la red de Docker.

## Si un puerto está ocupado

Crea un archivo `.env` junto a `docker-compose.yml` y elige puertos libres en tu equipo. Por ejemplo, puedes usar estos valores.

```dotenv
TEMA6_POSTGRES_PORT=15436
TEMA6_PGADMIN_PORT=18086
```

Vuelve a ejecutar el comando de arranque. Con esos valores, abre pgAdmin en `http://127.0.0.1:18086` y usa `127.0.0.1:15436` para clientes instalados en tu equipo. Dentro de pgAdmin, la dirección de la base sigue siendo `demos-db:5432`.
