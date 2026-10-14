USE SonoraDB;
GO

/* EJERCICIO 1. Copia de artistas */
DROP TABLE IF EXISTS dbo.artistas_copia;
SELECT *
INTO dbo.artistas_copia
FROM dbo.artistas;
SELECT COUNT(*) AS filas FROM dbo.artistas_copia;

/* EJERCICIO 2. Usuarios de Latinoamérica */
DROP TABLE IF EXISTS dbo.usuarios_latam;
SELECT usuario_id, nombre_usuario, pais, plan_suscripcion
INTO dbo.usuarios_latam
FROM dbo.usuarios
WHERE pais IN ('MX', 'AR', 'CO', 'PR');
SELECT * FROM dbo.usuarios_latam ORDER BY pais, nombre_usuario;

/* EJERCICIO 3. Tabla vacía con la estructura de usuarios */
DROP TABLE IF EXISTS dbo.stg_usuarios_2309;
SELECT *
INTO dbo.stg_usuarios_2309
FROM dbo.usuarios
WHERE 1 = 0;
SELECT COUNT(*) AS filas FROM dbo.stg_usuarios_2309;
SELECT COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME = 'stg_usuarios_2309'
ORDER BY ORDINAL_POSITION;

/* EJERCICIO 4. Anuncios emitidos */
DROP TABLE IF EXISTS dbo.anuncios_emitidos;
SELECT reproduccion_id, usuario_id, fecha_hora, dispositivo
INTO dbo.anuncios_emitidos
FROM dbo.reproducciones
WHERE tipo_contenido = 'Anuncio';
SELECT * FROM dbo.anuncios_emitidos ORDER BY reproduccion_id;

/* EJERCICIO 5. Cruce de países: alias explícitos y nombre de destino */
DROP TABLE IF EXISTS dbo.cruce_paises;
SELECT u.pais AS pais_usuario, a.pais AS pais_artista, COUNT(*) AS reproducciones
INTO dbo.cruce_paises
FROM dbo.reproducciones AS r
JOIN dbo.usuarios AS u ON u.usuario_id = r.usuario_id
JOIN dbo.canciones AS c ON c.cancion_id = r.cancion_id
JOIN dbo.artistas AS a ON a.artista_id = c.artista_id
WHERE r.tipo_contenido = N'Canción'
  AND r.segundos_escuchados >= 30
GROUP BY u.pais, a.pais;
SELECT TOP (5) *
FROM dbo.cruce_paises
ORDER BY reproducciones DESC, pais_usuario, pais_artista;

/* EJERCICIO 6. Ficha de canciones con tipos controlados */
DROP TABLE IF EXISTS dbo.canciones_ficha;
SELECT cancion_id, titulo,
       CAST(duracion_seg / 60.0 AS decimal(4,1)) AS duracion_min,
       CAST(CASE WHEN duracion_seg >= 300 THEN 'Larga'
                 WHEN duracion_seg >= 180 THEN 'Media'
                 ELSE 'Corta' END AS nvarchar(10)) AS categoria
INTO dbo.canciones_ficha
FROM dbo.canciones;
SELECT COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH,
       NUMERIC_PRECISION, NUMERIC_SCALE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME = 'canciones_ficha'
ORDER BY ORDINAL_POSITION;
SELECT categoria, COUNT(*) AS canciones
FROM dbo.canciones_ficha
GROUP BY categoria
ORDER BY canciones, categoria;

/* EJERCICIO 7. Seguimiento de lanzamientos */
DROP TABLE IF EXISTS dbo.seguimiento_lanzamientos;
SELECT cancion_id, titulo, fecha_lanzamiento,
       CAST('Sin revisar' AS nvarchar(30)) AS estado,
       CAST(NULL AS nvarchar(100)) AS revisado_por,
       CAST(NULL AS date) AS fecha_revision
INTO dbo.seguimiento_lanzamientos
FROM dbo.canciones
WHERE fecha_lanzamiento >= '20260801';
UPDATE dbo.seguimiento_lanzamientos
SET estado = 'Revisado: apta para portada',
    revisado_por = 'Carmen Lozano',
    fecha_revision = '20260923'
WHERE titulo = 'Galaxia Dembow';
SELECT * FROM dbo.seguimiento_lanzamientos ORDER BY fecha_lanzamiento;

/* EJERCICIO 8. Catálogo completo */
DROP TABLE IF EXISTS dbo.catalogo_completo;
SELECT c.cancion_id, c.titulo, a.nombre AS artista, a.pais AS pais_artista,
       g.nombre AS genero, padre.nombre AS genero_padre
INTO dbo.catalogo_completo
FROM dbo.canciones AS c
JOIN dbo.artistas AS a ON a.artista_id = c.artista_id
JOIN dbo.generos AS g ON g.genero_id = c.genero_id
LEFT JOIN dbo.generos AS padre ON padre.genero_id = g.genero_padre_id;
SELECT genero_padre, COUNT(*) AS canciones
FROM dbo.catalogo_completo
GROUP BY genero_padre
ORDER BY canciones DESC, genero_padre;

