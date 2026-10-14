USE SonoraDB;
GO

/* EJERCICIO 1 */
DROP TABLE IF EXISTS #lanzamientos_2026;
SELECT c.cancion_id, c.titulo, a.nombre AS artista, c.fecha_lanzamiento
INTO #lanzamientos_2026
FROM dbo.canciones AS c JOIN dbo.artistas AS a ON a.artista_id = c.artista_id
WHERE c.fecha_lanzamiento >= '20260101' AND c.fecha_lanzamiento < '20270101';
SELECT artista, COUNT(*) AS lanzamientos FROM #lanzamientos_2026
GROUP BY artista ORDER BY lanzamientos DESC, artista;

/* EJERCICIO 2 */
DROP TABLE IF EXISTS #usuarios_pago;
CREATE TABLE #usuarios_pago (
    usuario_id int NOT NULL PRIMARY KEY, nombre_usuario nvarchar(100) NOT NULL,
    pais char(2) NOT NULL, plan_suscripcion nvarchar(20) NOT NULL
);
INSERT INTO #usuarios_pago
SELECT usuario_id, nombre_usuario, pais, plan_suscripcion
FROM dbo.usuarios WHERE plan_suscripcion IN (N'Premium', N'Familiar');
SELECT pais, COUNT(*) AS usuarios_pago FROM #usuarios_pago
GROUP BY pais ORDER BY usuarios_pago DESC, pais;

/* EJERCICIO 3 */
DROP TABLE IF EXISTS #largas;
SELECT cancion_id, titulo, duracion_seg INTO #largas
FROM dbo.canciones WHERE duracion_seg > 300;
SELECT COUNT(*) AS canciones_largas FROM #largas;

/* EJERCICIO 4: GO separa lotes; la temporal sobrevive y la variable no. */
DROP TABLE IF EXISTS #paises;
CREATE TABLE #paises (pais char(2) NOT NULL);
DECLARE @paises TABLE (pais char(2) NOT NULL);
INSERT INTO #paises VALUES ('ES'), ('MX');
INSERT INTO @paises VALUES ('ES'), ('MX');
SELECT COUNT(*) AS a FROM #paises;
SELECT COUNT(*) AS b FROM @paises;
GO

/* EJERCICIO 5 */
DROP TABLE IF EXISTS #validas;
SELECT r.reproduccion_id, r.usuario_id, r.cancion_id,
       r.segundos_escuchados, r.dispositivo
INTO #validas
FROM dbo.reproducciones AS r
WHERE r.tipo_contenido = 'Canción' AND r.segundos_escuchados >= 30;
SELECT u.pais, COUNT(*) AS reproducciones,
       CAST(SUM(v.segundos_escuchados) / 60.0 AS decimal(10,1)) AS minutos
