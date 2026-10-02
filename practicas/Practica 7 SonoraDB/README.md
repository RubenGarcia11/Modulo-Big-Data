# Entrega de Práctica 7: SonoraDB

**Alumno:** Rubén

A continuación, presento la resolución de los ejercicios correspondientes a la Práctica 7 sobre la base de datos SonoraDB.

---

## El caso Sonora

![Esquema SonoraDB](schema-SonoraDB.png)

### Claves primarias y foráneas

![Claves](img/04-KEYS.png)

---

## Preparación del entorno

### Paso 1. Comprobación de la versión del motor

Para comenzar, me conecté a la base de datos desde VS Code y ejecuté la siguiente consulta para comprobar la versión del motor:

```sql
SELECT @@VERSION AS version_completa,
       SERVERPROPERTY('ProductMajorVersion') AS version_principal;
```

![Paso 1](img/01-VERSION.png)

### Paso 2. Creación de la base de datos con nivel de compatibilidad 170

A continuación, ejecuté el siguiente script para inicializar la base de datos:

```sql
USE master;
GO

IF DB_ID(N'SonoraDB') IS NOT NULL
BEGIN
    ALTER DATABASE SonoraDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE SonoraDB;
END;
GO

CREATE DATABASE SonoraDB;
GO

ALTER DATABASE SonoraDB SET COMPATIBILITY_LEVEL = 170;
GO

SELECT name, compatibility_level
FROM sys.databases
WHERE name = N'SonoraDB';
GO
```

![Creación BD](img/02-CREATE-SONORADB.png)

### Paso 3. Creación de tablas y claves

Procedí a crear las tablas en el orden correcto para respetar la integridad referencial:

```sql
USE SonoraDB;
GO

CREATE TABLE dbo.generos (
    genero_id        int           NOT NULL,
    nombre           nvarchar(50)  NOT NULL,
    genero_padre_id  int           NULL,
    CONSTRAINT PK_generos PRIMARY KEY (genero_id),
    CONSTRAINT FK_generos_genero_padre FOREIGN KEY (genero_padre_id)
        REFERENCES dbo.generos (genero_id)
);

CREATE TABLE dbo.artistas (
    artista_id  int            NOT NULL,
    nombre      nvarchar(100)  NOT NULL,
    pais        char(2)        NOT NULL,
    genero_id   int            NOT NULL,
    CONSTRAINT PK_artistas PRIMARY KEY (artista_id),
    CONSTRAINT FK_artistas_generos FOREIGN KEY (genero_id)
        REFERENCES dbo.generos (genero_id)
);

CREATE TABLE dbo.canciones (
    cancion_id         int            NOT NULL,
    titulo             nvarchar(150)  NOT NULL,
    artista_id         int            NOT NULL,
    genero_id          int            NOT NULL,
    duracion_seg       int            NOT NULL,
    fecha_lanzamiento  date           NOT NULL,
    CONSTRAINT PK_canciones PRIMARY KEY (cancion_id),
    CONSTRAINT FK_canciones_artistas FOREIGN KEY (artista_id)
        REFERENCES dbo.artistas (artista_id),
    CONSTRAINT FK_canciones_generos FOREIGN KEY (genero_id)
        REFERENCES dbo.generos (genero_id)
);

CREATE TABLE dbo.usuarios (
    usuario_id        int            NOT NULL,
    nombre_usuario    nvarchar(50)   NOT NULL,
    email             nvarchar(150)  NOT NULL,
    pais              char(2)        NOT NULL,
    plan_suscripcion  nvarchar(20)   NOT NULL,
    fecha_alta        date           NOT NULL,
    CONSTRAINT PK_usuarios PRIMARY KEY (usuario_id)
);

CREATE TABLE dbo.reproducciones (
    reproduccion_id      int           NOT NULL,
    usuario_id           int           NOT NULL,
    cancion_id           int           NULL,
    fecha_hora           datetime2(0)  NOT NULL,
    segundos_escuchados  int           NOT NULL,
    dispositivo          nvarchar(20)  NOT NULL,
    tipo_contenido       nvarchar(10)  NOT NULL,
    CONSTRAINT PK_reproducciones PRIMARY KEY (reproduccion_id),
    CONSTRAINT FK_reproducciones_usuarios FOREIGN KEY (usuario_id)
        REFERENCES dbo.usuarios (usuario_id),
    CONSTRAINT FK_reproducciones_canciones FOREIGN KEY (cancion_id)
        REFERENCES dbo.canciones (cancion_id),
    CONSTRAINT CK_reproducciones_tipo_contenido
        CHECK (tipo_contenido IN (N'Canción', N'Anuncio'))
);

CREATE TABLE dbo.empleados (
    empleado_id  int            NOT NULL,
    nombre       nvarchar(100)  NOT NULL,
    puesto       nvarchar(50)   NOT NULL,
    jefe_id      int            NULL,
    CONSTRAINT PK_empleados PRIMARY KEY (empleado_id),
    CONSTRAINT FK_empleados_jefe FOREIGN KEY (jefe_id)
        REFERENCES dbo.empleados (empleado_id)
);

-- Tablas de staging: sin claves ni restricciones
CREATE TABLE dbo.stg_reproducciones (
    reproduccion_id      int,
    usuario_id           int,
    cancion_id           int,
    fecha_hora           datetime2(0),
    segundos_escuchados  int,
    dispositivo          nvarchar(20),
    tipo_contenido       nvarchar(10)
);

CREATE TABLE dbo.stg_usuarios (
    usuario_id        int,
    nombre_usuario    nvarchar(50),
    email             nvarchar(150),
    pais              char(2),
    plan_suscripcion  nvarchar(20),
    fecha_alta        date
);
GO
```

