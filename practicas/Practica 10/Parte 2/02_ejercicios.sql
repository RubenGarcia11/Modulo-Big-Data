USE SonoraDB;
GO

/* EJERCICIO 1. Usuarios por plan */
CREATE OR ALTER PROCEDURE dbo.usp_usuarios_por_plan
AS
BEGIN
    SET NOCOUNT ON;

    SELECT plan_suscripcion, COUNT(*) AS usuarios
    FROM dbo.usuarios
    GROUP BY plan_suscripcion
    ORDER BY usuarios DESC, plan_suscripcion;
END;
GO

EXEC dbo.usp_usuarios_por_plan;
GO

/* EJERCICIO 2. Canciones de un artista */
CREATE OR ALTER PROCEDURE dbo.usp_canciones_de_artista
    @artista  nvarchar(100)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT c.titulo, c.duracion_seg, c.fecha_lanzamiento
    FROM dbo.canciones AS c
    JOIN dbo.artistas  AS a ON a.artista_id = c.artista_id
    WHERE a.nombre = @artista
    ORDER BY c.fecha_lanzamiento;
END;
GO

EXEC dbo.usp_canciones_de_artista @artista = N'MC Brisa';
EXEC dbo.usp_canciones_de_artista @artista = N'Los Planetas';
GO

/* EJERCICIO 3. Llamadas con parámetros (una por lote para ver cada error) */
EXEC dbo.usp_top_canciones '2026-09-16';
GO
EXEC dbo.usp_top_canciones @plan = N'Familiar', @hasta = '2026-09-23', @desde = '2026-09-16';
GO
EXEC dbo.usp_top_canciones '2026-09-16', '2026-09-23', N'Free';
GO
EXEC dbo.usp_top_canciones @desde = '2026-09-16', '2026-09-23';
GO
EXEC dbo.usp_top_canciones '2026-09-23', '2026-09-16';
GO

/* EJERCICIO 4. Altas desde una fecha, con país opcional */
CREATE OR ALTER PROCEDURE dbo.usp_altas_desde
    @desde  date,
    @pais   char(2) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT nombre_usuario, pais, plan_suscripcion, fecha_alta
    FROM dbo.usuarios
    WHERE fecha_alta >= @desde
      AND (@pais IS NULL OR pais = @pais)
    ORDER BY fecha_alta, nombre_usuario;
END;
GO

EXEC dbo.usp_altas_desde @desde = '2026-01-01';
EXEC dbo.usp_altas_desde @desde = '2026-01-01', @pais = 'ES';
GO

/* EJERCICIO 5. Actividad de un usuario con parámetros OUTPUT */
CREATE OR ALTER PROCEDURE dbo.usp_actividad_usuario
    @nombre_usuario  nvarchar(50),
    @reproducciones  int           OUTPUT,
    @minutos         decimal(8,1)  OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT @reproducciones = COUNT(*),
           @minutos        = CAST(COALESCE(SUM(r.segundos_escuchados), 0) / 60.0 AS decimal(8,1))
    FROM dbo.reproducciones AS r
    JOIN dbo.usuarios AS u ON u.usuario_id = r.usuario_id
    WHERE u.nombre_usuario = @nombre_usuario
      AND r.tipo_contenido = N'Canción'
      AND r.segundos_escuchados >= 30;
END;
GO

DECLARE @n int, @min decimal(8,1);

EXEC dbo.usp_actividad_usuario @nombre_usuario = N'alexbeats',
     @reproducciones = @n OUTPUT, @minutos = @min OUTPUT;
SELECT @n AS reproducciones, @min AS minutos;

EXEC dbo.usp_actividad_usuario @nombre_usuario = N'vale_indie',
     @reproducciones = @n OUTPUT, @minutos = @min OUTPUT;
SELECT @n AS reproducciones, @min AS minutos;

EXEC dbo.usp_actividad_usuario @nombre_usuario = N'fantasma',
     @reproducciones = @n OUTPUT, @minutos = @min OUTPUT;
SELECT @n AS reproducciones, @min AS minutos;
GO

