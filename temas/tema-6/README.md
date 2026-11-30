# Tema 6 — Indexación y asociación

Si buscas un correo en una tabla, PostgreSQL puede revisar todos los clientes o usar un índice para llegar a la fila. Para calcular la duración media de todas las llamadas necesita consultar muchas más filas. En esta clase vas a probar las dos consultas, leer sus planes y decidir qué índice tiene sentido en cada caso. Puedes seguir los mismos pasos en casa.

## Antes de empezar

1. Sigue la [guía para arrancar Docker y conectar pgAdmin](postgres-tema-6/README.md).
2. En pgAdmin, abre **Query Tool** sobre la base `demos`. Pega el SQL en el editor, selecciona el bloque que quieres probar y pulsa **Execute script**. Ejecuta cada `EXPLAIN` por separado para poder leer su resultado antes de pasar al siguiente. [Controles del editor de pgAdmin](https://www.pgadmin.org/docs/pgadmin4/latest/query_tool_toolbar.html#query-execution)
3. Si ya completaste la práctica una vez, usa el bloque de [Repetir la práctica](#repetir-la-práctica) antes de empezar. Así podrás observar otra vez los planes de partida.

Comprueba que tienes los datos de la práctica.

```sql
SELECT
  (SELECT count(*) FROM clientes) AS clientes,
  (SELECT count(*) FROM llamadas) AS llamadas;
```

Deberías ver **1.000 clientes y 50.000 llamadas**. Cada llamada tiene un `cliente_id` que la vincula con su cliente. Las dos tablas tienen un índice de clave primaria sobre `id`. Durante la clase añadiremos **índices secundarios** para otras búsquedas.

## 1. Leer tu primer plan

### Buscar un correo concreto

¿Qué trabajo tendrá que hacer PostgreSQL para encontrar al cliente 500? Ejecuta esta consulta y guarda el plan.

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, nombre, email
FROM clientes
WHERE email = 'cliente500@example.com';
```

Un **plan de ejecución** es la lista de pasos que elige PostgreSQL. `EXPLAIN` muestra el plan, `ANALYZE` ejecuta la consulta y mide lo que ocurre, y `BUFFERS` muestra los bloques de datos que se consultaron. Si quieres ver los datos del cliente, ejecuta el `SELECT` sin la primera línea.

Este fragmento salió en PostgreSQL 16 con la carga de la práctica.

```text
Seq Scan on clientes  (cost=0.00..23.50 rows=1 width=41) (actual time=0.086..0.147 rows=1 loops=1)
  Filter: (email = 'cliente500@example.com'::text)
  Rows Removed by Filter: 999
  Buffers: shared read=11 dirtied=11
```

- `Seq Scan` indica que PostgreSQL recorrió la tabla y comprobó el correo de cada fila.
- `rows=1` junto a `actual time` indica que ese paso devolvió una fila. El `rows=1` del primer paréntesis era la estimación. `Rows Removed by Filter: 999` indica cuántas filas descartó al aplicar el filtro.
- `shared read=11` indica que PostgreSQL tuvo que cargar 11 bloques en su caché compartida. `shared hit` cuenta accesos a bloques que ya estaban en esa caché. Los valores pueden variar si repites la consulta.

Ahora añade un índice sobre el correo. Usamos `BEGIN` para hacer la prueba dentro de una transacción que luego podremos deshacer.

```sql
BEGIN;
CREATE INDEX idx_clientes_email ON clientes (email);
```

Repite el mismo `EXPLAIN` en el mismo editor. Busca un cambio parecido a este.

```text
Index Scan using idx_clientes_email on clientes  (cost=0.28..8.29 rows=1 width=41) (actual time=0.022..0.023 rows=1 loops=1)
  Index Cond: (email = 'cliente500@example.com'::text)
  Buffers: shared hit=1 read=2
```

`Index Cond` muestra el criterio con el que PostgreSQL buscó en el índice. El paso devuelve la misma fila y, en esta ejecución, registró tres accesos a bloques. Al comparar dos planes, empieza por **el tipo de acceso, las filas y los bloques**. La caché puede cambiar los tiempos de una ejecución a otra. [Cómo leer EXPLAIN en PostgreSQL](https://www.postgresql.org/docs/16/using-explain.html)

### Calcular medias con todas las llamadas

Sin cerrar la transacción, abre [demo_queries.sql](code/demo_queries.sql) y copia la **consulta 7** en el mismo editor. Combina las llamadas con sus clientes para calcular la duración media por país y estado. Antes de ejecutarla, piensa cuántas llamadas necesita examinar.

```text
->  Hash Join  (cost=33.50..1234.31 rows=50000 width=15) (actual time=0.219..13.129 rows=50000 loops=1)
      Hash Cond: (l.cliente_id = c.id)
      Buffers: shared hit=11 read=569 dirtied=569
      ->  Seq Scan on llamadas l  (cost=0.00..1069.00 rows=50000 width=20) (actual time=0.013..5.302 rows=50000 loops=1)
            Buffers: shared read=569 dirtied=569
```

Sigue la línea de `llamadas`. El recorrido entregó **50.000 filas** al `JOIN` porque todas cuentan para el cálculo. `Hash Join` es la operación que empareja llamadas con clientes mediante una tabla hash en memoria. Al final se devuelven 30 grupos, pero para calcularlos se procesan las 50.000 llamadas.

La proporción de filas que cumple un filtro es su **selectividad**. Buscar un correo concreto y calcular las medias de toda la tabla requieren trabajos distintos. Cuando hace falta recorrer casi toda la tabla, leerla de principio a fin puede ser la opción más barata.

Cierra la transacción para retirar el índice del correo. Haz lo mismo si interrumpes alguno de los experimentos que empiezan con `BEGIN`.

```sql
ROLLBACK;
```

## 2. Cómo se organizan los índices

Un índice es una estructura auxiliar que guarda **claves de búsqueda** y referencias a los datos. Una clave puede ser una columna, como `email`, varias columnas o una expresión, como `lower(email)`. Un índice ocupa espacio y añade trabajo cuando insertas, borras o modificas datos que tiene que representar.

### Índices ordenados y agrupación

Un **índice ordenado** organiza las claves por su valor. Si buscas llamadas de un intervalo, puedes localizar el comienzo del rango y avanzar hasta su final.

- **Con agrupación.** Las filas se guardan físicamente siguiendo el mismo orden de la clave. Los valores próximos tienden a estar en los mismos bloques.
- **Sin agrupación.** El índice tiene su propio orden y apunta a filas que pueden estar repartidas por la tabla.

En PostgreSQL, una clave primaria crea un índice B-tree único. Para reordenar físicamente una tabla se puede usar `CLUSTER`. Las escrituras posteriores pueden cambiar esa agrupación. Si quieres que una consulta devuelva filas en cierto orden, indícalo con `ORDER BY`. [Documentación de CLUSTER](https://www.postgresql.org/docs/16/sql-cluster.html)

### Índices densos y dispersos

Imagina que las filas están ordenadas por identificador y guardadas en tres bloques.

| Bloque | Claves que contiene |
| --- | --- |
| A | 10, 12, 15 |
| B | 20, 23, 26 |
| C | 30, 32, 34 |

- Un **índice denso** representa todas las claves. Si hay duplicados, puede guardar una referencia por fila o agrupar varias referencias en una sola entrada.
- Un **índice disperso** representa solo algunas claves. Si guarda la primera de cada bloque, las entradas son `10 → A`, `20 → B` y `30 → C`.

**Prueba en papel.** ¿A qué bloque irías para buscar el 23 con el índice disperso? Elige el mayor valor del índice que no supere 23. Es 20, así que irías al bloque B y buscarías allí. El índice disperso ocupa menos espacio y depende del orden de las filas para localizar las claves intermedias.

Ahora imagina que insertas el 19 en el bloque B y que los bloques siguen ordenados. En un índice denso se añade su referencia. En el disperso cambia la entrada `20 → B` a `19 → B` porque cambió la primera clave del bloque. Cuando se borra una fila, el índice denso acaba retirando su referencia. En el disperso se actualizan las entradas cuando cambia la clave que representa a un bloque o cuando se crea o se elimina un bloque.

### Índices multinivel y B-tree

Un índice grande se puede organizar en varios niveles. En un **B-tree**, las páginas internas indican por dónde bajar. Las páginas del nivel más bajo, llamadas **hojas**, contienen las entradas que apuntan a las filas. Para buscar una clave se baja desde la raíz a una hoja. Para consultar un rango se encuentra primero su inicio y luego se avanza por las hojas mientras haya claves que cumplan el filtro.

PostgreSQL puede conservar varias versiones de una fila para que cada transacción vea los datos que le corresponden. Parte de la limpieza de las entradas de un B-tree puede ocurrir después del borrado. [Estructura y mantenimiento de B-tree](https://www.postgresql.org/docs/16/btree-implementation.html)

## 3. Probar un índice de dos columnas

Un índice **compuesto** guarda varias columnas. Vamos a crear un B-tree ordenado primero por cliente y después por fecha. Antes de ejecutar, haz una predicción. ¿Qué filtro aprovechará mejor ese orden, el de cliente y fecha o el de fecha para todos los clientes?

```sql
BEGIN;
CREATE INDEX idx_llamadas_cliente_fecha ON llamadas (cliente_id, fecha_llamada);
```

Ejecuta estos dos planes por separado en el mismo editor.

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, fecha_llamada
FROM llamadas
WHERE cliente_id = 500
  AND fecha_llamada >= (SELECT max(fecha_alta) FROM clientes) - INTERVAL '7 days';
```

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, fecha_llamada
FROM llamadas
WHERE fecha_llamada >= (SELECT max(fecha_alta) FROM clientes) - INTERVAL '7 days';
```

Las dos consultas calculan su fecha de corte a partir de los datos. Así puedes repetirlas otro día sobre el mismo intervalo. Si ves un `Seq Scan` en `clientes`, corresponde al cálculo del corte. Para este experimento mira cómo se accede a `llamadas`.

En la primera consulta, PostgreSQL puede ir a las entradas del cliente 500 y recorrer sus fechas. En la segunda, las fechas están repartidas entre los clientes y el plan puede elegir `Seq Scan`. Ahora crea un índice que empiece por la fecha y repite **solo el segundo plan**.

```sql
CREATE INDEX idx_llamadas_fecha ON llamadas (fecha_llamada);
```

En la prueba, la primera consulta usó `idx_llamadas_cliente_fecha` y devolvió 9 filas. La segunda devolvió 5.868 filas con los dos planes. Pasó de `Seq Scan` a `Bitmap Index Scan` sobre `idx_llamadas_fecha`. Mira si ocurre lo mismo en tu entorno. Las fechas pueden estar repartidas por muchos bloques, así que también vale la pena mirar cuántos se visitan. [Índices multicolumna en PostgreSQL](https://www.postgresql.org/docs/16/indexes-multicolumn.html)

```sql
ROLLBACK;
```

## 4. Asociación y colisiones

La **asociación**, también llamada **dispersión** o *hashing*, aplica una función a la clave para decidir en qué cajón (*bucket*) buscar. En la asociación **estática** se fija de antemano el número de cajones.

### Prueba en papel

Dibuja cuatro cajones numerados del 0 al 3, con espacio para dos claves en cada uno. Usa como función el resto de dividir el identificador entre cuatro.

1. Coloca en orden las claves **1, 5, 2 y 6**. ¿Qué cajones quedan llenos?
2. Intenta añadir la clave **9**. ¿Dónde buscarías sitio para ella? ¿Qué revisarías si luego alguien busca la clave **13**?

El 1 y el 5 caen en el cajón 1, y el 2 y el 6 en el 2. Cuando dos claves caen en el mismo cajón se produce una **colisión**. Al insertar el 9, el cajón 1 ya está lleno y se necesita espacio de **desbordamiento**. El 13 también cae en el cajón 1. Para saber si existe, comprobarías las claves de ese cajón y de su desbordamiento.

### Prueba en PostgreSQL

El índice hash de PostgreSQL puede ampliar el número de cajones. Permite buscar por igualdad, como un correo exacto. Un índice ordenado, como el B-tree, permite acotar un rango y recorrer sus claves. [Índices hash](https://www.postgresql.org/docs/16/hash-intro.html) · [Implementación de los cajones](https://www.postgresql.org/docs/16/hash-implementation.html)

Ejecuta las sentencias en orden y observa los dos planes por separado. Haz los pasos en el mismo editor. El último `ROLLBACK` retira el índice hash.

```sql
BEGIN;
CREATE INDEX idx_clientes_email_hash ON clientes USING hash (email);

EXPLAIN (ANALYZE, BUFFERS)
SELECT id, email FROM clientes WHERE email = 'cliente500@example.com';

EXPLAIN (ANALYZE, BUFFERS)
SELECT id, email FROM clientes WHERE email >= 'cliente900@example.com';

ROLLBACK;
```

En la prueba, el correo exacto usó `idx_clientes_email_hash` y el rango recorrió la tabla. El experimento del apartado 1 muestra que un B-tree también puede resolver la igualdad. ¿Qué elegirías para una columna en la que consultas tanto valores exactos como rangos?

## 5. Comparar los siete planes

Ya has probado índices de uno en uno. Ahora puedes usar los dos archivos de la práctica para ver qué cambia al crearlos todos.

1. Copia [demo_queries.sql](code/demo_queries.sql) en el editor de `demos`. Ejecuta cada `EXPLAIN` por separado. Guarda los planes o apunta el acceso principal a cada tabla.
2. Ejecuta el archivo completo [index_creation.sql](code/index_creation.sql). Crea los seis índices secundarios y actualiza las estadísticas de `clientes`, que ayudan al planificador a estimar cuántas filas devolverá cada filtro.
3. Repite las siete consultas. Anota qué índices aparecen y qué consultas siguen recorriendo una tabla.

| Consulta | Qué buscar en el plan |
| --- | --- |
| 1. Correo exacto | `Index Scan` con `idx_clientes_email` para localizar un cliente. |
| 2. Llamadas de siete días | Acceso por `idx_llamadas_fecha`. Fíjate en el paso de `llamadas`. |
| 3. Un cliente y sus llamadas de 30 días | Acceso por `idx_llamadas_cliente_fecha` en `llamadas`. La clave primaria de `clientes` ya puede usarse en la primera medición. |
| 4. Llamadas atendidas de un cliente | Acceso por `idx_llamadas_atendidas`. Es un **índice parcial** porque solo incluye las llamadas con `estado = 'ATENDIDA'`. El filtro de la consulta debe implicar esa condición. |
| 5. Correo sin distinguir mayúsculas | Acceso por `idx_clientes_lower_email`. Es un **índice de expresión** porque guarda el resultado de `lower(email)`, que también aparece en el filtro. |
| 6. Nombre que contiene `999` | `Bitmap Index Scan` con `idx_clientes_nombre_trgm` para encontrar a `Cliente 999`. |
| 7. Todas las llamadas agrupadas por país y estado | Puede seguir usando `Seq Scan` en `llamadas` y `Hash Join` porque el cálculo sigue necesitando todas las llamadas. |

Si ves `Bitmap Index Scan` seguido de `Bitmap Heap Scan`, lee primero el paso del índice. Reúne las ubicaciones de las filas candidatas. Luego PostgreSQL visita los bloques donde están esas filas y, cuando hace falta, vuelve a comprobar la condición. El plan puede variar con los datos y la configuración. [Índices parciales](https://www.postgresql.org/docs/16/indexes-partial.html) · [Índices de expresión](https://www.postgresql.org/docs/16/indexes-expressional.html)

<details>
<summary>Ejecutar la comparación desde PowerShell</summary>

Desde `temas/tema-6/postgres-tema-6`, ejecuta los comandos de uno en uno. El primero y el tercero imprimen los planes en la terminal.

```powershell
Get-Content -Raw -Encoding utf8 ../code/demo_queries.sql | docker compose exec -T demos-db psql -U profesor -d demos -v ON_ERROR_STOP=1
Get-Content -Raw -Encoding utf8 ../code/index_creation.sql | docker compose exec -T demos-db psql -U profesor -d demos -v ON_ERROR_STOP=1
Get-Content -Raw -Encoding utf8 ../code/demo_queries.sql | docker compose exec -T demos-db psql -U profesor -d demos -v ON_ERROR_STOP=1
```

</details>

## 6. Encontrar texto dentro de un nombre

En la consulta 6, `ILIKE '%999%'` busca el número en cualquier parte del nombre, sin distinguir mayúsculas y minúsculas. El primer `%` deja abierto el comienzo del nombre. Un B-tree no puede acotar la búsqueda por prefijo con ese patrón.

Un **trigrama** es un grupo de tres caracteres consecutivos. La extensión `pg_trgm` añade dos espacios al comienzo de cada palabra y uno al final al extraer los grupos. Pruébalo con una palabra corta.

```sql
SELECT show_trgm('gato');
-- {"  g"," ga",ato,gat,"to "}
```

Un índice GIN creado con `gin_trgm_ops` permite buscar candidatos a partir de los trigramas del patrón. PostgreSQL comprueba luego el patrón completo en las filas candidatas. En `'%999%'` puede buscar el trigrama `999`. Si el patrón no aporta trigramas aprovechables o coincide con gran parte de la tabla, el índice puede aportar poco. [Soporte de índices de pg_trgm](https://www.postgresql.org/docs/16/pgtrgm.html#PGTRGM-INDEX)

Los trigramas también permiten buscar nombres con una errata. Prueba con `Clente 999`. La función `similarity()` da una puntuación entre 0 y 1 según los trigramas compartidos. El operador `%` filtra por un umbral de similitud y puede usar el índice. En pgAdmin, ejecuta el `SELECT` por separado para ver las filas y luego ejecuta `COMMIT`.

```sql
BEGIN;
SET LOCAL pg_trgm.similarity_threshold = 0.5;

SELECT nombre, similarity(nombre, 'Clente 999') AS similitud
FROM clientes
WHERE nombre % 'Clente 999'
ORDER BY similitud DESC, nombre
LIMIT 5;

COMMIT;
```

En la práctica, `Cliente 999` obtuvo aproximadamente 0,64. Si quieres recuperar directamente los nombres más próximos con `ORDER BY nombre <-> 'Clente 999' LIMIT 5`, un índice GiST con `gist_trgm_ops` puede devolverlos en orden de distancia. El operador `<->` calcula `1 - similarity()`. [Funciones y operadores de pg_trgm](https://www.postgresql.org/docs/16/pgtrgm.html)

## Para cerrar la clase

- ¿Por qué una búsqueda que devuelve una fila y una media que necesita 50.000 llamadas prefieren planes distintos?
- Si buscas llamadas de todos los clientes entre dos fechas, ¿qué columna pondrías primero en el índice y por qué?
- En el ejercicio de los cajones, ¿qué trabajo añade una colisión? ¿Qué filtro del experimento podría aprovechar un índice que mantiene las claves en orden?

En casa puedes guardar un plan de cada tipo y escribir debajo una frase que explique qué leyó PostgreSQL y por qué crees que eligió ese acceso.

## Repetir la práctica

Ejecuta este bloque sobre `demos` para retirar los seis índices secundarios creados en la clase. Conserva las tablas, las filas y los índices de clave primaria. Después puedes volver al primer `EXPLAIN`.

```sql
DROP INDEX IF EXISTS
  idx_clientes_email,
  idx_llamadas_fecha,
  idx_llamadas_cliente_fecha,
  idx_llamadas_atendidas,
  idx_clientes_lower_email,
  idx_clientes_nombre_trgm;
```

Cuando termines, puedes ejecutar `docker compose down` desde `temas/tema-6/postgres-tema-6`. Los datos se guardan para la próxima sesión.
