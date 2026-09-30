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

/*Ejercicio 28*/

SELECT pais FROM SonoraDB.dbo.artistas
UNION
SELECT pais FROM SonoraDB.dbo.usuarios
ORDER BY pais ASC;

/*Ejercicio 29*/

CREATE TABLE SonoraDB.dbo.playlists (
    playlist_id     int            IDENTITY(1,1) NOT NULL,
    usuario_id      int            NOT NULL,
    nombre          nvarchar(100)  NOT NULL,
    es_publica      bit            NOT NULL CONSTRAINT DF_playlists_es_publica DEFAULT 0,
    fecha_creacion  datetime2(0)   NOT NULL CONSTRAINT DF_playlists_fecha_creacion DEFAULT SYSDATETIME(),
    CONSTRAINT PK_playlists PRIMARY KEY (playlist_id),
    CONSTRAINT FK_playlists_usuarios FOREIGN KEY (usuario_id)
        REFERENCES SonoraDB.dbo.usuarios (usuario_id),
    CONSTRAINT UQ_playlists_usuario_nombre UNIQUE (usuario_id, nombre)
);

/*Ejercicio 30*/

CREATE TABLE SonoraDB.dbo.playlist_canciones (
    playlist_id     int           NOT NULL,
    cancion_id      int           NOT NULL,
    fecha_agregada  datetime2(0)  NOT NULL CONSTRAINT DF_playlist_canciones_fecha_agregada DEFAULT SYSDATETIME(),
    CONSTRAINT PK_playlist_canciones PRIMARY KEY (playlist_id, cancion_id),
    CONSTRAINT FK_playlist_canciones_playlists FOREIGN KEY (playlist_id)
        REFERENCES SonoraDB.dbo.playlists (playlist_id),
    CONSTRAINT FK_playlist_canciones_canciones FOREIGN KEY (cancion_id)
        REFERENCES SonoraDB.dbo.canciones (cancion_id)
);

/*Ejercicio 31*/

ALTER TABLE SonoraDB.dbo.playlists
ADD descripcion nvarchar(200) NULL;

ALTER TABLE SonoraDB.dbo.playlists
ADD CONSTRAINT CK_playlists_nombre CHECK (LEN(nombre) >= 3);

SELECT 
    COLUMN_NAME,
    DATA_TYPE,
    IS_NULLABLE
FROM SonoraDB.INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'playlists'
ORDER BY ORDINAL_POSITION;

/*Ejercicio 32*/

INSERT INTO SonoraDB.dbo.playlists (usuario_id, nombre) VALUES
(1, 'Perreo Mañanero'),
(2, 'Rock para currar'),
(3, 'Code & Techno');

SELECT 
    playlist_id,
    usuario_id,
    nombre,
    es_publica,
    descripcion
FROM SonoraDB.dbo.playlists;

/*Ejercicio 33*/

/*Playlist 1*/
INSERT INTO SonoraDB.dbo.playlist_canciones (playlist_id, cancion_id) VALUES
(1, 103),
(1, 104),
(1, 113);

SELECT * FROM SonoraDB.dbo.playlist_canciones WHERE playlist_id = 1 ORDER BY cancion_id ASC;

/*Playlist 2*/
INSERT INTO SonoraDB.dbo.playlist_canciones (playlist_id, cancion_id) VALUES
(2, 106),
(2, 107),
(2, 110);

SELECT * FROM SonoraDB.dbo.playlist_canciones WHERE playlist_id = 2 ORDER BY cancion_id ASC;

/*Playlist 3 JOIN*/
INSERT INTO SonoraDB.dbo.playlist_canciones (playlist_id, cancion_id)
SELECT 3, c.cancion_id
FROM SonoraDB.dbo.canciones c
INNER JOIN SonoraDB.dbo.generos g ON c.genero_id = g.genero_id
WHERE g.nombre IN (N'House', N'Techno');

SELECT * FROM SonoraDB.dbo.playlist_canciones WHERE playlist_id = 3 ORDER BY cancion_id ASC;

/*Ejercicio 34*/

-- Error 1
INSERT INTO SonoraDB.dbo.playlist_canciones (playlist_id, cancion_id) VALUES (1, 103);

-- Error 2
INSERT INTO SonoraDB.dbo.playlist_canciones (playlist_id, cancion_id) VALUES (1, 999);

-- Error 3

INSERT INTO SonoraDB.dbo.playlists (usuario_id, nombre) VALUES (1, 'AB');

-- Error 4

INSERT INTO SonoraDB.dbo.playlists (usuario_id, nombre) VALUES (1, 'Perreo Mañanero');

/*Ejercicio 35*/

UPDATE SonoraDB.dbo.playlists
SET descripcion = 'Guitarras para la oficina'
WHERE playlist_id = 2;

UPDATE p
SET p.es_publica = 1
FROM SonoraDB.dbo.playlists p
INNER JOIN SonoraDB.dbo.usuarios u ON p.usuario_id = u.usuario_id
WHERE u.plan_suscripcion = 'Premium';

/*Ejercicio 36*/

SELECT p.playlist_id, u.nombre_usuario, p.nombre, p.es_publica, COUNT(pc.cancion_id) AS num_canciones
FROM SonoraDB.dbo.playlists p
INNER JOIN SonoraDB.dbo.usuarios u ON p.usuario_id = u.usuario_id
LEFT JOIN SonoraDB.dbo.playlist_canciones pc ON p.playlist_id = pc.playlist_id
GROUP BY 
    p.playlist_id,
    u.nombre_usuario,
    p.nombre,
    p.es_publica
ORDER BY p.playlist_id ASC;

/*Ejercicio 37*/

DELETE FROM SonoraDB.dbo.playlist_canciones
WHERE playlist_id = 2 AND cancion_id = 110;

DELETE FROM SonoraDB.dbo.playlists WHERE playlist_id = 3;

DELETE FROM SonoraDB.dbo.playlist_canciones
WHERE playlist_id = 3;

DELETE FROM SonoraDB.dbo.playlists
WHERE playlist_id = 3;

/*Ejercicio 38*/

BEGIN TRANSACTION;

UPDATE SonoraDB.dbo.usuarios
SET plan_suscripcion = 'Premium'
WHERE usuario_id = 2;

SELECT 
    plan_suscripcion
FROM SonoraDB.dbo.usuarios
WHERE usuario_id = 2;

ROLLBACK TRANSACTION;

SELECT 
    plan_suscripcion
FROM SonoraDB.dbo.usuarios
WHERE usuario_id = 2;

/*Ejercicio 39*/

DROP TABLE IF EXISTS SonoraDB.dbo.playlist_canciones;
DROP TABLE IF EXISTS SonoraDB.dbo.playlists;

SELECT name FROM SonoraDB.sys.tables ORDER BY name ASC;