/* EJERCICIO 6. Segmento de un usuario con IF encadenados y RETURN */
CREATE OR ALTER PROCEDURE dbo.usp_segmento_usuario
    @nombre_usuario  nvarchar(50),
    @desde           date,
    @hasta           date
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @minutos decimal(8,1);
    DECLARE @segmento nvarchar(20);

    IF NOT EXISTS (SELECT 1 FROM dbo.usuarios WHERE nombre_usuario = @nombre_usuario)
    BEGIN
        PRINT N'Usuario no encontrado: ' + @nombre_usuario;
        RETURN 1;
    END;

    SELECT @minutos = CAST(COALESCE(SUM(r.segundos_escuchados), 0) / 60.0 AS decimal(8,1))
    FROM dbo.reproducciones AS r
    JOIN dbo.usuarios AS u ON u.usuario_id = r.usuario_id
    WHERE u.nombre_usuario = @nombre_usuario
      AND r.tipo_contenido = N'Canción'
      AND r.segundos_escuchados >= 30
      AND r.fecha_hora >= @desde
      AND r.fecha_hora <  @hasta;

    IF @minutos >= 10
        SET @segmento = N'Intensivo';
    ELSE IF @minutos >= 6
        SET @segmento = N'Habitual';
    ELSE IF @minutos > 0
        SET @segmento = N'Ocasional';
    ELSE
        SET @segmento = N'Sin actividad';

    SELECT @nombre_usuario AS nombre_usuario, @minutos AS minutos, @segmento AS segmento;

    RETURN 0;
END;
GO

DECLARE @estado int;

EXEC @estado = dbo.usp_segmento_usuario N'lucia.m',    '2026-09-16', '2026-09-23'; SELECT @estado AS codigo_retorno;
EXEC @estado = dbo.usp_segmento_usuario N'marta_rock', '2026-09-16', '2026-09-23'; SELECT @estado AS codigo_retorno;
EXEC @estado = dbo.usp_segmento_usuario N'sofi.trap',  '2026-09-16', '2026-09-23'; SELECT @estado AS codigo_retorno;
EXEC @estado = dbo.usp_segmento_usuario N'vale_indie', '2026-09-16', '2026-09-23'; SELECT @estado AS codigo_retorno;
EXEC @estado = dbo.usp_segmento_usuario N'fantasma',   '2026-09-16', '2026-09-23'; SELECT @estado AS codigo_retorno;
GO

/* EJERCICIO 7. Cifras por día con WHILE y variable de tabla */
CREATE OR ALTER PROCEDURE dbo.usp_cifras_por_dia
    @desde  date,
    @hasta  date
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @cifras TABLE (
        dia             date          NOT NULL,
        reproducciones  int           NOT NULL,
        minutos         decimal(8,1)  NOT NULL
    );

    DECLARE @dia date = @desde;
    DECLARE @dia_siguiente date;
    DECLARE @n int, @min decimal(8,1);

    WHILE @dia < @hasta
    BEGIN
        SET @dia_siguiente = DATEADD(DAY, 1, @dia);

        EXEC dbo.usp_cifras_periodo
             @desde = @dia, @hasta = @dia_siguiente,
             @reproducciones = @n OUTPUT, @minutos = @min OUTPUT;

        INSERT INTO @cifras (dia, reproducciones, minutos)
        VALUES (@dia, @n, @min);

        SET @dia = @dia_siguiente;
    END;

    SELECT dia, reproducciones, minutos
    FROM @cifras
    ORDER BY dia;
END;
GO

EXEC dbo.usp_cifras_por_dia @desde = '2026-09-20', @hasta = '2026-09-25';
GO

/* EJERCICIO 8. TRY ... CATCH: qué filas quedan */
DROP TABLE IF EXISTS #pasos;

CREATE TABLE #pasos (
    paso   int           NOT NULL PRIMARY KEY,
    texto  nvarchar(30)  NOT NULL
);

BEGIN TRY
    INSERT INTO #pasos (paso, texto) VALUES (1, N'inicio');
    INSERT INTO #pasos (paso, texto) VALUES (2, NULL);
    INSERT INTO #pasos (paso, texto) VALUES (3, N'después del fallo');
END TRY
BEGIN CATCH
    INSERT INTO #pasos (paso, texto) VALUES (4, N'en el CATCH');

    IF ERROR_NUMBER() = 2627
        INSERT INTO #pasos (paso, texto) VALUES (5, N'clave duplicada');
        INSERT INTO #pasos (paso, texto) VALUES (6, N'¿y esta?');
END CATCH;

INSERT INTO #pasos (paso, texto) VALUES (7, N'fin del script');

