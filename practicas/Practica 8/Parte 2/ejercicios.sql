USE SonoraDB;

-- EJERCICIO 9 CTE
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

-- EJERCICIO 9 SUBCONSULTA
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

-- EJERCICIO 10 CTE
WITH limpias AS (          
    SELECT cancion_id, segundos_escuchados
    FROM dbo.reproducciones
    WHERE tipo_contenido = 'Canción'
      AND segundos_escuchados >= 30
),
enriquecidas AS (          
    SELECT l.segundos_escuchados, g.nombre AS genero
    FROM limpias AS l
    JOIN dbo.canciones AS c ON c.cancion_id = l.cancion_id
    JOIN dbo.generos   AS g ON g.genero_id  = c.genero_id
),
agregadas AS (            
    SELECT genero,
           COUNT(*) AS reproducciones,
           CAST(SUM(segundos_escuchados) / 60.0 AS decimal(6,1)) AS minutos
    FROM enriquecidas
    GROUP BY genero
)
SELECT genero, reproducciones, minutos
FROM agregadas
ORDER BY minutos DESC, genero;


-- EJERCICIO 10 SUBCONSULTA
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
            WHERE tipo_contenido = 'Canción'
              AND segundos_escuchados >= 30
        ) AS l
        JOIN dbo.canciones AS c ON c.cancion_id = l.cancion_id
        JOIN dbo.generos   AS g ON g.genero_id  = c.genero_id
    ) AS enriquecidas
    GROUP BY genero
) AS agregadas
ORDER BY minutos DESC, genero;

-- EJERCICIO 11
WITH arbol AS (
    SELECT genero_id, nombre, genero_padre_id,
           0 AS nivel,
           CAST(nombre AS nvarchar(200)) AS ruta
    FROM dbo.generos
    WHERE genero_padre_id IS NULL

    UNION ALL

    SELECT g.genero_id, g.nombre, g.genero_padre_id,
           a.nivel + 1,
           CAST(a.ruta + ' > ' + g.nombre AS nvarchar(200))
    FROM dbo.generos AS g
    JOIN arbol AS a ON g.genero_padre_id = a.genero_id
)
SELECT genero_id, nombre, nivel, ruta
FROM arbol
ORDER BY ruta;


-- EJERCICIO 12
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
      AND r.tipo_contenido = 'Canción'
      AND r.segundos_escuchados >= 30
GROUP BY gr.nombre
ORDER BY reproducciones_validas DESC;


-- EJERCICIO 7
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
      AND r.tipo_contenido = 'Canción'
GROUP BY d.dia
ORDER BY d.dia
OPTION (MAXRECURSION 400);


-- EJERCICIO 14 CTE
WITH totales AS (
    SELECT usuario_id, SUM(segundos_escuchados) AS segundos
    FROM dbo.reproducciones
    WHERE tipo_contenido = 'Canción'
    GROUP BY usuario_id
)
SELECT u.nombre_usuario,
       t.segundos,
       (SELECT AVG(segundos) FROM totales) AS media_usuarios
FROM totales AS t
JOIN dbo.usuarios AS u ON u.usuario_id = t.usuario_id
WHERE t.segundos > (SELECT AVG(segundos) FROM totales)
ORDER BY t.segundos DESC;


-- EJERCICIO 14 SUBCONSULTA
SELECT u.nombre_usuario, t.segundos
FROM (SELECT usuario_id, SUM(segundos_escuchados) AS segundos
      FROM dbo.reproducciones
      WHERE tipo_contenido = 'Canción'
      GROUP BY usuario_id) AS t
JOIN dbo.usuarios AS u ON u.usuario_id = t.usuario_id
WHERE t.segundos > (SELECT AVG(t2.segundos)
                    FROM (SELECT usuario_id, SUM(segundos_escuchados) AS segundos
                          FROM dbo.reproducciones
                          WHERE tipo_contenido = 'Canción'
                          GROUP BY usuario_id) AS t2)
ORDER BY t.segundos DESC;


-- RECURSIVA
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


-- EJERCICIO 1
SELECT titulo, duracion_seg
FROM dbo.canciones
WHERE duracion_seg > (
    SELECT MAX(c.duracion_seg)
    FROM dbo.canciones AS c
    JOIN dbo.artistas AS a ON a.artista_id = c.artista_id
    WHERE a.nombre = N'Luna Roja'
)
ORDER BY duracion_seg DESC;


-- EJERCICIO 2
SELECT titulo
FROM dbo.canciones
WHERE cancion_id IN (
    SELECT cancion_id
    FROM dbo.reproducciones
    WHERE dispositivo = 'Smart TV'
)
ORDER BY titulo;


-- EJERCICIO 3
SELECT a.nombre
FROM dbo.artistas AS a
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.canciones AS c
    WHERE c.artista_id = a.artista_id
);


