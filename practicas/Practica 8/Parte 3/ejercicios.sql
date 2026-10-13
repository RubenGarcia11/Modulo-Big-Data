USE SonoraDB;


-- EJERCICIO 1 VISTA
CREATE OR ALTER VIEW dbo.vw_anuncios
AS
SELECT reproduccion_id, usuario_id, fecha_hora, dispositivo
FROM dbo.reproducciones
WHERE tipo_contenido = 'Anuncio';


-- EJERCICIO 1 CONSULTA
SELECT dispositivo,
       COUNT(*)                   AS anuncios,
       COUNT(DISTINCT usuario_id) AS usuarios
FROM dbo.vw_anuncios
GROUP BY dispositivo
ORDER BY anuncios DESC, dispositivo;


-- EJERCICIO 2 VISTA
CREATE OR ALTER VIEW dbo.vw_usuarios_pa
AS
SELECT usuario_id, nombre_usuario, pais, plan_suscripcion, fecha_alta
FROM dbo.usuarios
WHERE plan_suscripcion IN ('Premium', 'Familiar');


-- EJERCICIO 2 CONSULTA
SELECT usuario_id, nombre_usuario, pais, plan_suscripcion, fecha_alta
FROM dbo.vw_usuarios_pa
ORDER BY fecha_alta;


-- EJERCICIO 3 VISTA
CREATE OR ALTER VIEW dbo.vw_saltos
AS
SELECT reproduccion_id, usuario_id, cancion_id, fecha_hora, segundos_escuchados
FROM dbo.reproducciones
WHERE tipo_contenido = 'Canción'
  AND segundos_escuchados < 30;


-- EJERCICIO 3 CONSULTA
SELECT u.nombre_usuario, c.titulo, s.segundos_escuchados, s.fecha_hora
FROM dbo.vw_saltos AS s
JOIN dbo.usuarios  AS u ON u.usuario_id = s.usuario_id
JOIN dbo.canciones AS c ON c.cancion_id = s.cancion_id
ORDER BY s.fecha_hora;


-- EJERCICIO 4 VISTA
CREATE OR ALTER VIEW dbo.vw_catalo_detalle
AS
SELECT c.cancion_id,
       c.titulo,
       a.nombre AS artista,
       a.pais   AS pais_artista,
       g.nombre AS genero,
       c.duracion_seg,
       CAST(c.duracion_seg / 60.0 AS decimal(5,1)) AS duracion_min
FROM dbo.canciones AS c
JOIN dbo.artistas  AS a ON a.artista_id = c.artista_id
JOIN dbo.generos   AS g ON g.genero_id  = c.genero_id;


-- EJERCICIO 4 CONSULTA
SELECT titulo, artista, genero, duracion_seg, duracion_min
FROM dbo.vw_catalo_detalle
WHERE pais_artista = 'ES'
ORDER BY titulo;


-- EJERCICIO 5 (ERROR)
CREATE VIEW dbo.vw_canciones_por_dispositivo
AS
SELECT dispositivo, COUNT(*)
FROM dbo.reproducciones
WHERE tipo_contenido = 'Canción'
GROUP BY dispositivo
ORDER BY COUNT(*) DESC;


-- EJERCICIO 5 VISTA CORREGIDA
CREATE OR ALTER VIEW dbo.vw_canciones_por_dispositivo
AS
SELECT dispositivo, COUNT(*) AS reproducciones
FROM dbo.reproducciones
WHERE tipo_contenido = 'Canción'
GROUP BY dispositivo;


-- EJERCICIO 5 CONSULTA
SELECT dispositivo, reproducciones
FROM dbo.vw_canciones_por_dispositivo
ORDER BY reproducciones DESC, dispositivo;


-- VISTA DE LA TEORIA 
CREATE OR ALTER VIEW dbo.vw_reproducciones_validas
AS
SELECT reproduccion_id, usuario_id, cancion_id, fecha_hora, segundos_escuchados
FROM dbo.reproducciones
WHERE tipo_contenido = 'Canción'
  AND segundos_escuchados >= 30;


-- EJERCICIO 6 VISTA
CREATE OR ALTER VIEW dbo.vw_kpi_usuario
AS
SELECT u.usuario_id,
       u.nombre_usuario,
       u.plan_suscripcion,
       u.pais,
       COUNT(v.reproduccion_id) AS reproducciones_validas,
       CAST(COALESCE(SUM(v.segundos_escuchados), 0) / 60.0 AS decimal(6,1)) AS minutos,
       MAX(v.fecha_hora)        AS ultima_reproduccion_valida