SELECT paso, texto FROM #pasos ORDER BY paso;
GO

/* EJERCICIO 9. Alta de artista con validaciones y THROW */
CREATE OR ALTER PROCEDURE dbo.usp_alta_artista
    @nombre      nvarchar(100),
    @pais        char(2),
    @genero      nvarchar(50),
    @artista_id  int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @genero_id int;

    SET @genero_id = (SELECT genero_id FROM dbo.generos WHERE nombre = @genero);

    IF @genero_id IS NULL
        THROW 50010, N'El género indicado no existe.', 1;

    IF EXISTS (SELECT 1 FROM dbo.artistas WHERE nombre = @nombre)
        THROW 50011, N'Ya existe un artista con ese nombre.', 1;

    SET @artista_id = (SELECT MAX(artista_id) FROM dbo.artistas) + 1;

    INSERT INTO dbo.artistas (artista_id, nombre, pais, genero_id)
    VALUES (@artista_id, @nombre, @pais, @genero_id);
END;
GO

DECLARE @id int;
EXEC dbo.usp_alta_artista @nombre = N'Aurora Boreal', @pais = 'ES', @genero = N'Synthwave', @artista_id = @id OUTPUT;
GO

DECLARE @id int;
EXEC dbo.usp_alta_artista @nombre = N'Aurora Boreal', @pais = 'ES', @genero = N'House', @artista_id = @id OUTPUT;
SELECT @id AS artista_id_devuelto;
SELECT artista_id, nombre, pais, genero_id FROM dbo.artistas WHERE artista_id = @id;
GO

DECLARE @id int;
EXEC dbo.usp_alta_artista @nombre = N'Aurora Boreal', @pais = 'ES', @genero = N'House', @artista_id = @id OUTPUT;
GO

DELETE FROM dbo.artistas WHERE nombre = N'Aurora Boreal';
GO

/* EJERCICIO 10. Baja de usuario: todo o nada */
DROP TABLE IF EXISTS dbo.bajas_usuarios;

CREATE TABLE dbo.bajas_usuarios (
    usuario_id      int           NOT NULL PRIMARY KEY,
    nombre_usuario  nvarchar(50)  NOT NULL,
    motivo          nvarchar(30)  NOT NULL,
    fecha_baja      datetime2(0)  NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT CK_bajas_usuarios_motivo
        CHECK (motivo IN (N'Solicitud del usuario', N'Impago', N'Fraude'))
);
GO

CREATE OR ALTER PROCEDURE dbo.usp_baja_usuario
    @nombre_usuario  nvarchar(50),
    @motivo          nvarchar(30)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @usuario_id int;

    SET @usuario_id = (SELECT usuario_id FROM dbo.usuarios WHERE nombre_usuario = @nombre_usuario);

    BEGIN TRAN;

        DELETE FROM dbo.reproducciones
        WHERE usuario_id = @usuario_id;

        INSERT INTO dbo.bajas_usuarios (usuario_id, nombre_usuario, motivo)
        VALUES (@usuario_id, @nombre_usuario, @motivo);

        DELETE FROM dbo.usuarios
        WHERE usuario_id = @usuario_id;

    COMMIT;
END;
GO

-- a) Versión de Hugo, motivo no admitido
EXEC dbo.usp_baja_usuario @nombre_usuario = N'pau.synth', @motivo = N'Se ha cansado';
GO

SELECT (SELECT COUNT(*) FROM dbo.reproducciones) AS reproducciones,
       (SELECT COUNT(*) FROM dbo.usuarios)       AS usuarios,
       (SELECT COUNT(*) FROM dbo.bajas_usuarios) AS bajas;
GO

-- >>> PUNTO DE PARTIDA (b: recuperar al usuario y sus reproducciones)

-- c) Versión con la plantilla: XACT_ABORT, validación previa, TRY/CATCH y ROLLBACK
CREATE OR ALTER PROCEDURE dbo.usp_baja_usuario
    @nombre_usuario  nvarchar(50),
    @motivo          nvarchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @usuario_id int;

    SET @usuario_id = (SELECT usuario_id FROM dbo.usuarios WHERE nombre_usuario = @nombre_usuario);

    IF @usuario_id IS NULL
        THROW 50020, N'El usuario no existe.', 1;

    BEGIN TRY
        BEGIN TRAN;

            DELETE FROM dbo.reproducciones
            WHERE usuario_id = @usuario_id;

            INSERT INTO dbo.bajas_usuarios (usuario_id, nombre_usuario, motivo)
            VALUES (@usuario_id, @nombre_usuario, @motivo);

            DELETE FROM dbo.usuarios
            WHERE usuario_id = @usuario_id;

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;

        THROW;
    END CATCH;
