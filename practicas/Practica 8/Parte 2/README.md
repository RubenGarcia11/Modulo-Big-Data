# Práctica 8 · Parte 2: CTE (Common Table Expressions)

Resolución de los ejemplos y ejercicios de CTE sobre **SonoraDB** (SQL Server 2025, nivel de compatibilidad 170). Se asume la carga del Ejemplo 8 de la Parte 1 (38 reproducciones). Una reproducción es **válida** si es de tipo `Canción` y tiene al menos 30 segundos escuchados.

Los scripts ejecutables, con el nombre de la captura de cada bloque, están en [ejercicios.sql](ejercicios.sql).

---

# Ejemplos resueltos

Para cada CTE se incluye también su equivalente con subconsultas cuando existe (las CTE recursivas no tienen equivalente con subconsultas).


## Ejemplo 9. CTE simple

> **Pregunta de negocio:** ¿cuáles son las 3 canciones con más reproducciones válidas?

**Con CTE:** `validas` aplica la regla de negocio y la consulta final cuenta por canción.


```sql
WITH validas AS (
    SELECT cancion_id
    FROM dbo.reproducciones
    WHERE tipo_contenido = N'Canción'
      AND segundos_escuchados >= 30
)
SELECT TOP (3) c.titulo, COUNT(*) AS reproducciones_validas
FROM validas AS v
JOIN dbo.canciones AS c ON c.cancion_id = v.cancion_id
GROUP BY c.titulo
ORDER BY reproducciones_validas DESC, c.titulo;
```

![ej9-cte](img/01-ej9-cte.png)

**Equivalente con subconsulta (tabla derivada):**


```sql
SELECT TOP (3) c.titulo, COUNT(*) AS reproducciones_validas
FROM (
    SELECT cancion_id
    FROM dbo.reproducciones
    WHERE tipo_contenido = N'Canción'
      AND segundos_escuchados >= 30
) AS v
JOIN dbo.canciones AS c ON c.cancion_id = v.cancion_id
GROUP BY c.titulo
ORDER BY reproducciones_validas DESC, c.titulo;
```

![ej9-subconsulta](img/02-ej9-subconsulta.png)

## Ejemplo 10. CTE encadenadas como pipeline

> **Pregunta de negocio:** ¿cuántos minutos válidos se han escuchado por género?

**Con CTE:** limpiar → enriquecer → agregar.


```sql
WITH limpias AS (          -- 1. Limpiar: solo reproducciones válidas
    SELECT cancion_id, segundos_escuchados
    FROM dbo.reproducciones
    WHERE tipo_contenido = N'Canción'
      AND segundos_escuchados >= 30
),
enriquecidas AS (          -- 2. Enriquecer: añadir el género
    SELECT l.segundos_escuchados, g.nombre AS genero
    FROM limpias AS l
    JOIN dbo.canciones AS c ON c.cancion_id = l.cancion_id
    JOIN dbo.generos   AS g ON g.genero_id  = c.genero_id
),
agregadas AS (             -- 3. Agregar: totales por género
    SELECT genero,
           COUNT(*) AS reproducciones,
           CAST(SUM(segundos_escuchados) / 60.0 AS decimal(6,1)) AS minutos
    FROM enriquecidas
    GROUP BY genero
)
SELECT genero, reproducciones, minutos
FROM agregadas
ORDER BY minutos DESC, genero;
```

![ej10-cte](img/03-ej10-cte.png)

**Equivalente con subconsultas anidadas** (se lee de dentro hacia fuera):


```sql
SELECT genero, reproducciones, minutos
FROM (
    SELECT genero,
           COUNT(*) AS reproducciones,
           CAST(SUM(segundos_escuchados) / 60.0 AS decimal(6,1)) AS minutos
    FROM (
        SELECT l.segundos_escuchados, g.nombre AS genero
        FROM (
            SELECT cancion_id, segundos_escuchados
            FROM dbo.reproducciones
            WHERE tipo_contenido = N'Canción'
              AND segundos_escuchados >= 30
        ) AS l
        JOIN dbo.canciones AS c ON c.cancion_id = l.cancion_id
        JOIN dbo.generos   AS g ON g.genero_id  = c.genero_id
    ) AS enriquecidas
    GROUP BY genero
) AS agregadas
ORDER BY minutos DESC, genero;
```

![ej10-subconsulta](img/04-ej10-subconsulta.png)

## Ejemplo 11. CTE recursiva: árbol de géneros

