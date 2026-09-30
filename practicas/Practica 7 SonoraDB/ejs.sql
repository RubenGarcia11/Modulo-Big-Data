/*Ejercicio 1*/
SELECT 
    SERVERPROPERTY('ProductMajorVersion') AS version_principal,
    compatibility_level
FROM sys.databases
WHERE name = N'SonoraDB';

/*Ejercicio 2*/
SELECT * 
FROM SonoraDB.sys.tables 
ORDER BY name;

/*Ejercicio 3*/

SELECT 
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    IS_NULLABLE
FROM SonoraDB.INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'reproducciones'

/*Ejercicio 4*/

SELECT 
    nombre_usuario, 
    plan_suscripcion, 
    fecha_alta
FROM SonoraDB.dbo.usuarios
WHERE pais = 'ES'
ORDER BY fecha_alta DESC;

/*Ejercicio 5*/

SELECT
    titulo, 
    duracion_seg,
    fecha_lanzamiento
FROM SonoraDB.dbo.canciones
WHERE fecha_lanzamiento BETWEEN '2026-01-01' AND '2026-12-31' AND duracion_seg BETWEEN 170 AND 200
ORDER BY fecha_lanzamiento ASC;

/*Ejercicio 6*/

SELECT nombre_usuario
FROM SonoraDB.dbo.usuarios
WHERE nombre_usuario LIKE '%[_]%';

/*Ejercicio 7*/

SELECT DISTINCT dispositivo
FROM SonoraDB.dbo.reproducciones
ORDER BY dispositivo ASC;

/*Ejercicio 8*/

SELECT 
    reproduccion_id,
    usuario_id,
    fecha_hora
FROM SonoraDB.dbo.reproducciones
WHERE cancion_id IS NULL;

/*Ejercicio 9*/

SELECT TOP 3
    reproduccion_id,
    usuario_id,
    cancion_id,
    segundos_escuchados
FROM SonoraDB.dbo.reproducciones
ORDER BY segundos_escuchados DESC;

/*Ejercicio 10*/

SELECT titulo
FROM SonoraDB.dbo.canciones
ORDER BY titulo ASC
OFFSET 5 ROWS FETCH NEXT 5 ROWS ONLY;
GO

/*Ejercicio 11*/

SELECT 
    titulo,
    duracion_seg,
    CASE 
        WHEN duracion_seg < 180 THEN 'Corta'
        WHEN duracion_seg <= 240 THEN 'Media'
        ELSE 'Larga'
    END AS categoria
FROM SonoraDB.dbo.canciones
WHERE artista_id = 5
ORDER BY titulo ASC;

/*Ejercicio 12*/

SELECT 
    nombre,
    CONCAT(nombre, ' (', pais, ')') AS etiqueta,
    LEN(nombre) AS longitud
FROM SonoraDB.dbo.artistas
ORDER BY nombre ASC;

/*Ejercicio 13*/

SELECT 
    nombre_usuario,
    fecha_alta,
    DATEDIFF(day, fecha_alta, '2026-09-24') AS dias_antiguedad
FROM SonoraDB.dbo.usuarios
ORDER BY dias_antiguedad DESC;

/*Ejercicio 14*/

SELECT 
    reproduccion_id,
    CAST(fecha_hora AS date) AS fecha,
    CAST(fecha_hora AS time(0)) AS hora,
    segundos_escuchados
FROM SonoraDB.dbo.reproducciones
WHERE usuario_id = 3
ORDER BY fecha_hora ASC;

/*Ejercicio 15*/

SELECT 
    COUNT(*) AS num_canciones,
    MIN(duracion_seg) AS duracion_min,
    MAX(duracion_seg) AS duracion_max,
    AVG(duracion_seg) AS media_entera,
    AVG(CAST(duracion_seg AS decimal(10, 6))) AS media_decimal
FROM SonoraDB.dbo.canciones;

/*Ejercicio 16*/

SELECT 
    COUNT(*) AS total_filas,
    COUNT(cancion_id) AS con_cancion,
    COUNT(DISTINCT cancion_id) AS canciones_distintas,
    COUNT(DISTINCT usuario_id) AS usuarios_distintos
FROM SonoraDB.dbo.reproducciones;

/*Ejercicio 17*/

SELECT 
    dispositivo,
    COUNT(*) AS reproducciones,
    SUM(segundos_escuchados) AS segundos,
    ROUND(SUM(segundos_escuchados) / 60.0, 1) AS minutos
FROM SonoraDB.dbo.reproducciones
GROUP BY dispositivo
ORDER BY reproducciones DESC;

/*Ejercicio 18*/

SELECT 
    CASE 
        WHEN duracion_seg < 180 THEN 'Corta'
        WHEN duracion_seg <= 240 THEN 'Media'
        ELSE 'Larga'
    END AS categoria,
    COUNT(*) AS num_canciones,
    AVG(duracion_seg) AS duracion_media