END;
GO

EXEC dbo.usp_baja_usuario @nombre_usuario = N'pau.synth', @motivo = N'Se ha cansado';
GO

SELECT (SELECT COUNT(*) FROM dbo.reproducciones) AS reproducciones,
       (SELECT COUNT(*) FROM dbo.usuarios)       AS usuarios,
       (SELECT COUNT(*) FROM dbo.bajas_usuarios) AS bajas;
GO

-- d) Motivo admitido
EXEC dbo.usp_baja_usuario @nombre_usuario = N'pau.synth', @motivo = N'Solicitud del usuario';
GO

SELECT (SELECT COUNT(*) FROM dbo.reproducciones) AS reproducciones,
       (SELECT COUNT(*) FROM dbo.usuarios)       AS usuarios,
       (SELECT COUNT(*) FROM dbo.bajas_usuarios) AS bajas;
GO

-- >>> PUNTO DE PARTIDA (final del ejercicio)

/* EJERCICIO 11. Refresco del resumen con transacción y log */
CREATE OR ALTER PROCEDURE dbo.usp_refrescar_resumen_diario
    @desde  date,
    @hasta  date
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @log_id int, @insertadas int;

    INSERT INTO dbo.log_cargas (proceso, inicio, estado)
    VALUES (N'usp_refrescar_resumen_diario', SYSDATETIME(), N'En curso');

    SET @log_id = SCOPE_IDENTITY();

    BEGIN TRY
        IF @desde IS NULL OR @hasta IS NULL OR @desde >= @hasta
            THROW 50001, N'Periodo no válido: @desde debe ser anterior a @hasta.', 1;

        BEGIN TRAN;

            DELETE FROM dbo.resumen_diario
            WHERE dia >= @desde
              AND dia <  @hasta;

            INSERT INTO dbo.resumen_diario (dia, reproducciones, oyentes, minutos)
            SELECT CAST(r.fecha_hora AS date),
                   COUNT(*),
                   COUNT(DISTINCT r.usuario_id),
                   CAST(SUM(r.segundos_escuchados) / 60.0 AS decimal(8,1))
            FROM dbo.reproducciones AS r
            WHERE r.tipo_contenido = N'Canción'
              AND r.segundos_escuchados >= 30
              AND r.fecha_hora >= @desde
              AND r.fecha_hora <  @hasta
            GROUP BY CAST(r.fecha_hora AS date);

            SET @insertadas = @@ROWCOUNT;

        COMMIT;

        UPDATE dbo.log_cargas
        SET fin = SYSDATETIME(), filas_insertadas = @insertadas, estado = N'OK'
        WHERE log_id = @log_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;

        UPDATE dbo.log_cargas
        SET fin = SYSDATETIME(), estado = N'Error', mensaje_error = ERROR_MESSAGE()
        WHERE log_id = @log_id;

        THROW;
    END CATCH;
END;
GO

EXEC dbo.usp_refrescar_resumen_diario @desde = '2026-09-16', @hasta = '2026-09-23';
GO
EXEC dbo.usp_refrescar_resumen_diario @desde = '2026-09-23', @hasta = '2026-09-16';
GO

SELECT TOP (2) proceso, filas_insertadas, estado, mensaje_error
FROM dbo.log_cargas
ORDER BY log_id DESC;
GO

/* EJERCICIO 12. Idempotencia: respuestas razonadas en el README.
   Arreglos propuestos para A y B (no se ejecutan): */

-- A (arreglado): borrar el periodo antes de recalcularlo, dentro de una transacción
-- BEGIN TRAN;
--     DELETE FROM dbo.resumen_diario WHERE dia >= '2026-09-16' AND dia < '2026-09-23';
--     INSERT INTO dbo.resumen_diario (...) SELECT ... ;   -- el mismo SELECT
-- COMMIT;