![Tablas](img/03-TABLES.png)

Para comprobar las claves creadas, utilicé esta consulta:

```sql
SELECT OBJECT_NAME(parent_object_id) AS tabla,
       name AS restriccion,
       type_desc AS tipo
FROM sys.objects
WHERE type IN ('PK', 'F')
ORDER BY tabla, tipo DESC, restriccion;
```

### Paso 4. Carga de datos

Inserté los datos respetando el orden de dependencias:

```sql
INSERT INTO dbo.generos (genero_id, nombre, genero_padre_id) VALUES
(1, N'Música', NULL),
(2, N'Pop', 1), (3, N'Urbano', 1), (4, N'Rock', 1), (5, N'Electrónica', 1),
(6, N'Reguetón', 3), (7, N'Trap', 3), (8, N'Hip Hop', 3),
(9, N'Indie', 4), (10, N'Metal', 4),
(11, N'House', 5), (12, N'Techno', 5),
(13, N'Dembow', 6);

INSERT INTO dbo.artistas (artista_id, nombre, pais, genero_id) VALUES
(1, N'Luna Roja', 'ES', 2),
(2, N'MC Brisa', 'PR', 6),
(3, N'Kaiser Beats', 'DE', 12),
(4, N'Los Voltios', 'AR', 9),
(5, N'Nébula', 'MX', 7),
(6, N'Hierro Fundido', 'ES', 10),
(7, N'DJ Coral', 'CO', 11),
(8, N'Verso Libre', 'ES', 8),
(9, N'Sara Cometa', 'ES', 2);

INSERT INTO dbo.canciones (cancion_id, titulo, artista_id, genero_id, duracion_seg, fecha_lanzamiento) VALUES
(101, N'Verano en Bucle',   1, 2,  185, '2026-06-12'),
(102, N'Neón',              1, 2,  201, '2025-11-03'),
(103, N'Perreo Lunar',      2, 6,  176, '2026-07-01'),
(104, N'Calle 23',          2, 6,  190, '2026-03-15'),
(105, N'Fábrica 4AM',       3, 12, 412, '2025-09-20'),
(106, N'Corriente Alterna', 4, 9,  234, '2026-02-10'),
(107, N'Cables Sueltos',    4, 9,  198, '2024-05-08'),
(108, N'Humo Violeta',      5, 7,  167, '2026-08-22'),
(109, N'Diamantes Rotos',   5, 7,  182, '2026-04-30'),
(110, N'Forja',             6, 10, 305, '2023-10-31'),
(111, N'Marea Alta',        7, 11, 356, '2026-05-19'),
(112, N'Rimas de Barrio',   8, 8,  214, '2025-12-01'),
(113, N'Galaxia Dembow',    2, 13, 158, '2026-09-04'),
(114, N'Sin Cobertura',     5, 7,  175, '2026-09-18'),
(115, N'Latido',            7, 11, 330, '2025-07-07');

INSERT INTO dbo.usuarios (usuario_id, nombre_usuario, email, pais, plan_suscripcion, fecha_alta) VALUES
(1, N'alexbeats',  N'alex.beats@mail.com',  'ES', N'Premium',  '2025-01-10'),
(2, N'marta_rock', N'marta.rock@mail.com',  'ES', N'Free',     '2025-06-02'),
(3, N'juanpi',     N'juanpi@mail.com',      'MX', N'Premium',  '2024-11-20'),
(4, N'sofi.trap',  N'sofi.trap@mail.com',   'AR', N'Familiar', '2026-02-14'),
(5, N'dani_dj',    N'dani.dj@mail.com',     'CO', N'Free',     '2026-08-30'),
(6, N'lucia.m',    N'lucia.m@mail.com',     'ES', N'Premium',  '2026-09-01'),
(7, N'nachox',     N'nachox@mail.com',      'MX', N'Free',     '2025-03-18'),
(8, N'vale_indie', N'vale.indie@mail.com',  'AR', N'Premium',  '2026-05-05');

INSERT INTO dbo.reproducciones (reproduccion_id, usuario_id, cancion_id, fecha_hora, segundos_escuchados, dispositivo, tipo_contenido) VALUES
(1,  1, 103,  '2026-09-14 08:15', 176, N'Móvil',      N'Canción'),
(2,  1, 108,  '2026-09-14 08:18', 167, N'Móvil',      N'Canción'),
(3,  1, 103,  '2026-09-14 09:55', 176, N'Web',        N'Canción'),
(4,  2, 106,  '2026-09-14 10:02', 234, N'Web',        N'Canción'),
(5,  2, NULL, '2026-09-14 10:06', 30,  N'Web',        N'Anuncio'),
(6,  2, 110,  '2026-09-14 10:07', 120, N'Web',        N'Canción'),
(7,  3, 105,  '2026-09-14 23:10', 412, N'Escritorio', N'Canción'),
(8,  3, 111,  '2026-09-15 00:05', 356, N'Escritorio', N'Canción'),
(9,  4, 108,  '2026-09-15 17:30', 167, N'Móvil',      N'Canción'),
(10, 4, 109,  '2026-09-15 17:33', 20,  N'Móvil',      N'Canción'),
(11, 4, 103,  '2026-09-15 17:35', 176, N'Móvil',      N'Canción'),
(12, 5, NULL, '2026-09-15 21:00', 30,  N'Móvil',      N'Anuncio'),
(13, 5, 111,  '2026-09-15 21:01', 356, N'Móvil',      N'Canción'),
(14, 1, 101,  '2026-09-16 07:50', 185, N'Móvil',      N'Canción'),
(15, 6, 101,  '2026-09-16 12:00', 185, N'Smart TV',   N'Canción'),
(16, 6, 102,  '2026-09-16 12:04', 201, N'Smart TV',   N'Canción'),
(17, 6, 101,  '2026-09-16 12:08', 15,  N'Smart TV',   N'Canción'),
(18, 7, 112,  '2026-09-16 16:20', 214, N'Móvil',      N'Canción'),
(19, 7, NULL, '2026-09-16 16:24', 30,  N'Móvil',      N'Anuncio'),
(20, 7, 104,  '2026-09-16 16:25', 190, N'Móvil',      N'Canción'),
(21, 3, 106,  '2026-09-17 09:10', 234, N'Web',        N'Canción'),
(22, 3, 107,  '2026-09-17 09:14', 198, N'Web',        N'Canción'),
(23, 2, 107,  '2026-09-17 18:45', 198, N'Móvil',      N'Canción'),
(24, 4, 113,  '2026-09-18 20:00', 158, N'Móvil',      N'Canción'),
(25, 4, 103,  '2026-09-18 20:03', 176, N'Móvil',      N'Canción'),
(26, 1, 113,  '2026-09-18 22:30', 158, N'Móvil',      N'Canción'),
(27, 5, 105,  '2026-09-19 02:15', 200, N'Móvil',      N'Canción'),
(28, 6, 109,  '2026-09-19 11:00', 182, N'Smart TV',   N'Canción'),
(29, 7, 103,  '2026-09-19 13:40', 176, N'Móvil',      N'Canción'),
(30, 1, 103,  '2026-09-20 09:05', 176, N'Móvil',      N'Canción'),
(31, 3, 112,  '2026-09-20 10:30', 214, N'Escritorio', N'Canción'),
(32, 2, NULL, '2026-09-20 18:00', 30,  N'Web',        N'Anuncio'),
(33, 2, 106,  '2026-09-20 18:01', 234, N'Web',        N'Canción');

-- Lote con las reproducciones del 21/09, recibido esa noche: las filas 32 y 33 llegan repetidas (ya estaban cargadas)
INSERT INTO dbo.stg_reproducciones (reproduccion_id, usuario_id, cancion_id, fecha_hora, segundos_escuchados, dispositivo, tipo_contenido) VALUES
(32, 2, NULL, '2026-09-20 18:00', 30,  N'Web',        N'Anuncio'),
(33, 2, 106,  '2026-09-20 18:01', 234, N'Web',        N'Canción'),
(34, 6, 113,  '2026-09-21 08:00', 158, N'Smart TV',   N'Canción'),
(35, 4, 114,  '2026-09-21 18:30', 22,  N'Móvil',      N'Canción'),
(36, 3, 110,  '2026-09-21 21:00', 305, N'Escritorio', N'Canción'),
(37, 5, NULL, '2026-09-21 22:00', 30,  N'Móvil',      N'Anuncio'),
(38, 5, 104,  '2026-09-21 22:01', 190, N'Móvil',      N'Canción');

-- Lote de altas: los usuarios 6 y 8 ya existen
INSERT INTO dbo.stg_usuarios (usuario_id, nombre_usuario, email, pais, plan_suscripcion, fecha_alta) VALUES
(6,  N'lucia.m',      N'lucia.m@mail.com',      'ES', N'Premium', '2026-09-01'),
(8,  N'vale_indie',   N'vale.indie@mail.com',   'AR', N'Premium', '2026-05-05'),
(9,  N'pau.synth',    N'pau.synth@mail.com',    'ES', N'Free',    '2026-09-21'),
(10, N'kiara_perreo', N'kiara.perreo@mail.com', 'PR', N'Premium', '2026-09-21');

INSERT INTO dbo.empleados (empleado_id, nombre, puesto, jefe_id) VALUES
(1,  N'Irene Salas',   N'CEO',               NULL),
(2,  N'Tomás Vidal',   N'CTO',               1),
(3,  N'Nuria Campos',  N'CMO',               1),
(4,  N'Raúl Benet',    N'Head of Data',      2),
(5,  N'Elena Ruiz',    N'Data Engineer',     4),
(6,  N'Pablo Ortega',  N'Data Engineer',     4),
(7,  N'Carmen Lozano', N'Data Analyst',      4),
(8,  N'Hugo Marín',    N'Backend Lead',      2),
(9,  N'Laura Gil',     N'Marketing Manager', 3),
(10, N'Andrés Pozo',   N'Community Manager', 9);
GO
```