FROM SonoraDB.dbo.canciones
GROUP BY 
    CASE 
        WHEN duracion_seg < 180 THEN 'Corta'
        WHEN duracion_seg <= 240 THEN 'Media'
        ELSE 'Larga'
    END
ORDER BY num_canciones DESC, categoria ASC;

/*Ejercicio 19*/

SELECT 
    u.nombre_usuario,
    COUNT(*) AS reproducciones,
    SUM(r.segundos_escuchados) AS segundos
FROM SonoraDB.dbo.reproducciones r
INNER JOIN SonoraDB.dbo.usuarios u ON r.usuario_id = u.usuario_id
WHERE r.tipo_contenido = 'Canción'
GROUP BY u.nombre_usuario
HAVING COUNT(*) > 3 AND SUM(r.segundos_escuchados) > 800
ORDER BY segundos DESC;

/*Ejercicio 20*/

SELECT 
    u.plan_suscripcion,
    r.tipo_contenido,
    COUNT(*) AS reproducciones
FROM SonoraDB.dbo.reproducciones r
INNER JOIN SonoraDB.dbo.usuarios u ON r.usuario_id = u.usuario_id
GROUP BY u.plan_suscripcion, r.tipo_contenido
ORDER BY u.plan_suscripcion ASC, r.tipo_contenido ASC;

/*Ejercicio 21*/

SELECT 
    a.nombre AS artista,
    c.titulo,
    g.nombre AS genero
FROM SonoraDB.dbo.canciones c
INNER JOIN SonoraDB.dbo.artistas a ON c.artista_id = a.artista_id
INNER JOIN SonoraDB.dbo.generos g ON c.genero_id = g.genero_id
WHERE a.pais = 'ES'
ORDER BY a.nombre ASC, c.titulo ASC;

/*Ejercicio 22*/

SELECT 
    r.fecha_hora,
    u.nombre_usuario,
    c.titulo,
    a.nombre AS artista
FROM SonoraDB.dbo.reproducciones r
INNER JOIN SonoraDB.dbo.usuarios u ON r.usuario_id = u.usuario_id
INNER JOIN SonoraDB.dbo.canciones c ON r.cancion_id = c.cancion_id
INNER JOIN SonoraDB.dbo.artistas a ON c.artista_id = a.artista_id
WHERE r.fecha_hora >= '2026-09-16 00:00:00' 
  AND r.fecha_hora < '2026-09-17 00:00:00'
ORDER BY r.fecha_hora ASC;

/*Ejercicio 23*/

SELECT 
    r.fecha_hora,
    u.nombre_usuario,
    COALESCE(c.titulo, '(Anuncio)') AS titulo,
    COALESCE(a.nombre, '-') AS artista
FROM SonoraDB.dbo.reproducciones r
INNER JOIN SonoraDB.dbo.usuarios u ON r.usuario_id = u.usuario_id
LEFT JOIN SonoraDB.dbo.canciones c ON r.cancion_id = c.cancion_id
LEFT JOIN SonoraDB.dbo.artistas a ON c.artista_id = a.artista_id
WHERE r.fecha_hora >= '2026-09-16 00:00:00' 
  AND r.fecha_hora < '2026-09-17 00:00:00'
ORDER BY r.fecha_hora ASC;

/*Ejercicio 24*/

SELECT 
    u.nombre_usuario,
    u.plan_suscripcion,
    u.fecha_alta
FROM SonoraDB.dbo.usuarios u
LEFT JOIN SonoraDB.dbo.reproducciones r ON u.usuario_id = r.usuario_id
WHERE r.reproduccion_id IS NULL;

/*Ejercicio 25*/

SELECT 
    a.nombre AS artista,
    COUNT(r.reproduccion_id) AS reproducciones
FROM SonoraDB.dbo.artistas a
LEFT JOIN SonoraDB.dbo.canciones c ON a.artista_id = c.artista_id
LEFT JOIN SonoraDB.dbo.reproducciones r ON c.cancion_id = r.cancion_id
GROUP BY a.nombre
ORDER BY reproducciones DESC, a.nombre ASC;

/*Ejercicio 26*/

SELECT 
    e.nombre AS empleado,
    e.puesto,
    COALESCE(j.nombre, N'(sin jefe)') AS jefe
FROM SonoraDB.dbo.empleados e
LEFT JOIN SonoraDB.dbo.empleados j ON e.jefe_id = j.empleado_id
ORDER BY e.empleado_id ASC;

/*Ejercicio 27*/

SELECT 
    g.nombre AS genero,
    COUNT(*) AS reproducciones_validas,
    ROUND(SUM(r.segundos_escuchados) / 60.0, 1) AS minutos
FROM SonoraDB.dbo.reproducciones r
INNER JOIN SonoraDB.dbo.canciones c ON r.cancion_id = c.cancion_id
INNER JOIN SonoraDB.dbo.generos g ON c.genero_id = g.genero_id
GROUP BY g.nombre
HAVING COUNT(*) > 3
ORDER BY reproducciones_validas DESC;   