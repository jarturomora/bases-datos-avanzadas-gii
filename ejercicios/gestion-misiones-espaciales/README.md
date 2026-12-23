# Ejercicio tipo examen: Sistema de Gestión de Misiones de Exploración Espacial

*Inspirado en la película Alien, el octavo pasajero (1979).*

![Ilustración estilo cómic del Sistema de Gestión de Misiones de Exploración Espacial](assets/contexto-comic.jpg)

## BLOQUE 1 – Caso práctico (6 puntos)

Una corporación dedicada a la exploración espacial envía regularmente naves a diferentes planetas y satélites con el objetivo de identificar recursos naturales, descubrir nuevas formas de vida y recoger muestras para su posterior análisis científico.

Debido al creciente número de expediciones y a los riesgos asociados a estas actividades, la corporación necesita desarrollar una base de datos que permita centralizar la información de las misiones, supervisar las actividades de sus tripulantes y garantizar la trazabilidad de las muestras biológicas recogidas.

El sistema deberá almacenar la siguiente información:

- **Naves espaciales:** nombre, modelo, capacidad de tripulación, fecha de fabricación y estado operativo.
- **Tripulantes:** nombre, apellidos, especialidad, rango y años de experiencia.
- **Planetas:** nombre, sistema estelar, temperatura media, tipo de atmósfera y nivel de peligrosidad.
- **Misiones:** nombre, nave asignada, planeta de destino, fecha de inicio, fecha de finalización y estado (planificada, en curso, completada o cancelada).
- **Participaciones:** relación entre los tripulantes y las misiones, indicando la función desempeñada por cada tripulante durante la expedición.
- **Muestras biológicas:** misión durante la cual se recogió la muestra, código de identificación, descripción, fecha de recolección, nivel de peligrosidad y estado de análisis (pendiente o analizada).

Cada misión utiliza una única nave espacial y tiene como destino un único planeta. Una nave puede utilizarse en diferentes misiones y un planeta puede ser visitado en varias ocasiones. Cada tripulante puede participar en múltiples misiones y cada misión puede contar con varios tripulantes. Durante una misión pueden recogerse ninguna, una o varias muestras biológicas.

El alumno deberá entregar:

- El **diagrama entidad–relación**, realizado mediante una herramienta de diagramación o a mano alzada, indicando las entidades, atributos, claves y cardinalidades.
- El **script SQL** necesario para crear la base de datos, incluyendo las claves primarias, claves foráneas y restricciones de integridad correspondientes.
- Las sentencias SQL necesarias para insertar **al menos 5 registros de prueba en cada tabla**.

## BLOQUE 2 – Preguntas tipo test (4 puntos)

Seleccione la consulta SQL correcta para cada una de las siguientes preguntas. Cada pregunta tiene una única respuesta correcta y un valor de 1 punto.

Los nombres de las tablas y los atributos representan una posible implementación del modelo relacional. El alumno deberá identificar la consulta correcta atendiendo a su lógica, independientemente de las convenciones de nomenclatura utilizadas en su propio diseño.

### 1. ¿Qué consulta SQL permite obtener todas las muestras biológicas pendientes de análisis recogidas durante la misión cuyo identificador es 5?

**A)**

```sql
SELECT *
FROM muestra
WHERE mision_id = 5 OR estado = 'pendiente';
```

**B)**

```sql
SELECT *
FROM muestra
WHERE id = 5 AND estado = 'pendiente';
```

**C)**

```sql
SELECT *
FROM muestra
WHERE mision_id = 5 AND estado = 'pendiente';
```

**D)**

```sql
SELECT *
FROM muestra
WHERE mision_id = 5 AND estado = 'analizada';
```

### 2. ¿Qué consulta SQL permite obtener, sin duplicados, los nombres de los planetas que han sido destino de alguna misión completada en la que ha participado el tripulante cuyo identificador es 8?

**A)**

```sql
SELECT DISTINCT p.nombre
FROM planeta p
JOIN mision m ON p.id = m.planeta_id
JOIN participacion pa ON m.id = pa.mision_id
WHERE pa.tripulante_id = 8
AND m.estado = 'completada';
```

**B)**

```sql
SELECT DISTINCT p.nombre
FROM planeta p
JOIN mision m ON p.id = m.planeta_id
JOIN participacion pa ON m.id = pa.mision_id
WHERE pa.mision_id = 8
AND m.estado = 'completada';
```

**C)**

```sql
SELECT DISTINCT p.nombre
FROM planeta p
JOIN mision m ON p.id = m.planeta_id
JOIN participacion pa ON m.id = pa.mision_id
WHERE pa.tripulante_id = 8
AND m.estado = 'cancelada';
```

**D)**

```sql
SELECT DISTINCT p.nombre
FROM planeta p
JOIN mision m ON p.id = m.planeta_id
JOIN participacion pa ON m.id = pa.mision_id
WHERE pa.tripulante_id = 8;
```

### 3. ¿Qué consulta SQL permite obtener el identificador de cada misión junto con el número total de muestras biológicas recogidas, incluyendo aquellas misiones en las que no se ha recogido ninguna muestra?

**A)**

```sql
SELECT mision_id, COUNT(*)
FROM muestra
GROUP BY mision_id;
```

**B)**

```sql
SELECT m.id, COUNT(mu.id)
FROM mision m
JOIN muestra mu ON m.id = mu.mision_id
GROUP BY m.id;
```

**C)**

```sql
SELECT m.id, COUNT(*)
FROM mision m
LEFT JOIN muestra mu ON m.id = mu.mision_id
GROUP BY m.id;
```

**D)**

```sql
SELECT m.id, COUNT(mu.id)
FROM mision m
LEFT JOIN muestra mu ON m.id = mu.mision_id
GROUP BY m.id;
```

### 4. ¿Qué consulta SQL permite obtener los identificadores de las naves espaciales que han realizado más de tres misiones completadas, junto con el número de dichas misiones?

**A)**

```sql
SELECT nave_id, COUNT(*)
FROM mision
GROUP BY nave_id
HAVING COUNT(*) > 3;
```

**B)**

```sql
SELECT nave_id, COUNT(*)
FROM mision
WHERE estado = 'completada'
GROUP BY nave_id
HAVING COUNT(*) > 3;
```

**C)**

```sql
SELECT nave_id, COUNT(*)
FROM mision
WHERE estado = 'completada'
GROUP BY nave_id
HAVING COUNT(*) >= 3;
```

**D)**

```sql
SELECT planeta_id, COUNT(*)
FROM mision
WHERE estado = 'completada'
GROUP BY planeta_id
HAVING COUNT(*) > 3;
```