-- B (arreglado): fijar el valor final en vez de sumar, o dejar constancia de que ya se aplicó
-- UPDATE dbo.canciones
-- SET duracion_seg = duracion_seg + 5
-- WHERE artista_id = 4
--   AND NOT EXISTS (SELECT 1 FROM dbo.correcciones_aplicadas WHERE codigo = N'intro_los_voltios');
-- (y registrar la corrección en la misma transacción)
GO

/* EJERCICIO 13. Carga de altas de usuarios */
DROP TABLE IF EXISTS dbo.rechazos_altas;

CREATE TABLE dbo.rechazos_altas (
    log_id          int           NOT NULL,
    usuario_id      int           NULL,
    nombre_usuario  nvarchar(50)  NULL,
    motivo          nvarchar(60)  NOT NULL
);
GO

CREATE OR ALTER PROCEDURE dbo.usp_cargar_usuarios
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @log_id int, @leidas int, @insertadas int, @rechazadas int;

    -- 1. Inicio
    INSERT INTO dbo.log_cargas (proceso, inicio, estado)
    VALUES (N'usp_cargar_usuarios', SYSDATETIME(), N'En curso');

    SET @log_id = SCOPE_IDENTITY();

    BEGIN TRY
        SET @leidas = (SELECT COUNT(*) FROM dbo.stg_usuarios_2309);

        -- 2. Limpieza del lote en una temporal
        DROP TABLE IF EXISTS #altas;

        SELECT DISTINCT
               s.usuario_id, s.nombre_usuario, s.email, s.pais,
               CASE WHEN s.plan_suscripcion = N'Family' THEN N'Familiar'
                    ELSE s.plan_suscripcion END AS plan_suscripcion,
               s.fecha_alta
        INTO #altas
        FROM dbo.stg_usuarios_2309 AS s
        WHERE NOT EXISTS (SELECT 1 FROM dbo.usuarios AS u WHERE u.usuario_id = s.usuario_id);

        -- 3. Rechazos y carga, como una sola operación
        BEGIN TRAN;

            INSERT INTO dbo.rechazos_altas (log_id, usuario_id, nombre_usuario, motivo)
            SELECT @log_id, usuario_id, nombre_usuario,
                   CASE WHEN email IS NULL THEN N'Email vacío'
                        ELSE N'Plan no reconocido' END
            FROM #altas
            WHERE email IS NULL
               OR plan_suscripcion NOT IN (N'Free', N'Premium', N'Familiar');

            SET @rechazadas = @@ROWCOUNT;

            INSERT INTO dbo.usuarios (usuario_id, nombre_usuario, email, pais, plan_suscripcion, fecha_alta)
            SELECT usuario_id, nombre_usuario, email, pais, plan_suscripcion, fecha_alta
            FROM #altas
            WHERE email IS NOT NULL
              AND plan_suscripcion IN (N'Free', N'Premium', N'Familiar');

            SET @insertadas = @@ROWCOUNT;

        COMMIT;

        -- 4. Final
        UPDATE dbo.log_cargas
        SET fin = SYSDATETIME(), filas_leidas = @leidas, filas_insertadas = @insertadas,
            filas_rechazadas = @rechazadas, estado = N'OK'
        WHERE log_id = @log_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;

        UPDATE dbo.log_cargas
        SET fin = SYSDATETIME(), estado = N'Error', mensaje_error = ERROR_MESSAGE()
        WHERE log_id = @log_id;

        THROW;
    END CATCH;
END;
GO

EXEC dbo.usp_cargar_usuarios;
GO
EXEC dbo.usp_cargar_usuarios;
GO

SELECT proceso, filas_leidas, filas_insertadas, filas_rechazadas, estado
FROM (SELECT TOP (2) *
      FROM dbo.log_cargas
      WHERE proceso = N'usp_cargar_usuarios'
      ORDER BY log_id DESC) AS ultimas
ORDER BY log_id;

SELECT usuario_id, nombre_usuario, motivo
FROM dbo.rechazos_altas
WHERE log_id = (SELECT MIN(log_id)
                FROM (SELECT TOP (2) log_id
                      FROM dbo.log_cargas
                      WHERE proceso = N'usp_cargar_usuarios'
                      ORDER BY log_id DESC) AS ultimas)
ORDER BY usuario_id;

SELECT COUNT(*) AS usuarios FROM dbo.usuarios;
GO

DELETE FROM dbo.usuarios WHERE usuario_id > 10;
GO
