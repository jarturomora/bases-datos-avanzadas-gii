# Ejercicio tipo examen: Sistema de Gestión de Viajes en el Tiempo

*Inspirado en la película Regreso al futuro (Back to the Future, 1985).*

![Ilustración pop-art del sistema de gestión de viajes en el tiempo](assets/contexto-pop-art.jpg)

## BLOQUE 1 – Caso práctico (6 puntos)

Un grupo de científicos ha desarrollado una tecnología que permite viajar en el tiempo. Con el objetivo de estudiar acontecimientos históricos y comprender las consecuencias de las alteraciones temporales, se ha creado una organización encargada de supervisar y registrar todos los viajes realizados.

La organización necesita una base de datos que permita gestionar la siguiente información:

- **Viajeros:** nombre, apellidos, especialidad, fecha de incorporación a la organización y nivel de experiencia.
- **Máquinas del tiempo:** nombre, modelo, fecha de fabricación, capacidad máxima de pasajeros y estado operativo.
- **Destinos temporales:** ubicación geográfica, fecha histórica, descripción del contexto histórico y nivel de riesgo.
- **Viajes temporales:** máquina del tiempo utilizada, destino temporal, fecha de salida, fecha de regreso, consumo energético en gigavatios-hora y estado del viaje (planificado, completado o cancelado).
- **Participaciones:** relación entre los viajeros y los viajes temporales, indicando la función desempeñada por cada viajero durante la expedición.
- **Alteraciones temporales:** viaje durante el cual se produjo la alteración, descripción del acontecimiento modificado, nivel de gravedad y estado de resolución (pendiente o resuelta).

Cada viaje temporal utiliza una única máquina del tiempo y tiene un único destino temporal. Una máquina puede utilizarse en diferentes viajes. Asimismo, un viajero puede participar en múltiples viajes y cada viaje puede contar con varios viajeros. Durante un viaje pueden producirse ninguna, una o varias alteraciones temporales.

El alumno deberá entregar:

- El **diagrama entidad–relación**, realizado mediante una herramienta de diagramación o a mano alzada, indicando las entidades, atributos, claves y cardinalidades.
- El **script SQL** necesario para crear la base de datos, incluyendo las claves primarias, claves foráneas y restricciones de integridad correspondientes.
- Las sentencias SQL necesarias para insertar **al menos 5 registros de prueba en cada tabla**.

## BLOQUE 2 – Preguntas tipo test (4 puntos)

Seleccione la consulta SQL correcta para cada una de las siguientes preguntas. Cada pregunta tiene una única respuesta correcta y un valor de 1 punto.

Los nombres de las tablas y los atributos representan una posible implementación del modelo relacional. El alumno deberá identificar la consulta correcta atendiendo a su lógica, independientemente de las convenciones de nomenclatura utilizadas en su propio diseño.

### 1. ¿Qué consulta SQL permite obtener todos los viajes temporales completados que se han realizado utilizando la máquina del tiempo cuyo identificador es 4?

**A)**

```sql
SELECT *
FROM viaje
WHERE maquina_id = 4 OR estado = 'completado';
```

**B)**

```sql
SELECT *
FROM viaje
WHERE maquina_id = 4 AND estado = 'completado';
```

**C)**

```sql
SELECT *
FROM viaje
WHERE id = 4 AND estado = 'completado';
```

**D)**

```sql
SELECT *
FROM viaje
WHERE maquina_id = 4 AND estado = 'planificado';
```

### 2. ¿Qué consulta SQL permite obtener, sin duplicados, los nombres y apellidos de los viajeros que han participado en algún viaje temporal cuyo destino tiene el identificador 7?

**A)**

```sql
SELECT DISTINCT v.nombre, v.apellidos
FROM viajero v
JOIN participacion p ON v.id = p.viajero_id
JOIN viaje j ON p.viaje_id = j.id
WHERE j.id = 7;
```

**B)**

```sql
SELECT v.nombre, v.apellidos
FROM viajero v
JOIN participacion p ON v.id = p.viajero_id
JOIN viaje j ON p.viaje_id = j.id
WHERE j.destino_id = 7;
```

**C)**

```sql
SELECT DISTINCT v.nombre, v.apellidos
FROM viajero v
JOIN participacion p ON v.id = p.viaje_id
JOIN viaje j ON p.viaje_id = j.id
WHERE j.destino_id = 7;
```

**D)**

```sql
SELECT DISTINCT v.nombre, v.apellidos
FROM viajero v
JOIN participacion p ON v.id = p.viajero_id
JOIN viaje j ON p.viaje_id = j.id
WHERE j.destino_id = 7;
```

### 3. ¿Qué consulta SQL permite calcular el consumo energético medio de los viajes completados por cada máquina del tiempo que haya realizado al menos un viaje completado?

**A)**

```sql
SELECT maquina_id, AVG(consumo_energetico)
FROM viaje
WHERE estado = 'completado'
GROUP BY maquina_id;
```

**B)**

```sql
SELECT maquina_id, SUM(consumo_energetico)
FROM viaje
WHERE estado = 'completado'
GROUP BY maquina_id;
```

**C)**

```sql
SELECT maquina_id, AVG(consumo_energetico)
FROM viaje
GROUP BY maquina_id;
```

**D)**

```sql
SELECT destino_id, AVG(consumo_energetico)
FROM viaje
WHERE estado = 'completado'
GROUP BY destino_id;
```

### 4. ¿Qué consulta SQL permite obtener los identificadores de los viajes temporales en los que se han registrado más de tres alteraciones temporales pendientes de resolución, junto con el número de dichas alteraciones?

**A)**

```sql
SELECT viaje_id, COUNT(*)
FROM alteracion
GROUP BY viaje_id
HAVING COUNT(*) > 3;
```

**B)**

```sql
SELECT viaje_id, COUNT(*)
FROM alteracion
WHERE estado = 'pendiente'
GROUP BY viaje_id
HAVING COUNT(*) >= 3;
```

**C)**

```sql
SELECT viaje_id, COUNT(*)
FROM alteracion
WHERE estado = 'pendiente'
GROUP BY viaje_id
HAVING COUNT(*) > 3;
```

**D)**

```sql
SELECT viaje_id, COUNT(*)
FROM alteracion
WHERE estado = 'resuelta'
GROUP BY viaje_id
HAVING COUNT(*) > 3;
```
