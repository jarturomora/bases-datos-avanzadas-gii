# Tema 7 — Introducción al procesamiento transaccional

Ana quiere transferir 100 a Luis. La base de datos tiene que cambiar dos saldos. ¿Qué pasa si se descuenta el dinero de Ana y falla el ingreso en la cuenta de Luis? ¿Y si otra persona consulta los saldos mientras se hace la transferencia? En esta clase vas a probar las dos situaciones en PostgreSQL, comparar qué ven dos sesiones y provocar un interbloqueo para aprender a reconocerlo.

## Antes de empezar

1. Sigue la [guía para arrancar Docker y conectar pgAdmin](postgres-tema-7/README.md).
2. Abre dos pestañas de **Query Tool** sobre la base `demos`. La primera será **A** y la segunda **B**. Cada pestaña tendrá su propia conexión. En ambas, comprueba que **Auto commit** está activado y **Auto rollback on error** está desactivado. Podrás abrir una transacción explícita con `BEGIN` y ver qué ocurre cuando falla. [Controles del editor de pgAdmin](https://www.pgadmin.org/docs/pgadmin4/latest/query_tool_toolbar.html#query-execution)
3. Ejecuta los bloques en el orden indicado. Selecciona solo el bloque del paso actual y pulsa **Execute script**. Si el mismo bloque aparece en dos pasos, puedes volver a seleccionar el SQL que ya tienes en el editor.

Ejecuta esta consulta en las dos pestañas. El número de conexión debe ser distinto en cada una.

```sql
SELECT pg_backend_pid() AS conexion;
```

En A, comprueba los datos iniciales. La tabla `cuentas` tiene una fila para Ana y otra para Luis. La tabla `pedidos` se usa más adelante.

```sql
SELECT titular, saldo FROM cuentas ORDER BY id;
```

Deberías ver **Ana con 1.000,00 y Luis con 500,00**. Si ya practicaste antes, vuelve a estos valores siguiendo [Repetir la práctica](#repetir-la-práctica).

## 1. Deshacer media transferencia

Una **transacción** agrupa operaciones en una unidad de trabajo. En una transferencia, el descuento y el ingreso forman una sola operación para quien usa la aplicación. En SQL, `BEGIN` abre la transacción, `COMMIT` confirma sus cambios y `ROLLBACK` los descarta. [Tutorial de transacciones de PostgreSQL](https://www.postgresql.org/docs/16/tutorial-transactions.html)

En **A**, inicia la transferencia y consulta los saldos antes de ingresar el dinero en la cuenta de Luis.

```sql
BEGIN;
UPDATE cuentas SET saldo = saldo - 100 WHERE titular = 'Ana';
SELECT titular, saldo FROM cuentas ORDER BY id;
```

A ve su propio descuento. Ana tiene **900,00** y Luis sigue con **500,00**. Deja A abierta y ejecuta el `SELECT` en **B**. ¿Qué saldo esperas ver para Ana? B sigue viendo **1.000,00** porque A todavía tiene la transacción abierta.

Ahora cancela la transferencia en **A** y vuelve a leer los saldos.

```sql
ROLLBACK;
SELECT titular, saldo FROM cuentas ORDER BY id;
```

Ana vuelve a tener **1.000,00**. El primer `UPDATE` había terminado correctamente, pero su cambio pertenecía a una transacción que se deshizo.

## 2. Reconocer las propiedades ACID y los estados

Las cuatro propiedades **ACID** responden a preguntas distintas sobre la transferencia.

| Propiedad | Qué garantiza en el ejemplo |
| --- | --- |
| **Atomicidad** | Se aplican ambos cambios o se descartan ambos. |
| **Consistencia** | La transferencia parte de un estado válido y respeta las reglas de los datos. El esquema exige saldos no negativos y la lógica de la transferencia debe conservar la suma de ambos saldos. |
| **Aislamiento** | El nivel de aislamiento determina qué cambios de otras transacciones puede ver una sesión y cuándo los ve. B nunca vio el descuento sin confirmar. |
| **Durabilidad** | Cuando PostgreSQL confirma la transferencia con la configuración de la práctica, el cambio debe sobrevivir a un fallo del servidor. |

La restricción `CHECK (saldo >= 0)` de `cuentas` permite simular un fallo. Ejecuta este bloque en **A**. El primer cambio abona 100 a Luis y el segundo intenta descontar 2.000 a Ana.

```sql
BEGIN;
UPDATE cuentas SET saldo = saldo + 100 WHERE titular = 'Luis';
UPDATE cuentas SET saldo = saldo - 2000 WHERE titular = 'Ana';
```

Mira **Messages**. PostgreSQL indica que se ha violado una restricción `CHECK`. Ejecuta solo `SELECT titular, saldo FROM cuentas ORDER BY id;` en A. Verás un segundo mensaje indicando que la transacción está abortada y que se ignoran los comandos hasta cerrarla. Ejecuta ahora este bloque.

```sql
ROLLBACK;
SELECT titular, saldo FROM cuentas ORDER BY id;
```

Luis sigue con **500,00**. La restricción evitó un saldo inválido y la atomicidad impidió que quedara aplicado el primer cambio.

| Estado del modelo | Qué está ocurriendo |
| --- | --- |
| **Activa** | La transacción está ejecutando sus operaciones. |
| **Parcialmente comprometida** | Ya terminó su última operación, pero la confirmación aún está pendiente. |
| **Comprometida** | La confirmación ha finalizado correctamente. |
| **Fallida** | Un error impide que la transacción continúe normalmente. |
| **Abortada** | Se han descartado sus cambios. |
| **Terminada** | Su ejecución ha finalizado, tras confirmarse o abortarse. |

En el ejemplo, la transacción pasa de **activa** a **fallida** al violar la restricción. `ROLLBACK` cierra la transacción en esa sesión. La primera actualización había tenido éxito, pero solo el `COMMIT` de la transacción completa habría podido dejarla aplicada.

## 3. Leer dos veces desde la misma transacción

Cada `SELECT` observa una **instantánea** o *snapshot*, es decir, una vista de las versiones de las filas que puede leer. PostgreSQL conserva versiones para que una sesión pueda leer mientras otra modifica datos. Este mecanismo se llama **control de concurrencia multiversión** (MVCC). [Aislamiento de transacciones en PostgreSQL 16](https://www.postgresql.org/docs/16/transaction-iso.html)

### READ COMMITTED

Es el nivel por defecto de PostgreSQL. Un `SELECT` toma una instantánea al empezar y ve los cambios que otras transacciones ya confirmaron en ese momento. Si se pide `READ UNCOMMITTED` en PostgreSQL, se obtiene el mismo comportamiento.

**1. En A**, abre la transacción y lee el saldo de Ana. Deja A abierta.

```sql
BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT saldo FROM cuentas WHERE titular = 'Ana';
```

**2. En B**, realiza una transferencia de 100. Por ahora deja la transacción abierta.

```sql
BEGIN;
UPDATE cuentas SET saldo = saldo - 100 WHERE titular = 'Ana';
UPDATE cuentas SET saldo = saldo + 100 WHERE titular = 'Luis';
```

**3. En A**, vuelve a ejecutar solo el `SELECT`. Predice el resultado antes de mirar. Deberías seguir viendo **1.000,00**. Ver los **900,00** antes de la confirmación de B sería una **lectura sucia**.

**4. En B**, ejecuta `COMMIT;`. En **A**, vuelve a ejecutar el mismo `SELECT` y después cierra A con `COMMIT;` en una ejecución aparte.

A ve ahora **900,00**. Leer dos valores distintos para la misma fila dentro de A, tras el `COMMIT` de B, es una **lectura no repetible**. Los saldos confirmados son 900,00 y 600,00. La suma sigue siendo 1.500,00.

### REPEATABLE READ

Ahora A conservará la instantánea que se toma con la primera sentencia de trabajo de la transacción. En este ejemplo, esa sentencia es el primer `SELECT`.

**1. En A**, abre una nueva transacción y lee el saldo de Ana.

```sql
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT saldo FROM cuentas WHERE titular = 'Ana';
```

**2. En B**, transfiere otros 50 y confirma mientras A sigue abierta. El `SELECT` ordinario de A permite que B complete sus actualizaciones.

```sql
BEGIN;
UPDATE cuentas SET saldo = saldo - 50 WHERE titular = 'Ana';
UPDATE cuentas SET saldo = saldo + 50 WHERE titular = 'Luis';
COMMIT;
```

**3. En A**, repite el `SELECT` dentro de la transacción. Luego ejecuta `COMMIT;` y repite el `SELECT` una vez más, en una nueva ejecución.

| Momento | Saldo de Ana que lee A |
| --- | ---: |
| Primera lectura, antes del cambio de B | 900,00 |
| Segunda lectura, después del `COMMIT` de B, con A aún abierta | 900,00 |
| Nueva lectura, después del `COMMIT` de A | 850,00 |

### Una fila nueva en el resultado

Una **lectura fantasma** ocurre cuando la misma consulta devuelve un conjunto distinto de filas que cumplen el filtro tras la confirmación de otra transacción. Para observarla, cuenta los pedidos de Ana antes y después de que B añada uno.

**1. En A**, abre la transacción y cuenta los pedidos. Anota el resultado.

```sql
BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT count(*) AS pedidos_de_ana FROM pedidos WHERE cliente = 'Ana';
```

**2. En B**, inserta el pedido. Anota el `id` que devuelve `RETURNING` y después ejecuta `COMMIT;` por separado.

```sql
BEGIN;
INSERT INTO pedidos (cliente, importe)
VALUES ('Ana', 35.00)
RETURNING id;
```

**3. En A**, ejecuta solo el `SELECT` del paso 1. El recuento debe subir en uno. Después cierra A con `COMMIT;`.

**4. En B**, borra el pedido de prueba usando el identificador que devolvió el `INSERT`. Sustituye el `4` del ejemplo por ese identificador.

```sql
DELETE FROM pedidos
WHERE id = 4 AND cliente = 'Ana' AND importe = 35.00;
```

Repite los cuatro pasos cambiando el primer `BEGIN` a `BEGIN ISOLATION LEVEL REPEATABLE READ;`. En PostgreSQL, A conserva el recuento inicial hasta que cierra su transacción. En ambos niveles B puede confirmar el pedido. [Lecturas fantasma en PostgreSQL 16](https://www.postgresql.org/docs/16/transaction-iso.html)

## 4. Pasar de una espera a un interbloqueo

Un `UPDATE` bloquea la fila que modifica hasta que acaba su transacción. Otra sesión que intente modificar la misma fila puede tener que esperar. Los bloqueos pueden actuar sobre distintos objetos. PostgreSQL usa bloqueos de tabla y fila, entre otros. Aquí vas a observar dos bloqueos de fila. [Bloqueos e interbloqueos de PostgreSQL](https://www.postgresql.org/docs/16/explicit-locking.html)

Ejecuta estos pasos por turnos. Cuando una consulta se quede esperando, cambia de pestaña.

| Paso | Sesión A | Sesión B |
| --- | --- | --- |
| 1 | Abre la transacción y modifica a Ana. | |
| 2 | | Abre la transacción y modifica a Luis. |
| 3 | Intenta modificar a Luis y espera a B. | |
| 4 | | Intenta modificar a Ana y espera a A. |

**Paso 1 en A**

```sql
BEGIN;
UPDATE cuentas SET saldo = saldo + 10 WHERE titular = 'Ana';
```

**Paso 2 en B**

```sql
BEGIN;
UPDATE cuentas SET saldo = saldo + 5 WHERE titular = 'Luis';
```

**Paso 3 en A**

```sql
UPDATE cuentas SET saldo = saldo - 10 WHERE titular = 'Luis';
```

A se queda esperando y B aún puede actuar. Si B cerrara su transacción aquí, A podría continuar. En cambio, ejecuta el **paso 4 en B**.

```sql
UPDATE cuentas SET saldo = saldo - 5 WHERE titular = 'Ana';
```

Ahora A espera a B y B espera a A. Ese ciclo es un **interbloqueo** o *deadlock*. PostgreSQL lo detecta y aborta una transacción. Busca `deadlock detected` en **Messages** en una de las pestañas. El motor libera sus bloqueos y la otra actualización puede terminar.

Cuando las dos consultas hayan terminado, ejecuta **`ROLLBACK;` en ambas pestañas** para cerrar las transacciones y descartar los cambios de la prueba. Si interrumpes la demo mientras hay una consulta esperando, cancela esa consulta con **Stop** y ejecuta `ROLLBACK;` en las dos sesiones. ¿Qué pasaría si las dos transacciones pidieran primero la fila de Ana y luego la de Luis? Una podría esperar al comienzo, pero el ciclo de esta práctica desaparecería.

## 5. Razonar sobre una planificación concurrente

Una **planificación** es el orden en que se ejecutan las operaciones de varias transacciones. Si una acaba antes de que empiece la siguiente, la planificación es **en serie**. Si sus operaciones se intercalan, es **concurrente**.

Dos operaciones entran en conflicto si son de **transacciones distintas**, acceden al **mismo dato** y **al menos una escribe**. Dos lecturas de Ana se pueden intercambiar. Una lectura y una escritura de Ana, o dos escrituras de Ana, fijan un orden que hay que respetar. Una escritura de Ana y una lectura de Luis acceden a datos diferentes.

En papel, usa `R` para leer y `W` para escribir. El número identifica la transacción. Lee el orden de izquierda a derecha.

| Planificación | Pregunta |
| --- | --- |
| `R1(Ana) → R2(Luis) → W1(Ana) → R2(Ana)` | ¿Qué transacción tiene que ir primero para conservar el orden de los conflictos? |
| `R1(Ana) → R2(Ana) → W1(Ana) → W2(Ana)` | ¿Hay algún orden en serie que conserve todos los conflictos? |

<details>
<summary>Comprobar las respuestas</summary>

En la primera, `W1(Ana)` va antes de `R2(Ana)`. El único orden exigido es **T1 antes de T2**. La planificación es **serializable por conflictos** porque hay una ejecución en serie que conserva el orden de los pares en conflicto.

En la segunda, `R1(Ana)` precede a `W2(Ana)` y exige **T1 antes de T2**. A la vez, `R2(Ana)` precede a `W1(Ana)` y exige **T2 antes de T1**. El ciclo impide ordenar las dos transacciones en serie sin cambiar el orden de algún conflicto.

</details>

PostgreSQL ofrece también el nivel `SERIALIZABLE`. Si las transacciones que lo usan consiguen confirmar, el efecto debe ser compatible con algún orden en serie. Si el motor detecta una ejecución incompatible con esa garantía, puede rechazar una transacción con un error de serialización y la aplicación puede reintentar la transacción completa. [Nivel SERIALIZABLE en PostgreSQL 16](https://www.postgresql.org/docs/16/transaction-iso.html#XACT-SERIALIZABLE) · [Serializabilidad por conflictos, Database System Concepts](https://www.db-book.com/Previous-editions/db4/slide-dir/ch15-2.pdf#page=8)

## 6. Recuperabilidad y durabilidad

Imagina, en papel, que T1 escribe un nuevo saldo para Ana y T2 lee ese valor antes de que T1 confirme. Si T2 confirma primero y después T1 aborta, T2 habrá confirmado un resultado basado en un dato que se descartó. Una planificación es **recuperable** si T2 solo puede confirmar después de T1 cuando T2 ha leído un valor escrito por T1. Si T2 llega a leer el dato sin confirmar y T1 aborta, T2 también debe abortar. En las pruebas de PostgreSQL, las lecturas ordinarias ya impedían esa dependencia de un cambio sin confirmar. [Planificaciones recuperables, Database System Concepts](https://www.db-book.com/Previous-editions/db4/slide-dir/ch15-2.pdf#page=11)

¿Qué pasa si se cae el servidor justo después de confirmar? PostgreSQL usa el registro **WAL** (*Write-Ahead Log*). Registra los cambios antes de escribir en disco las páginas de datos correspondientes. Con la configuración de la práctica, la confirmación espera a que el registro necesario quede guardado. Tras un fallo, PostgreSQL puede rehacer a partir del WAL los cambios que todavía faltaban en los archivos de datos. [Registro WAL en PostgreSQL](https://www.postgresql.org/docs/16/wal-intro.html)

Las **copias en la sombra** (*shadow paging*) son otra técnica de recuperación. Imagina una tabla de punteros que indica dónde está cada página de datos. El sistema conserva la versión anterior de esa tabla de punteros y escribe las páginas modificadas en otras ubicaciones. Al confirmar, pasa a usar la nueva tabla de punteros. Si la transacción falla antes de confirmar, la anterior sigue apuntando a las páginas originales. [Copias en la sombra, Database System Concepts](https://www.db-book.com/Previous-editions/db4/slide-dir/ch17-2.pdf#page=12)

## Para cerrar la clase

- ¿Por qué Luis conserva 500,00 cuando falla el descuento de 2.000, aunque su `UPDATE` se ejecutó primero? Explica qué hicieron la restricción y el `ROLLBACK`.
- En las dos transferencias del apartado 3, ¿cuándo confirmó B y cuándo vio A el nuevo saldo? Dibuja el orden de los pasos para los dos niveles.
- ¿Qué diferencia hay entre la espera del paso 3 del interbloqueo y lo que ocurre al ejecutar el paso 4? Describe quién espera a quién.
- En la historia de T1 y T2, ¿qué orden de confirmación hace recuperable la planificación? ¿Qué ocurre si T1 aborta antes de confirmar?

## Repetir la práctica

En la base `demos` del Tema 7, cierra las transacciones que hayan quedado abiertas con `ROLLBACK;` en cada sesión. Si dejaste un pedido de prueba confirmado, bórralo con su `id` como en el apartado 3. Después ejecuta este bloque una sola vez en **A** para restablecer los saldos de la práctica.

```sql
BEGIN;
UPDATE cuentas SET saldo = 1000.00 WHERE titular = 'Ana';
UPDATE cuentas SET saldo = 500.00 WHERE titular = 'Luis';
COMMIT;
SELECT titular, saldo FROM cuentas ORDER BY id;
```

Cuando termines, ejecuta `docker compose down` desde `temas/tema-7/postgres-tema-7`. Los datos quedan guardados en el volumen de Docker para la siguiente sesión.