> **Pregunta de negocio:** mostrar el árbol completo de géneros con su nivel de profundidad y su ruta.

Ancla: el género raíz (`Música`, nivel 0). Miembro recursivo: los géneros cuyo padre ya está en la CTE, con nivel + 1 y la ruta ampliada. Termina cuando una vuelta no encuentra más hijos. Los dos `CAST(... AS nvarchar(200))` son obligatorios: sin ellos ancla y miembro recursivo tienen tipos distintos y aparece el error Msg 240.


```sql
WITH arbol AS (
    SELECT genero_id, nombre, genero_padre_id,
           0 AS nivel,
           CAST(nombre AS nvarchar(200)) AS ruta
    FROM dbo.generos
    WHERE genero_padre_id IS NULL

    UNION ALL

    SELECT g.genero_id, g.nombre, g.genero_padre_id,
           a.nivel + 1,
           CAST(a.ruta + N' > ' + g.nombre AS nvarchar(200))
    FROM dbo.generos AS g
    JOIN arbol AS a ON g.genero_padre_id = a.genero_id
)
SELECT genero_id, nombre, nivel, ruta
FROM arbol
ORDER BY ruta;
```

![ej11-arbol-generos](img/05-ej11-arbol-generos.png)

## Ejemplo 12. CTE recursiva combinada con agregación

> **Pregunta de negocio:** ¿cuántas reproducciones válidas tiene cada género principal, contando todos sus subgéneros?

El ancla son los hijos directos de la raíz (cada uno es su propia `raiz_id`); los descendientes heredan el `raiz_id`. Después se unen canciones y reproducciones y se agrupa por la raíz.


```sql
WITH arbol AS (
    SELECT genero_id, genero_id AS raiz_id
    FROM dbo.generos
    WHERE genero_padre_id = (SELECT genero_id FROM dbo.generos WHERE genero_padre_id IS NULL)

    UNION ALL

    SELECT g.genero_id, a.raiz_id
    FROM dbo.generos AS g
    JOIN arbol AS a ON g.genero_padre_id = a.genero_id
)
SELECT gr.nombre AS genero_principal,
       COUNT(r.reproduccion_id) AS reproducciones_validas
FROM arbol AS a
JOIN dbo.generos AS gr ON gr.genero_id = a.raiz_id
LEFT JOIN dbo.canciones AS c ON c.genero_id = a.genero_id
LEFT JOIN dbo.reproducciones AS r
       ON r.cancion_id = c.cancion_id
      AND r.tipo_contenido = N'Canción'
      AND r.segundos_escuchados >= 30
GROUP BY gr.nombre
ORDER BY reproducciones_validas DESC;
```

![ej12-recursiva-agregacion](img/06-ej12-recursiva-agregacion.png)

## Ejemplo 13. CTE recursiva para generar fechas y `MAXRECURSION`

> **Pregunta de negocio:** reproducciones de canciones por día entre el 14/09 y el 22/09, incluidos los días sin actividad.

Se genera primero la lista completa de días y después se une con `LEFT JOIN`. Sin `OPTION (MAXRECURSION ...)` una serie de más de 100 días falla con el error Msg 530.


```sql
WITH dias AS (
    SELECT CAST('2026-09-14' AS date) AS dia
    UNION ALL
    SELECT DATEADD(DAY, 1, dia)
    FROM dias
    WHERE dia < '2026-09-22'
)
SELECT d.dia, COUNT(r.reproduccion_id) AS reproducciones
FROM dias AS d
LEFT JOIN dbo.reproducciones AS r
       ON CAST(r.fecha_hora AS date) = d.dia
      AND r.tipo_contenido = N'Canción'
GROUP BY d.dia
ORDER BY d.dia
OPTION (MAXRECURSION 400);
```

![ej13-generar-fechas](img/07-ej13-generar-fechas.png)

## Ejemplo 14. CTE frente a subconsulta: reutilizar un resultado

> **Pregunta de negocio:** ¿qué usuarios han escuchado más segundos de música que la media de los usuarios?

La lógica «segundos totales por usuario» se necesita dos veces; con una CTE se escribe una sola vez.


```sql
WITH totales AS (
    SELECT usuario_id, SUM(segundos_escuchados) AS segundos
    FROM dbo.reproducciones
    WHERE tipo_contenido = N'Canción'
    GROUP BY usuario_id
)
SELECT u.nombre_usuario,
       t.segundos,
       (SELECT AVG(segundos) FROM totales) AS media_usuarios
FROM totales AS t
JOIN dbo.usuarios AS u ON u.usuario_id = t.usuario_id
WHERE t.segundos > (SELECT AVG(segundos) FROM totales)
ORDER BY t.segundos DESC;
```