FROM dbo.usuarios AS u
LEFT JOIN dbo.vw_reproducciones_validas AS v ON v.usuario_id = u.usuario_id
GROUP BY u.usuario_id, u.nombre_usuario, u.plan_suscripcion, u.pais;


-- EJERCICIO 6 A
SELECT nombre_usuario, plan_suscripcion, reproducciones_validas, minutos, ultima_reproduccion_valida
FROM dbo.vw_kpi_usuario
WHERE reproducciones_validas = 0
ORDER BY nombre_usuario;


-- EJERCICIO 6 B
SELECT nombre_usuario, plan_suscripcion, reproducciones_validas, minutos
FROM dbo.vw_kpi_usuario
WHERE plan_suscripcion IN ('Premium', 'Familiar')
ORDER BY minutos DESC, nombre_usuario;


-- EJERCICIO 7 VISTA
CREATE OR ALTER VIEW dbo.vw_organigrama
AS
WITH org AS (
    SELECT empleado_id, nombre, puesto,
           0 AS nivel,
           CAST(nombre AS nvarchar(500)) AS ruta
    FROM dbo.empleados
    WHERE jefe_id IS NULL

    UNION ALL

    SELECT e.empleado_id, e.nombre, e.puesto,
           o.nivel + 1,
           CAST(o.ruta + ' > ' + e.nombre AS nvarchar(500))
    FROM dbo.empleados AS e
    JOIN org AS o ON e.jefe_id = o.empleado_id
)
SELECT empleado_id, nombre, puesto, nivel, ruta
FROM org;


-- EJERCICIO 7 A
SELECT nombre, puesto, nivel
FROM dbo.vw_organigrama
WHERE ruta LIKE '%Raúl Benet > %'
ORDER BY nombre;


-- EJERCICIO 7 B
SELECT nivel, COUNT(*) AS empleados
FROM dbo.vw_organigrama
GROUP BY nivel
ORDER BY nivel;


-- EJERCICIO 8 VISTA
CREATE OR ALTER VIEW dbo.vw_canciones_2026
AS
SELECT cancion_id, titulo, artista_id, genero_id, duracion_seg, fecha_lanzamiento
FROM dbo.canciones
WHERE fecha_lanzamiento >= '2026-01-01'
WITH CHECK OPTION;


-- EJERCICIO 8 INICIO TRANSACCION
BEGIN TRAN;


-- EJERCICIO 8 A
UPDATE dbo.vw_canciones_2026 SET duracion_seg = 170 WHERE titulo = 'Humo Violeta';


-- EJERCICIO 8 B
UPDATE dbo.vw_canciones_2026 SET fecha_lanzamiento = '2025-12-15' WHERE titulo = 'Humo Violeta';


-- EJERCICIO 8 C
UPDATE dbo.vw_canciones_2026 SET duracion_seg = 210 WHERE titulo = 'Neón';


-- EJERCICIO 8 D
INSERT INTO dbo.vw_canciones_2026 (cancion_id, titulo, artista_id, genero_id, duracion_seg, fecha_lanzamiento)
VALUES (116, 'Eco Antiguo', 9, 2, 190, '2025-10-01');


-- EJERCICIO 8 E
INSERT INTO dbo.vw_canciones_2026 (cancion_id, titulo, artista_id, genero_id, duracion_seg, fecha_lanzamiento)
VALUES (117, 'Primer Vuelo', 9, 2, 195, '2026-10-02');


-- EJERCICIO 8 ROLLBACK
ROLLBACK;


-- EJERCICIO 8 COMPROBACION
SELECT (SELECT COUNT(*) FROM dbo.canciones) AS canciones,
       (SELECT duracion_seg FROM dbo.canciones WHERE titulo = 'Humo Violeta') AS duracion_humo_violeta;


-- EJERCICIO 9 INICIO TRANSACCION
BEGIN TRAN;


-- EJERCICIO 9 A
UPDATE dbo.vw_catalo_detalle SET duracion_seg = 205 WHERE titulo = 'Neón';


-- EJERCICIO 9 B
UPDATE dbo.vw_catalo_detalle
SET titulo = 'Neón (Remix)', artista = 'Luna Roja & DJ Coral'
WHERE titulo = 'Neón';