-- EJERCICIO 4
SELECT u.nombre_usuario, u.plan_suscripcion
FROM dbo.usuarios AS u
WHERE EXISTS (
    SELECT 1
    FROM dbo.reproducciones AS r
    WHERE r.usuario_id = u.usuario_id
      AND r.tipo_contenido = 'Anuncio'
)
ORDER BY u.nombre_usuario;


-- EJERCICIO 5
SELECT u.nombre_usuario, t.reproducciones_validas
FROM (
    SELECT usuario_id, COUNT(*) AS reproducciones_validas
    FROM dbo.reproducciones
    WHERE tipo_contenido = 'Canción'
      AND segundos_escuchados >= 30
    GROUP BY usuario_id
) AS t
JOIN dbo.usuarios AS u ON u.usuario_id = t.usuario_id
WHERE t.reproducciones_validas >= 4
ORDER BY t.reproducciones_validas DESC, u.nombre_usuario;


-- EJERCICIO 5 CTE
WITH validas AS (
    SELECT usuario_id, COUNT(*) AS reproducciones_validas
    FROM dbo.reproducciones
    WHERE tipo_contenido = 'Canción'
      AND segundos_escuchados >= 30
    GROUP BY usuario_id
)
SELECT u.nombre_usuario, v.reproducciones_validas
FROM validas AS v
JOIN dbo.usuarios AS u ON u.usuario_id = v.usuario_id
WHERE v.reproducciones_validas >= 4
ORDER BY v.reproducciones_validas DESC, u.nombre_usuario;


-- EJERCICIO 6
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


-- EJERCICIO 7 ERROR
SELECT titulo
FROM dbo.canciones
WHERE cancion_id NOT IN (
    SELECT r.cancion_id
    FROM dbo.reproducciones AS r
    JOIN dbo.usuarios AS u ON u.usuario_id = r.usuario_id
    WHERE u.plan_suscripcion = N'Free'
);


-- EJERCICIO 7 NOT EXISTS
SELECT c.titulo
FROM dbo.canciones AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.reproducciones AS r
    JOIN dbo.usuarios AS u ON u.usuario_id = r.usuario_id
    WHERE r.cancion_id = c.cancion_id
      AND u.plan_suscripcion = 'Free'
)
ORDER BY c.titulo;


-- EJERCICIO 8 COMP
SELECT s.usuario_id, s.nombre_usuario, s.plan_suscripcion
FROM dbo.stg_usuarios AS s
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.usuarios AS u
    WHERE u.usuario_id = s.usuario_id
)
ORDER BY s.usuario_id;


-- EJERCICIO 8 CARGA 1
INSERT INTO dbo.usuarios
    (usuario_id, nombre_usuario, email, pais, plan_suscripcion, fecha_alta)
SELECT s.usuario_id, s.nombre_usuario, s.email, s.pais, s.plan_suscripcion, s.fecha_alta
FROM dbo.stg_usuarios AS s
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.usuarios AS u
    WHERE u.usuario_id = s.usuario_id
);


-- EJERCICIO 8 CARGA 2
INSERT INTO dbo.usuarios
    (usuario_id, nombre_usuario, email, pais, plan_suscripcion, fecha_alta)
SELECT s.usuario_id, s.nombre_usuario, s.email, s.pais, s.plan_suscripcion, s.fecha_alta
FROM dbo.stg_usuarios AS s
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.usuarios AS u
    WHERE u.usuario_id = s.usuario_id
);

-- EJERCICIO 8 COUNT
SELECT COUNT(*) AS filas_usuarios FROM dbo.usuarios;


-- EJERCICIO 9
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


-- EJERCICIO 10
WITH organigrama AS (
    SELECT empleado_id, nombre, puesto, 0 AS nivel,
           CAST(nombre AS nvarchar(500)) AS ruta
    FROM dbo.empleados
    WHERE jefe_id IS NULL

    UNION ALL

    SELECT e.empleado_id, e.nombre, e.puesto, o.nivel + 1,
           CAST(o.ruta + ' > ' + e.nombre AS nvarchar(500))
    FROM dbo.empleados AS e
    JOIN organigrama AS o ON e.jefe_id = o.empleado_id
)
SELECT nombre, puesto, nivel, ruta
FROM organigrama
ORDER BY ruta;


-- EJERCICIO 11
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


-- EJERCICIO 12
WITH area AS (
    SELECT empleado_id, nombre, puesto, 0 AS nivel
    FROM dbo.empleados
    WHERE nombre = 'Tomás Vidal'

    UNION ALL

    SELECT e.empleado_id, e.nombre, e.puesto, a.nivel + 1
    FROM dbo.empleados AS e
    JOIN area AS a ON e.jefe_id = a.empleado_id
)
SELECT nombre, puesto, nivel
FROM area
WHERE nivel > 0
ORDER BY nivel, nombre;