![ej14-cte](img/08-ej14-cte.png)

**Equivalente con tablas derivadas:** el bloque de agregación hay que repetirlo.


```sql
SELECT u.nombre_usuario, t.segundos
FROM (SELECT usuario_id, SUM(segundos_escuchados) AS segundos
      FROM dbo.reproducciones
      WHERE tipo_contenido = N'Canción'
      GROUP BY usuario_id) AS t
JOIN dbo.usuarios AS u ON u.usuario_id = t.usuario_id
WHERE t.segundos > (SELECT AVG(t2.segundos)
                    FROM (SELECT usuario_id, SUM(segundos_escuchados) AS segundos
                          FROM dbo.reproducciones
                          WHERE tipo_contenido = N'Canción'
                          GROUP BY usuario_id) AS t2)
ORDER BY t.segundos DESC;
```

![ej14-subconsulta](img/09-ej14-subconsulta.png)

| Criterio | Subconsulta / tabla derivada | CTE |
| --- | --- | --- |
| Legibilidad | Se lee de dentro hacia fuera | Se lee de arriba abajo, como una secuencia de pasos |
| Reutilización en la misma consulta | Hay que repetir el código | Se define una vez y se referencia varias veces |
| Recursividad | No | Sí |
| Rendimiento | Equivalente en la mayoría de casos | SQL Server **no materializa** la CTE: si se referencia dos veces, se calcula dos veces |
| Alcance | La instrucción donde se escribe | La instrucción que sigue al `WITH` |

Si un resultado intermedio se usa en varias instrucciones o es costoso de calcular, lo correcto es materializarlo en una tabla temporal.

---

## Ejercicio de clase: CTE recursiva propia

El enunciado pide ejecutar el script `01_CTE.sql` de clase y su último ejercicio (CTE recursiva paso a paso). Ese script no se ha facilitado, así que aquí se incluye un ejemplo recursivo propio sobre `empleados`: la **cadena de mando ascendente** de un empleado (de Pablo Ortega hasta el CEO), que recorre la jerarquía en sentido contrario al organigrama.

- **Ancla:** Pablo Ortega, nivel 0.
- **Miembro recursivo:** el jefe del empleado de la vuelta anterior, nivel + 1.
- **Fin:** cuando se llega al CEO, que no tiene jefe, la recursión no produce más filas.


```sql
WITH cadena AS (
    SELECT empleado_id, nombre, puesto, jefe_id, 0 AS nivel
    FROM dbo.empleados
    WHERE nombre = N'Pablo Ortega'

    UNION ALL

    SELECT e.empleado_id, e.nombre, e.puesto, e.jefe_id, c.nivel + 1
    FROM dbo.empleados AS e
    JOIN cadena AS c ON e.empleado_id = c.jefe_id
)
SELECT nivel, nombre, puesto
FROM cadena
ORDER BY nivel;
```

![recursiva-propia-cadena-mando](img/10-recursiva-propia-cadena-mando.png)

---

# Ejercicios de refuerzo


## Ejercicio 1

Canciones que duran más que la canción más larga de Luna Roja, con una subconsulta escalar a partir del **nombre** del artista.


```sql
SELECT titulo, duracion_seg
FROM dbo.canciones
WHERE duracion_seg > (
    SELECT MAX(c.duracion_seg)
    FROM dbo.canciones AS c
    JOIN dbo.artistas AS a ON a.artista_id = c.artista_id
    WHERE a.nombre = N'Luna Roja'
)
ORDER BY duracion_seg DESC;
```

![ej1](img/11-ej1.png)

## Ejercicio 2

Títulos de canciones reproducidas alguna vez desde un `Smart TV`, con subconsulta de lista (`IN`).


```sql
SELECT titulo
FROM dbo.canciones
WHERE cancion_id IN (
    SELECT cancion_id
    FROM dbo.reproducciones
    WHERE dispositivo = N'Smart TV'
)
ORDER BY titulo;
```

![ej2](img/12-ej2.png)

## Ejercicio 3

Artistas sin ninguna canción publicada, con `NOT EXISTS`.


```sql
SELECT a.nombre
FROM dbo.artistas AS a
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.canciones AS c
    WHERE c.artista_id = a.artista_id
);
```

![ej3](img/13-ej3.png)