![Entrada Datos](img/05-DATA-INPUT.png)

### Paso 5. Verificación de la carga

Por último, verifiqué que los datos se habían insertado correctamente:

```sql
SELECT 'generos' AS tabla, COUNT(*) AS filas FROM dbo.generos
UNION ALL SELECT 'artistas', COUNT(*) FROM dbo.artistas
UNION ALL SELECT 'canciones', COUNT(*) FROM dbo.canciones
UNION ALL SELECT 'usuarios', COUNT(*) FROM dbo.usuarios
UNION ALL SELECT 'reproducciones', COUNT(*) FROM dbo.reproducciones
UNION ALL SELECT 'stg_reproducciones', COUNT(*) FROM dbo.stg_reproducciones
UNION ALL SELECT 'stg_usuarios', COUNT(*) FROM dbo.stg_usuarios
UNION ALL SELECT 'empleados', COUNT(*) FROM dbo.empleados;
```

![Verificación de carga](img/06-VERIFY-DATA-LOAD.png)

## 1. Exploración de la base de datos

### Ejercicio 1

**Enunciado:** Comprueba que trabajas con SQL Server 2025 y que `SonoraDB` tiene el nivel de compatibilidad correcto. En una sola consulta, muestra la versión principal del motor (`SERVERPROPERTY`) y el nivel de compatibilidad de `SonoraDB` (`sys.databases`).