-- EJERCICIO 9 C
UPDATE dbo.vw_catalo_detalle SET duracion_min = 3.5 WHERE titulo = 'Neón';


-- EJERCICIO 9 D
UPDATE dbo.vw_catalo_detalle SET artista = 'Luna Roja Oficial' WHERE titulo = 'Neón';


-- EJERCICIO 9 CONSULTA ANTES DEL ROLLBACK
SELECT titulo, artista, duracion_seg
FROM dbo.vw_catalo_detalle
WHERE artista LIKE 'Luna Roja%'
ORDER BY titulo;


-- EJERCICIO 9 ROLLBACK
ROLLBACK;


-- EJERCICIO 10 (ERROR)
CREATE OR ALTER VIEW dbo.vw_artistas_ficha
WITH SCHEMABINDING
AS
SELECT *
FROM artistas AS a
JOIN dbo.generos AS g ON g.genero_id = a.genero_id;


-- EJERCICIO 10 A VISTA CORREGIDA
CREATE OR ALTER VIEW dbo.vw_artistas_ficha
WITH SCHEMABINDING
AS
SELECT a.artista_id,
       a.nombre AS artista,
       a.pais,
       g.nombre AS genero
FROM dbo.artistas AS a
JOIN dbo.generos  AS g ON g.genero_id = a.genero_id;


-- EJERCICIO 10 A CONSULTA
SELECT artista, pais, genero
FROM dbo.vw_artistas_ficha
WHERE pais = 'ES'
ORDER BY artista;


-- EJERCICIO 10 B
ALTER TABLE dbo.artistas ALTER COLUMN nombre nvarchar(150) NOT NULL;


-- EJERCICIO 10 C
SELECT referencing_schema_name, referencing_entity_name
FROM sys.dm_sql_referencing_entities(N'dbo.artistas', N'OBJECT')
ORDER BY referencing_entity_name;


-- EJERCICIO 11 VISTA DEL COMPAÑERO (ERROR AL CREAR EL INDICE)
DROP VIEW IF EXISTS dbo.vw_ix_consumo_dispositivo;


CREATE VIEW dbo.vw_ix_consumo_dispositivo
WITH SCHEMABINDING
AS
SELECT dispositivo,
       AVG(segundos_escuchados) AS media_segundos
FROM dbo.reproducciones
WHERE tipo_contenido = 'Canción'
  AND segundos_escuchados >= 30
GROUP BY dispositivo;


CREATE UNIQUE CLUSTERED INDEX IX_vw_ix_consumo_dispositivo
    ON dbo.vw_ix_consumo_dispositivo (dispositivo);


-- EJERCICIO 11 A VISTA CORREGIDA
DROP VIEW IF EXISTS dbo.vw_ix_consumo_dispositivo;


CREATE VIEW dbo.vw_ix_consumo_dispositivo
WITH SCHEMABINDING
AS
SELECT dispositivo,
       COUNT_BIG(*)             AS reproducciones_validas,
       SUM(segundos_escuchados) AS segundos
FROM dbo.reproducciones
WHERE tipo_contenido = 'Canción'
  AND segundos_escuchados >= 30
GROUP BY dispositivo;


CREATE UNIQUE CLUSTERED INDEX IX_vw_ix_consumo_dispositivo
    ON dbo.vw_ix_consumo_dispositivo (dispositivo);


-- EJERCICIO 11 B
SELECT dispositivo,
       reproducciones_validas,
       CAST(segundos / 60.0 AS decimal(6,1))                    AS minutos,
       CAST(segundos * 1.0 / reproducciones_validas AS decimal(6,1)) AS media_segundos
FROM dbo.vw_ix_consumo_dispositivo WITH (NOEXPAND)
ORDER BY reproducciones_validas DESC, dispositivo;


-- EJERCICIO 11 C
BEGIN TRAN;

INSERT INTO dbo.reproducciones
    (reproduccion_id, usuario_id, cancion_id, fecha_hora, segundos_escuchados, dispositivo, tipo_contenido)
VALUES (44, 6, 102, '2026-09-22 21:00', 201, 'Smart TV', 'Canción');

SELECT dispositivo, reproducciones_validas, segundos
FROM dbo.vw_ix_consumo_dispositivo WITH (NOEXPAND)
WHERE dispositivo = 'Smart TV';

ROLLBACK;