/* EJERCICIO 9. Actividad de usuarios mediante CTE */
DROP TABLE IF EXISTS dbo.actividad_usuarios;
WITH actividad AS (
    SELECT usuario_id,
           SUM(CASE WHEN tipo_contenido = N'Canción' AND segundos_escuchados >= 30 THEN 1 ELSE 0 END) AS validas,
           SUM(CASE WHEN tipo_contenido = N'Canción' AND segundos_escuchados < 30 THEN 1 ELSE 0 END) AS saltos,
           SUM(CASE WHEN tipo_contenido = N'Anuncio' THEN 1 ELSE 0 END) AS anuncios
    FROM dbo.reproducciones
    GROUP BY usuario_id
)
SELECT u.usuario_id, u.nombre_usuario, u.plan_suscripcion,
       COALESCE(a.validas, 0) AS validas, COALESCE(a.saltos, 0) AS saltos,
       COALESCE(a.anuncios, 0) AS anuncios
INTO dbo.actividad_usuarios
FROM dbo.usuarios AS u
LEFT JOIN actividad AS a ON a.usuario_id = u.usuario_id;
SELECT * FROM dbo.actividad_usuarios ORDER BY usuario_id;

/* EJERCICIO 10. Organigrama plano */
DROP TABLE IF EXISTS dbo.organigrama_plano;
WITH arbol AS (
    SELECT empleado_id, nombre, puesto, jefe_id, 0 AS nivel,
           CAST(nombre AS nvarchar(1000)) AS ruta
    FROM dbo.empleados
    WHERE jefe_id IS NULL
    UNION ALL
    SELECT e.empleado_id, e.nombre, e.puesto, e.jefe_id, a.nivel + 1,
           CAST(a.ruta + ' > ' + e.nombre AS nvarchar(1000))
    FROM dbo.empleados AS e
    JOIN arbol AS a ON a.empleado_id = e.jefe_id
)
SELECT empleado_id, nombre, puesto, nivel, ruta
INTO dbo.organigrama_plano
FROM arbol
OPTION (MAXRECURSION 100);
SELECT nivel, COUNT(*) AS empleados
FROM dbo.organigrama_plano GROUP BY nivel ORDER BY nivel;
SELECT nombre, puesto, nivel
FROM dbo.organigrama_plano
WHERE ruta LIKE '%Raúl Benet%'
ORDER BY nivel, nombre;

/* EJERCICIO 11. Personas por país */
DROP TABLE IF EXISTS dbo.personas_por_pais;
SELECT pais, CAST('Usuario' AS nvarchar(10)) AS tipo, nombre_usuario AS nombre
INTO dbo.personas_por_pais
FROM dbo.usuarios
UNION ALL
SELECT pais, CAST('Artista' AS nvarchar(10)), nombre
FROM dbo.artistas;
SELECT pais,
       SUM(CASE WHEN tipo = 'Usuario' THEN 1 ELSE 0 END) AS usuarios,
       SUM(CASE WHEN tipo = 'Artista' THEN 1 ELSE 0 END) AS artistas
FROM dbo.personas_por_pais
GROUP BY pais
ORDER BY usuarios DESC, pais;

/* EJERCICIO 12. Foto de usuarios por plan */
DROP TABLE IF EXISTS dbo.foto_usuarios_plan;
SELECT plan_suscripcion, COUNT(*) AS usuarios
INTO dbo.foto_usuarios_plan
FROM dbo.usuarios
GROUP BY plan_suscripcion;
BEGIN TRANSACTION;
UPDATE dbo.usuarios SET plan_suscripcion = 'Premium'
WHERE nombre_usuario = 'nachox';
SELECT f.plan_suscripcion, f.usuarios AS usuarios_foto, COUNT(u.usuario_id) AS usuarios_ahora
FROM dbo.foto_usuarios_plan AS f
LEFT JOIN dbo.usuarios AS u ON u.plan_suscripcion = f.plan_suscripcion
GROUP BY f.plan_suscripcion, f.usuarios
HAVING f.usuarios <> COUNT(u.usuario_id);
ROLLBACK TRANSACTION;

/* EJERCICIO 13. Ranking con sustitución transaccional */
DROP TABLE IF EXISTS dbo.ranking_artistas_nueva;
SELECT a.artista_id, a.nombre AS artista,
       COUNT(r.reproduccion_id) AS reproducciones_validas,
       COUNT(DISTINCT r.usuario_id) AS oyentes
INTO dbo.ranking_artistas_nueva
FROM dbo.artistas AS a
JOIN dbo.canciones AS c ON c.artista_id = a.artista_id
JOIN dbo.reproducciones AS r ON r.cancion_id = c.cancion_id
WHERE r.tipo_contenido = N'Canción' AND r.segundos_escuchados >= 30
GROUP BY a.artista_id, a.nombre;
SELECT COUNT(*) AS filas,
       COUNT(*) - COUNT(DISTINCT artista_id) AS ids_repetidos
FROM dbo.ranking_artistas_nueva;
BEGIN TRANSACTION;
DROP TABLE IF EXISTS dbo.ranking_artistas;
EXEC sys.sp_rename N'dbo.ranking_artistas_nueva', N'ranking_artistas';
ALTER TABLE dbo.ranking_artistas
ADD CONSTRAINT PK_ranking_artistas PRIMARY KEY (artista_id);
COMMIT TRANSACTION;
SELECT artista, reproducciones_validas, oyentes
FROM dbo.ranking_artistas
ORDER BY reproducciones_validas DESC, artista;