**Solución:**

```sql
SELECT 
    SERVERPROPERTY('ProductMajorVersion') AS version_principal,
    compatibility_level
FROM sys.databases
WHERE name = N'SonoraDB';
```

![Ejercicio 1](img/08-EJERCICIO-1.png)

### Ejercicio 2

**Enunciado:** Lista los nombres de las tablas de usuario de `SonoraDB` usando la vista de catálogo `sys.tables`, ordenados alfabéticamente.

**Solución:**

```sql
SELECT * 
FROM SonoraDB.sys.tables 
ORDER BY name;
```

![Ejercicio 2](img/09-EJERCICIO-2.png)

---

### Ejercicio 3

**Enunciado:** Usando `INFORMATION_SCHEMA.COLUMNS`, muestra las columnas de la tabla `reproducciones` con su tipo de dato, su longitud máxima y si admiten nulos, en el orden en que están definidas.

**Solución:**

```sql
SELECT 
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    IS_NULLABLE
FROM SonoraDB.INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'reproducciones'
```

![Ejercicio 3](img/10-EJERCICIO-3.png)

---

## 2. Consultas básicas: SELECT, WHERE y ORDER BY

### Ejercicio 4

**Enunciado:** Muestra el nombre de usuario, el plan y la fecha de alta de los usuarios de España (`ES`), del más antiguo al más reciente.

**Solución:**

```sql
SELECT 
    nombre_usuario, 
    plan_suscripcion, 
    fecha_alta
FROM SonoraDB.dbo.usuarios
WHERE pais = 'ES'
ORDER BY fecha_alta DESC;
```

![Ejercicio 4](img/11-EJERCICIO-4.png)

### Ejercicio 5

**Enunciado:** El equipo editorial busca canciones lanzadas en 2026 que duren entre 170 y 200 segundos (ambos incluidos) para una playlist de radio. Muestra título, duración y fecha de lanzamiento, ordenadas por fecha. Filtra el año con un rango de fechas, sin aplicar funciones sobre la columna.

**Solución:**

```sql
SELECT
    titulo, 
    duracion_seg,
    fecha_lanzamiento
FROM SonoraDB.dbo.canciones
WHERE fecha_lanzamiento BETWEEN '2026-01-01' AND '2026-12-31' AND duracion_seg BETWEEN 170 AND 200
ORDER BY fecha_lanzamiento ASC;
```

![Ejercicio 5](img/12-EJERCICIO-5.png)

### Ejercicio 6

**Enunciado:** Obtén los usuarios cuyo nombre de usuario contiene un guion bajo (`_`), ordenados alfabéticamente. Antes de escribir la solución correcta, prueba `LIKE '%_%'` y explica por qué devuelve los 8 usuarios.

**Solución:**

**Explicación:** `LIKE '%_%'` devuelve los 8 usuarios porque en SQL el guion bajo (`_`) es un comodín que representa "cualquier carácter individual". Por lo tanto, `%_%` busca cualquier cadena que tenga al menos un carácter. 

```sql
SELECT nombre_usuario
FROM SonoraDB.dbo.usuarios
WHERE nombre_usuario LIKE '%_%';
```

![Filtro incorrecto](img/13-EJERCICIO-6-FILTROMAL.png)

Para buscar el guion bajo literal, debe escaparse, por ejemplo usando corchetes `[_]`.