## Ejercicio 4

Usuarios que han escuchado al menos un anuncio, con `EXISTS`.


```sql
SELECT u.nombre_usuario, u.plan_suscripcion
FROM dbo.usuarios AS u
WHERE EXISTS (
    SELECT 1
    FROM dbo.reproducciones AS r
    WHERE r.usuario_id = u.usuario_id
      AND r.tipo_contenido = N'Anuncio'
)
ORDER BY u.nombre_usuario;
```

![ej4](img/14-ej4.png)

## Ejercicio 5

Usuarios con 4 o más reproducciones válidas. Primero con tabla derivada:


```sql
SELECT u.nombre_usuario, t.reproducciones_validas
FROM (
    SELECT usuario_id, COUNT(*) AS reproducciones_validas
    FROM dbo.reproducciones
    WHERE tipo_contenido = N'Canción'
      AND segundos_escuchados >= 30
    GROUP BY usuario_id
) AS t
JOIN dbo.usuarios AS u ON u.usuario_id = t.usuario_id
WHERE t.reproducciones_validas >= 4
ORDER BY t.reproducciones_validas DESC, u.nombre_usuario;
```

![ej5-derivada](img/15-ej5-derivada.png)

Y reescrito con CTE:


```sql
WITH validas AS (
    SELECT usuario_id, COUNT(*) AS reproducciones_validas
    FROM dbo.reproducciones
    WHERE tipo_contenido = N'Canción'
      AND segundos_escuchados >= 30
    GROUP BY usuario_id
)
SELECT u.nombre_usuario, v.reproducciones_validas
FROM validas AS v
JOIN dbo.usuarios AS u ON u.usuario_id = v.usuario_id
WHERE v.reproducciones_validas >= 4
ORDER BY v.reproducciones_validas DESC, u.nombre_usuario;
```

![ej5-cte](img/16-ej5-cte.png)

## Ejercicio 6

Total de reproducciones de las canciones de Nébula y DJ Coral, incluidas las que no tienen ninguna: subconsulta correlacionada en el `SELECT` y subconsulta de lista para filtrar los artistas.


```sql
SELECT c.titulo,
       (SELECT COUNT(*)
        FROM dbo.reproducciones AS r
        WHERE r.cancion_id = c.cancion_id) AS total_reproducciones
FROM dbo.canciones AS c
WHERE c.artista_id IN (
    SELECT artista_id
    FROM dbo.artistas
    WHERE nombre IN (N'Nébula', N'DJ Coral')
)
ORDER BY total_reproducciones DESC, c.titulo;
```

![ej6](img/17-ej6.png)

## Ejercicio 7

La consulta del compañero:


```sql
SELECT titulo
FROM dbo.canciones
WHERE cancion_id NOT IN (
    SELECT r.cancion_id
    FROM dbo.reproducciones AS r
    JOIN dbo.usuarios AS u ON u.usuario_id = r.usuario_id
    WHERE u.plan_suscripcion = N'Free'
);
```

![ej7-mala](img/18-ej7-mala.png)

**Por qué falla:** los usuarios Free han escuchado anuncios, y en esas filas `cancion_id` es `NULL`. La subconsulta devuelve por tanto una lista con un `NULL`, y `cancion_id NOT IN (..., NULL)` equivale a `cancion_id <> x AND ... AND cancion_id <> NULL`. Comparar con `NULL` da `UNKNOWN`, la condición nunca llega a ser `TRUE` y no se devuelve ninguna fila, sin error ni aviso.

**Versión correcta con `NOT EXISTS`**, que no se ve afectada por los `NULL`:


```sql
SELECT c.titulo
FROM dbo.canciones AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.reproducciones AS r
    JOIN dbo.usuarios AS u ON u.usuario_id = r.usuario_id
    WHERE r.cancion_id = c.cancion_id
      AND u.plan_suscripcion = N'Free'
)
ORDER BY c.titulo;
```

![ej7-notexists](img/19-ej7-notexists.png)

## Ejercicio 8

Carga incremental de `stg_usuarios`. Primero, los usuarios del staging que aún no están cargados:


```sql
SELECT s.usuario_id, s.nombre_usuario, s.plan_suscripcion
FROM dbo.stg_usuarios AS s
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.usuarios AS u
    WHERE u.usuario_id = s.usuario_id
)
ORDER BY s.usuario_id;
```

![ej8-paso1](img/20-ej8-paso1.png)

`INSERT ... SELECT` idempotente (primera ejecución):