FROM #validas AS v JOIN dbo.usuarios AS u ON u.usuario_id = v.usuario_id
GROUP BY u.pais ORDER BY reproducciones DESC;
SELECT c.titulo FROM dbo.canciones AS c
WHERE NOT EXISTS (SELECT 1 FROM #validas AS v WHERE v.cancion_id = c.cancion_id)
ORDER BY c.titulo;
SELECT u.nombre_usuario, u.plan_suscripcion FROM dbo.usuarios AS u
WHERE NOT EXISTS (SELECT 1 FROM #validas AS v WHERE v.usuario_id = u.usuario_id);

/* EJERCICIO 6 */
DROP TABLE IF EXISTS #validas_semana;
SELECT r.usuario_id, r.segundos_escuchados INTO #validas_semana
FROM dbo.reproducciones AS r
WHERE r.tipo_contenido = 'Canción' AND r.segundos_escuchados >= 30
  AND r.fecha_hora >= '20260916' AND r.fecha_hora < '20260923';
DECLARE @tarifas TABLE (plan_suscripcion nvarchar(20) PRIMARY KEY, euros_minuto decimal(4,2));
INSERT INTO @tarifas VALUES ('Premium', .08), ('Familiar', .08), ('Free', .02);
SELECT u.plan_suscripcion,
       CAST(SUM(v.segundos_escuchados) / 60.0 AS decimal(10,1)) AS minutos,
       t.euros_minuto,
       CAST(SUM(v.segundos_escuchados) / 60.0 * t.euros_minuto AS decimal(10,2)) AS importe
FROM #validas_semana AS v JOIN dbo.usuarios AS u ON u.usuario_id = v.usuario_id
JOIN @tarifas AS t ON t.plan_suscripcion = u.plan_suscripcion
GROUP BY u.plan_suscripcion, t.euros_minuto ORDER BY importe DESC;

/* EJERCICIO 7 */
DROP TABLE IF EXISTS #catalogo;
SELECT cancion_id, titulo, duracion_seg INTO #catalogo FROM dbo.canciones;
ALTER TABLE #catalogo ADD formato nvarchar(10);
UPDATE #catalogo SET formato = CASE WHEN duracion_seg < 180 THEN N'Corta'
    WHEN duracion_seg <= 300 THEN N'Estándar' ELSE N'Larga' END;
SELECT formato, COUNT(*) AS canciones FROM #catalogo GROUP BY formato
ORDER BY canciones DESC, formato;
DELETE FROM #catalogo WHERE formato = N'Corta';
SELECT (SELECT COUNT(*) FROM #catalogo) AS filas_catalogo_temporal,
       (SELECT COUNT(*) FROM dbo.canciones) AS filas_canciones;

/* EJERCICIO 8 */
DROP TABLE IF EXISTS ##artistas_semana;
SELECT a.nombre AS artista, COUNT(*) AS reproducciones,
       CAST(SUM(r.segundos_escuchados) / 60.0 AS decimal(10,1)) AS minutos
INTO ##artistas_semana
FROM dbo.reproducciones AS r
JOIN dbo.canciones AS c ON c.cancion_id = r.cancion_id
JOIN dbo.artistas AS a ON a.artista_id = c.artista_id
WHERE r.tipo_contenido = 'Canción' AND r.segundos_escuchados >= 30
  AND r.fecha_hora >= '20260916' AND r.fecha_hora < '20260923'
GROUP BY a.nombre;
SELECT * FROM ##artistas_semana WHERE reproducciones > 1 ORDER BY reproducciones DESC;

/* EJERCICIO 9 */
DROP TABLE IF EXISTS #precios;
CREATE TABLE #precios (plan_suscripcion nvarchar(20) PRIMARY KEY, precio_mes decimal(5,2) NOT NULL);
INSERT INTO #precios VALUES ('Premium', 10.99), ('Familiar', 17.99);
DECLARE @cambios TABLE (plan_suscripcion nvarchar(20), precio_nuevo decimal(5,2));
BEGIN TRANSACTION;
UPDATE #precios SET precio_mes = 11.99 WHERE plan_suscripcion = 'Premium';
INSERT INTO @cambios VALUES ('Premium', 11.99);
ROLLBACK TRANSACTION;
SELECT plan_suscripcion, precio_mes FROM #precios ORDER BY plan_suscripcion;
SELECT plan_suscripcion, precio_nuevo FROM @cambios;

/* EJERCICIO 10 */
DROP TABLE IF EXISTS #arbol_generos;
WITH arbol AS (
    SELECT genero_id, nombre AS genero_principal
    FROM dbo.generos WHERE genero_padre_id IS NOT NULL
      AND genero_padre_id = (SELECT genero_id FROM dbo.generos WHERE nombre = N'Música')
    UNION ALL
    SELECT g.genero_id, a.genero_principal
    FROM dbo.generos AS g JOIN arbol AS a ON g.genero_padre_id = a.genero_id
)
SELECT genero_id, genero_principal INTO #arbol_generos FROM arbol
OPTION (MAXRECURSION 100);
SELECT ag.genero_principal, COUNT(*) AS canciones
FROM #arbol_generos ag JOIN dbo.canciones c ON c.genero_id = ag.genero_id
GROUP BY ag.genero_principal ORDER BY canciones DESC, ag.genero_principal;
SELECT ag.genero_principal, COUNT(*) AS reproducciones,
       CAST(SUM(r.segundos_escuchados) / 60.0 AS decimal(10,1)) AS minutos
FROM #arbol_generos ag JOIN dbo.canciones c ON c.genero_id = ag.genero_id
JOIN dbo.reproducciones r ON r.cancion_id = c.cancion_id
WHERE r.tipo_contenido = N'Canción' AND r.segundos_escuchados >= 30
GROUP BY ag.genero_principal ORDER BY reproducciones DESC;

/* EJERCICIO 11 */
DROP TABLE IF EXISTS #novedades;
SELECT DISTINCT cancion_id, titulo, artista_id, duracion_seg INTO #novedades
FROM dbo.stg_canciones_2509;
SELECT cancion_id, COUNT(*) AS veces FROM #novedades GROUP BY cancion_id HAVING COUNT(*) > 1;
DELETE n FROM #novedades n WHERE EXISTS (SELECT 1 FROM dbo.canciones c WHERE c.cancion_id = n.cancion_id);
SELECT * FROM #novedades ORDER BY cancion_id;

/* EJERCICIO 12 */
DROP TABLE IF EXISTS #novedades_rechazadas;
CREATE TABLE #novedades_rechazadas (
    cancion_id int, titulo nvarchar(150), motivo nvarchar(30)
);
INSERT INTO #novedades_rechazadas
SELECT n.cancion_id, n.titulo, N'Artista inexistente'
FROM #novedades n WHERE NOT EXISTS
    (SELECT 1 FROM dbo.artistas a WHERE a.artista_id = n.artista_id);
DELETE n FROM #novedades n WHERE NOT EXISTS
    (SELECT 1 FROM dbo.artistas a WHERE a.artista_id = n.artista_id);
INSERT INTO #novedades_rechazadas
SELECT cancion_id, titulo, N'Duración no válida'
FROM #novedades WHERE duracion_seg <= 0;
DELETE FROM #novedades WHERE duracion_seg <= 0;
SELECT * FROM #novedades_rechazadas ORDER BY cancion_id;
BEGIN TRANSACTION;
INSERT INTO dbo.canciones (cancion_id, titulo, artista_id, duracion_seg)
SELECT cancion_id, titulo, artista_id, duracion_seg FROM #novedades;
SELECT COUNT(*) AS canciones_durante_transaccion FROM dbo.canciones;
ROLLBACK TRANSACTION;