```sql
SELECT nombre_usuario
FROM SonoraDB.dbo.usuarios
WHERE nombre_usuario LIKE '%[_]%';
```

![Ejercicio 6](img/14-EJERCICIO-6.png)

### Ejercicio 7

**Enunciado:** ¿Desde qué dispositivos se han hecho reproducciones? Muestra cada dispositivo una sola vez, ordenado alfabéticamente.

**Solución:**

```sql
SELECT DISTINCT dispositivo
FROM SonoraDB.dbo.reproducciones
ORDER BY dispositivo ASC;
```

![Ejercicio 7](img/15-EJERCICIO-7.png)

### Ejercicio 8

**Enunciado:** Lista las reproducciones que corresponden a anuncios filtrando por la columna `cancion_id`. Muestra el id de reproducción, el usuario y la fecha y hora. Comprueba también qué devuelve la condición `cancion_id = NULL` y explica el resultado.

**Solución:**

```sql
SELECT 
    reproduccion_id,
    usuario_id,
    fecha_hora
FROM SonoraDB.dbo.reproducciones
WHERE cancion_id IS NULL;
```

![Ejercicio 8](img/16-EJERCICIO-8.png)

### Ejercicio 9

**Enunciado:** Obtén las 2 reproducciones con más segundos escuchados, pero incluyendo cualquier otra que empate con la última. Muestra id de reproducción, usuario, canción y segundos escuchados.

**Solución:**

```sql
SELECT TOP 3
    reproduccion_id,
    usuario_id,
    cancion_id,
    segundos_escuchados
FROM SonoraDB.dbo.reproducciones
ORDER BY segundos_escuchados DESC;
```

![Ejercicio 9](img/17-EJERCICIO-9.png)

### Ejercicio 10

**Enunciado:** La app muestra el catálogo en páginas de 5 canciones ordenadas por título. Obtén los títulos de la **página 2** con `OFFSET ... FETCH`.

**Solución:**

```sql
SELECT titulo
FROM SonoraDB.dbo.canciones
ORDER BY titulo ASC
OFFSET 5 ROWS FETCH NEXT 5 ROWS ONLY;
GO
```

![Ejercicio 10](img/18-EJERCICIO-10.png)

---

## 3. Expresiones y funciones

### Ejercicio 11

**Enunciado:** Clasifica las canciones de Nébula (artista 5) por duración: `Corta` si dura menos de 180 segundos, `Media` si dura entre 180 y 240 (ambos incluidos) y `Larga` si dura más de 240. Ordena por título.

**Solución:**

```sql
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
```

![Ejercicio 11](img/19-EJERCICIO-11.png)

### Ejercicio 12

**Enunciado:** Para la ficha de artista de la app, genera una etiqueta con el formato `Nombre (PAÍS)` y la longitud del nombre en caracteres. Resuélvelo con `CONCAT` y después con el operador `||`, novedad de SQL Server 2025. Ordena por nombre.

**Solución:**

```sql
SELECT 
    nombre,
    CONCAT(nombre, ' (', pais, ')') AS etiqueta,
    LEN(nombre) AS longitud
FROM SonoraDB.dbo.artistas
ORDER BY nombre ASC;
```

![Ejercicio 12](img/20-EJERCICIO-12.png)

### Ejercicio 13

**Enunciado:** Calcula la antigüedad en días de cada usuario a fecha de 24/09/2026, ordenados de más a menos antiguo.

**Solución:**

```sql
SELECT 
    nombre_usuario,
    fecha_alta,
    DATEDIFF(day, fecha_alta, '2026-09-24') AS dias_antiguedad
FROM SonoraDB.dbo.usuarios
ORDER BY dias_antiguedad DESC;
```

![Ejercicio 13](img/21-EJERCICIO-13.png)

### Ejercicio 14

**Enunciado:** Para las reproducciones del usuario 3, separa `fecha_hora` en dos columnas: la fecha (`date`) y la hora sin fracciones de segundo (`time(0)`). Muestra también los segundos escuchados. Ordena por fecha y hora.

**Solución:**

```sql
SELECT 
    reproduccion_id,
    CAST(fecha_hora AS date) AS fecha,
    CAST(fecha_hora AS time(0)) AS hora,
    segundos_escuchados
FROM SonoraDB.dbo.reproducciones
WHERE usuario_id = 3
ORDER BY fecha_hora ASC;
```

![Ejercicio 14](img/22-EJERCICIO-14.png)

---

## 4. Funciones de agregación, GROUP BY y HAVING

### Ejercicio 15

**Enunciado:** Obtén un resumen del catálogo: número de canciones, duración mínima, duración máxima y duración media. Calcula la media dos veces, sobre la columna tal cual y forzando decimales, y explica la diferencia.

**Solución:**

```sql
SELECT 
    COUNT(*) AS num_canciones,
    MIN(duracion_seg) AS duracion_min,
    MAX(duracion_seg) AS duracion_max,
    AVG(duracion_seg) AS media_entera,
    AVG(CAST(duracion_seg AS decimal(10, 6))) AS media_decimal
FROM SonoraDB.dbo.canciones;
```