```sql
INSERT INTO dbo.usuarios
    (usuario_id, nombre_usuario, email, pais, plan_suscripcion, fecha_alta)
SELECT s.usuario_id, s.nombre_usuario, s.email, s.pais, s.plan_suscripcion, s.fecha_alta
FROM dbo.stg_usuarios AS s
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.usuarios AS u
    WHERE u.usuario_id = s.usuario_id
);
```

![ej8-carga-1](img/21-ej8-carga-1.png)

Segunda ejecución de la misma carga:


```sql
INSERT INTO dbo.usuarios
    (usuario_id, nombre_usuario, email, pais, plan_suscripcion, fecha_alta)
SELECT s.usuario_id, s.nombre_usuario, s.email, s.pais, s.plan_suscripcion, s.fecha_alta
FROM dbo.stg_usuarios AS s
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.usuarios AS u
    WHERE u.usuario_id = s.usuario_id
);
```

![ej8-carga-2](img/22-ej8-carga-2.png)

Comprobación del número de filas de `usuarios`:


```sql
SELECT COUNT(*) AS filas_usuarios FROM dbo.usuarios;
```

![ej8-count](img/23-ej8-count.png)

## Ejercicio 9

Pipeline de tres CTE (limpiar → enriquecer → agregar) por país y plan.


```sql
WITH limpias AS (
    SELECT usuario_id, segundos_escuchados
    FROM dbo.reproducciones
    WHERE tipo_contenido = N'Canción'
      AND segundos_escuchados >= 30
),
enriquecidas AS (
    SELECT u.pais, u.plan_suscripcion, l.segundos_escuchados
    FROM limpias AS l
    JOIN dbo.usuarios AS u ON u.usuario_id = l.usuario_id
),
agregadas AS (
    SELECT pais, plan_suscripcion,
           COUNT(*) AS reproducciones,
           CAST(SUM(segundos_escuchados) / 60.0 AS decimal(6,1)) AS minutos
    FROM enriquecidas
    GROUP BY pais, plan_suscripcion
)
SELECT pais, plan_suscripcion, reproducciones, minutos
FROM agregadas
ORDER BY minutos DESC;
```

![ej9](img/24-ej9.png)

## Ejercicio 10

Organigrama completo con CTE recursiva.


```sql
WITH organigrama AS (
    SELECT empleado_id, nombre, puesto, 0 AS nivel,
           CAST(nombre AS nvarchar(500)) AS ruta
    FROM dbo.empleados
    WHERE jefe_id IS NULL

    UNION ALL

    SELECT e.empleado_id, e.nombre, e.puesto, o.nivel + 1,
           CAST(o.ruta + N' > ' + e.nombre AS nvarchar(500))
    FROM dbo.empleados AS e
    JOIN organigrama AS o ON e.jefe_id = o.empleado_id
)
SELECT nombre, puesto, nivel, ruta
FROM organigrama
ORDER BY ruta;
```

![ej10](img/25-ej10.png)

## Ejercicio 11

Playlist «Todo Urbano»: canciones de `Urbano` y de cualquier subgénero, partiendo del nombre del género.


```sql
WITH subgeneros AS (
    SELECT genero_id, nombre
    FROM dbo.generos
    WHERE nombre = N'Urbano'

    UNION ALL

    SELECT g.genero_id, g.nombre
    FROM dbo.generos AS g
    JOIN subgeneros AS s ON g.genero_padre_id = s.genero_id
)
SELECT c.titulo, s.nombre AS genero, a.nombre AS artista
FROM subgeneros AS s
JOIN dbo.canciones AS c ON c.genero_id = s.genero_id
JOIN dbo.artistas  AS a ON a.artista_id = c.artista_id
ORDER BY s.nombre, c.titulo;
```

![ej11](img/26-ej11.png)

## Ejercicio 12

Área del CTO (Tomás Vidal) sin incluirle a él.


```sql
WITH area AS (
    SELECT empleado_id, nombre, puesto, 0 AS nivel
    FROM dbo.empleados
    WHERE nombre = N'Tomás Vidal'

    UNION ALL

    SELECT e.empleado_id, e.nombre, e.puesto, a.nivel + 1
    FROM dbo.empleados AS e
    JOIN area AS a ON e.jefe_id = a.empleado_id
)
SELECT nombre, puesto, nivel
FROM area
WHERE nivel > 0
ORDER BY nivel, nombre;
```

![ej12](img/27-ej12.png)