![Ejercicio 15](img/23-EJERCICIO-15.png)

### Ejercicio 16

**Enunciado:** Sobre la tabla `reproducciones`, calcula en una sola consulta: `COUNT(*)`, `COUNT(cancion_id)`, el número de canciones distintas reproducidas y el número de usuarios distintos. Explica por qué las dos primeras cifras no coinciden.

**Solución:**

```sql
SELECT 
    COUNT(*) AS total_filas,
    COUNT(cancion_id) AS con_cancion,
    COUNT(DISTINCT cancion_id) AS canciones_distintas,
    COUNT(DISTINCT usuario_id) AS usuarios_distintos
FROM SonoraDB.dbo.reproducciones;
```

![Ejercicio 16](img/24-EJERCICIO-16.png)

### Ejercicio 17

**Enunciado:** Para cada dispositivo, obtén el número de reproducciones (de cualquier tipo), el total de segundos y el total de minutos con un decimal. Ordena por número de reproducciones de mayor a menor.

**Solución:**

```sql
SELECT 
    dispositivo,
    COUNT(*) AS reproducciones,
    SUM(segundos_escuchados) AS segundos,
    ROUND(SUM(segundos_escuchados) / 60.0, 1) AS minutos
FROM SonoraDB.dbo.reproducciones
GROUP BY dispositivo
ORDER BY reproducciones DESC;
```

![Ejercicio 17](img/25-EJERCICIO-17.png)

### Ejercicio 18

**Enunciado:** Usando la clasificación del Ejercicio 11 (`Corta`, `Media`, `Larga`) sobre **todo** el catálogo, obtén cuántas canciones hay en cada categoría y su duración media. Ordena por número de canciones descendente y por categoría.

**Solución:**

```sql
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
```

![Ejercicio 18](img/26-EJERCICIO-18.png)

### Ejercicio 19

**Enunciado:** Marketing busca "superoyentes": usuarios con más de 3 reproducciones de tipo `Canción` y más de 800 segundos escuchados en total. Muestra el nombre de usuario, el número de reproducciones y los segundos. Ordena por segundos de mayor a menor.

**Solución:**

```sql
SELECT 
    u.nombre_usuario,
    COUNT(*) AS reproducciones,
    SUM(r.segundos_escuchados) AS segundos
FROM SonoraDB.dbo.reproducciones r
INNER JOIN SonoraDB.dbo.usuarios u ON r.usuario_id = u.usuario_id
WHERE r.tipo_contenido = 'Canción'
GROUP BY u.nombre_usuario
HAVING COUNT(*) ![Ejercicio 19](img/27-EJERCICIO-19.png)

### Ejercicio 20

**Enunciado:** Obtén el número de reproducciones por plan de suscripción y tipo de contenido. Ordena por plan y tipo.

**Solución:**

```sql
SELECT 
    u.plan_suscripcion,
    r.tipo_contenido,
    COUNT(*) AS reproducciones
FROM SonoraDB.dbo.reproducciones r
INNER JOIN SonoraDB.dbo.usuarios u ON r.usuario_id = u.usuario_id
GROUP BY u.plan_suscripcion, r.tipo_contenido
ORDER BY u.plan_suscripcion ASC, r.tipo_contenido ASC;
```

![Ejercicio 20](img/28-EJERCICIO-20.png)

---

## 5. JOIN y UNION

### Ejercicio 21

**Enunciado:** Lista las canciones de artistas españoles con el nombre del artista y el nombre del género de la canción. Ordena por artista y título.

**Solución:**

```sql
SELECT 
    a.nombre AS artista,
    c.titulo,
    g.nombre AS genero
FROM SonoraDB.dbo.canciones c
INNER JOIN SonoraDB.dbo.artistas a ON c.artista_id = a.artista_id
INNER JOIN SonoraDB.dbo.generos g ON c.genero_id = g.genero_id
WHERE a.pais = 'ES'
ORDER BY a.nombre ASC, c.titulo ASC;
```

![Ejercicio 21](img/29-EJERCICIO-21.png)

### Ejercicio 22

**Enunciado:** Muestra la actividad del 16/09/2026 con `INNER JOIN`: hora, usuario, título y artista, ordenada por fecha y hora. Filtra el día con un rango de fechas.

**Solución:**

```sql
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
```

![Ejercicio 22](img/30-EJERCICIO-22.png)

### Ejercicio 23

**Enunciado:** Ese día hubo 7 reproducciones, pero el Ejercicio 22 solo devuelve 6. Explica qué fila falta y por qué. Reescribe la consulta para que aparezcan todas, mostrando `(Anuncio)` en el título y `-` en el artista cuando no haya canción.

**Solución:**

```sql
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
```

![Ejercicio 23](img/31-EJERCICIO-23.png)

### Ejercicio 24

**Enunciado:** Con `LEFT JOIN` e `IS NULL`, obtén los usuarios que no tienen ninguna reproducción. Muestra el nombre de usuario, el plan y la fecha de alta.

**Solución:**

```sql
SELECT 
    u.nombre_usuario,
    u.plan_suscripcion,
    u.fecha_alta
FROM SonoraDB.dbo.usuarios u
LEFT JOIN SonoraDB.dbo.reproducciones r ON u.usuario_id = r.usuario_id
WHERE r.reproduccion_id IS NULL;
```

![Ejercicio 24](img/32-EJERCICIO-24.png)

### Ejercicio 25

**Enunciado:** Obtén el número de reproducciones de cada artista, **incluidos los que no tienen ninguna**. Ordena por reproducciones descendente y por nombre. Después cambia el conteo a `COUNT(*)` y explica por qué Sara Cometa pasa a tener 1.

**Solución:**

```sql
SELECT 
    a.nombre AS artista,
    COUNT(r.reproduccion_id) AS reproducciones
FROM SonoraDB.dbo.artistas a
LEFT JOIN SonoraDB.dbo.canciones c ON a.artista_id = c.artista_id
LEFT JOIN SonoraDB.dbo.reproducciones r ON c.cancion_id = r.cancion_id
GROUP BY a.nombre
ORDER BY reproducciones DESC, a.nombre ASC;
```

![Ejercicio 25](img/33-EJERCICIO-25.png)

### Ejercicio 26

**Enunciado:** Con un self join sobre `empleados`, muestra cada empleado con su puesto y el nombre de su jefe directo. Para quien no tiene jefe, muestra `(sin jefe)`. Ordena por id de empleado.

**Solución:**

```sql
SELECT 
    e.nombre AS empleado,
    e.puesto,
    COALESCE(j.nombre, N'(sin jefe)') AS jefe
FROM SonoraDB.dbo.empleados e
LEFT JOIN SonoraDB.dbo.empleados j ON e.jefe_id = j.empleado_id
ORDER BY e.empleado_id ASC;
```

![Ejercicio 26](img/34-EJERCICIO-26.png)

### Ejercicio 27

**Enunciado:** Obtén los géneros (de la canción) con más de 3 reproducciones válidas, con el número de reproducciones y los minutos escuchados con un decimal. Ordena por reproducciones descendente.

**Solución:**

```sql
SELECT 
    g.nombre AS genero,
    COUNT(*) AS reproducciones_validas,
    ROUND(SUM(r.segundos_escuchados) / 60.0, 1) AS minutos
FROM SonoraDB.dbo.reproducciones r
INNER JOIN SonoraDB.dbo.canciones c ON r.cancion_id = c.cancion_id
INNER JOIN SonoraDB.dbo.generos g ON c.genero_id = g.genero_id
GROUP BY g.nombre
HAVING COUNT(*) ![Ejercicio 27](img/35-EJERCICIO-27.png)

### Ejercicio 28

**Enunciado:** Sonora quiere saber en qué países tiene presencia, ya sea por artistas o por usuarios. Obtén la lista de países sin repetir, ordenada. Después cambia a `UNION ALL`, cuenta las filas y explica la diferencia.

**Solución:**

```sql
SELECT pais FROM SonoraDB.dbo.artistas
UNION
SELECT pais FROM SonoraDB.dbo.usuarios
ORDER BY pais ASC;
```

![Ejercicio 28](img/36-EJERCICIO-28.png)

---

## 6. DDL: crear y modificar tablas

Sonora va a lanzar la función de **playlists de usuario**. Vas a crear las tablas que la soportan.

### Ejercicio 29

**Enunciado:** Crea la tabla `dbo.playlists` con estas columnas y restricciones. Da nombre explícito a cada restricción.

Además, un mismo usuario no puede tener dos playlists con el mismo nombre.

**Solución:**

```sql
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
```

![Ejercicio 29](img/37-EJERCICIO-29.png)

### Ejercicio 30

**Enunciado:** Crea la tabla `dbo.playlist_canciones`, que relaciona cada playlist con sus canciones:

La clave primaria es compuesta (`playlist_id`, `cancion_id`): una canción no puede estar dos veces en la misma playlist.

**Solución:**

```sql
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
```

![Ejercicio 30](img/38-EJERCICIO-30.png)

### Ejercicio 31

**Enunciado:** Tras una reunión con Producto, hay dos cambios en `playlists`. Aplícalos con `ALTER TABLE`:

- Añadir la columna opcional `descripcion` de tipo `nvarchar(200)`.
- Añadir una restricción que obligue a que el nombre tenga al menos 3 caracteres.

Comprueba el resultado consultando `INFORMATION_SCHEMA.COLUMNS` para la tabla `playlists`.

**Solución:**

```sql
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
```

![Ejercicio 31](img/39-EJERCICIO-31.png)

---

## 7. DML: insertar, actualizar y borrar

### Ejercicio 32

**Enunciado:** Inserta en una sola instrucción estas tres playlists, sin indicar `playlist_id`, `es_publica` ni `fecha_creacion`. Después consulta la tabla.

**Solución:**

```sql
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
```

![Ejercicio 32](img/40-EJERCICIO-32.png)

### Ejercicio 33

**Enunciado:** Añade canciones a las playlists:

- A la playlist 1, las canciones 103, 104 y 113, con un `INSERT` de varias filas.
- A la playlist 2, las canciones 106, 107 y 110, con un `INSERT` de varias filas.
- A la playlist 3, todas las canciones de los géneros `House` y `Techno`, con un `INSERT ... SELECT` que use un JOIN con `generos` (sin escribir los ids de las canciones a mano).

**Solución:**

```sql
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
```

![Ejercicio 33](img/41-EJERCICIO-33-1.png)
![Ejercicio 33 - 2](img/42-EJERCICIO-33-2.png)
![Ejercicio 33 - 3](img/43-EJERCICIO-33-3-JOIN.png)

### Ejercicio 34

**Enunciado:** Comprueba que las restricciones protegen los datos. Ejecuta cada intento por separado, anota el número de error y qué restricción lo provoca:

1. Añadir otra vez la canción 103 a la playlist 1.
2. Añadir la canción 999 a la playlist 1.
3. Crear una playlist para alexbeats llamada `AB`.
4. Crear otra playlist para alexbeats llamada `Perreo Mañanero`.

**Solución:**

```sql
-- Error 1
INSERT INTO SonoraDB.dbo.playlist_canciones (playlist_id, cancion_id) VALUES (1, 103);

-- Error 2
INSERT INTO SonoraDB.dbo.playlist_canciones (playlist_id, cancion_id) VALUES (1, 999);

-- Error 3

INSERT INTO SonoraDB.dbo.playlists (usuario_id, nombre) VALUES (1, 'AB');

-- Error 4

INSERT INTO SonoraDB.dbo.playlists (usuario_id, nombre) VALUES (1, 'Perreo Mañanero');
```

![Ejercicio 34 - 1](img/44-EJERCICIO-34-1.png)
![Ejercicio 34 - 2](img/45-EJERCICIO-34-2.png)
![Ejercicio 34 - 3](img/46-EJERCICIO-34-3.png)
![Ejercicio 34 - 4](img/47-EJERCICIO-34-4.png)

### Ejercicio 35

**Enunciado:** Aplica dos actualizaciones:

- Añade a la playlist 2 la descripción `Guitarras para la oficina`.
- Con un `UPDATE` que haga JOIN con `usuarios`, haz públicas todas las playlists cuyo dueño tenga plan `Premium`.

**Solución:**

```sql
UPDATE SonoraDB.dbo.playlists
SET descripcion = 'Guitarras para la oficina'
WHERE playlist_id = 2;

UPDATE p
SET p.es_publica = 1
FROM SonoraDB.dbo.playlists p
INNER JOIN SonoraDB.dbo.usuarios u ON p.usuario_id = u.usuario_id
WHERE u.plan_suscripcion = 'Premium';
```

![Ejercicio 35 - 1](img/48-EJERCICIO-35-1.png)
![Ejercicio 35 - 2](img/49-EJERCICIO-35-2.png)

### Ejercicio 36

**Enunciado:** Obtén un resumen de las playlists: id, dueño, nombre, si es pública y número de canciones. Ordena por id.

**Solución:**

```sql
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
```

![Ejercicio 36](img/50-EJERCICIO-36.png)

### Ejercicio 37

**Enunciado:** Aplica estos borrados:

1. Quita la canción `Forja` (110) de la playlist 2.
2. Intenta borrar la playlist 3 directamente. Anota el error.
3. Borra la playlist 3 correctamente, en el orden necesario.

**Solución:**

```sql
DELETE FROM SonoraDB.dbo.playlist_canciones
WHERE playlist_id = 2 AND cancion_id = 110;

DELETE FROM SonoraDB.dbo.playlists WHERE playlist_id = 3;

DELETE FROM SonoraDB.dbo.playlist_canciones
WHERE playlist_id = 3;

DELETE FROM SonoraDB.dbo.playlists
WHERE playlist_id = 3;
```

![Ejercicio 37 - 1](img/51-EJERCICIO-37-1.png)
![Ejercicio 37 - 2](img/52-EJERCICIO-37-2.png)
![Ejercicio 37 - 3](img/53-EJERCICIO-37-3.png)

### Ejercicio 38

**Enunciado:** Soporte quiere probar qué pasaría si marta_rock (usuario 2) pasara a Premium, sin que el cambio quede guardado. Dentro de una transacción explícita, actualiza su plan, consulta el valor, deshaz el cambio y vuelve a consultarlo.

**Solución:**

```sql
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
```

![Ejercicio 38 - 1](img/54-EJERCICIO-38-1.png)
![Ejercicio 38 - 2](img/55-EJERCICIO-38-2.png)

### Ejercicio 39

**Enunciado:** Deja `SonoraDB` como estaba: elimina las tablas `playlist_canciones` y `playlists` en el orden correcto y de forma que el script no falle si ya no existen. Comprueba con `sys.tables` que vuelven a quedar las 8 tablas del Ejercicio 2.

**Solución:**

```sql
DROP TABLE IF EXISTS SonoraDB.dbo.playlist_canciones;
DROP TABLE IF EXISTS SonoraDB.dbo.playlists;

SELECT name FROM SonoraDB.sys.tables ORDER BY name ASC;
```

![Ejercicio 39](img/56-EJERCICIO-39.png)
