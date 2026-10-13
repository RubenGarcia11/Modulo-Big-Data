# Práctica 8 · Parte 3: Vistas (`VIEW`)

Resolución de los ejercicios de refuerzo de vistas sobre **SonoraDB** (SQL Server 2025, nivel de compatibilidad 170). Se asume el entorno de la clase (43 reproducciones y 10 usuarios) y las vistas de la teoría ya creadas (`vw_reproducciones_validas`, `vw_reproducciones_detalle`, `vw_kpi_cancion`, `vw_catalogo_canciones`). Una reproducción es **válida** si es de tipo `Canción` y tiene al menos 30 segundos escuchados.

Los scripts ejecutables, con el nombre de cada bloque, están en [ejercicios.sql](ejercicios.sql). Los bloques que modifican datos se ejecutan dentro de `BEGIN TRAN` ... `ROLLBACK`, separados por `GO` y de uno en uno.

---

# Ejercicios de refuerzo

## Ejercicio 1

Vista `vw_anuncios` con las reproducciones de tipo `Anuncio`:


```sql
CREATE OR ALTER VIEW dbo.vw_anuncios
AS
SELECT reproduccion_id, usuario_id, fecha_hora, dispositivo
FROM dbo.reproducciones
WHERE tipo_contenido = 'Anuncio';
GO
```

![ej1-vista](img/01-ej1-vista.png)

Anuncios emitidos por dispositivo y usuarios distintos:


```sql
SELECT dispositivo,
       COUNT(*)                   AS anuncios,
       COUNT(DISTINCT usuario_id) AS usuarios
FROM dbo.vw_anuncios
GROUP BY dispositivo
ORDER BY anuncios DESC, dispositivo;
```

![ej1-consulta](img/02-ej1-consulta.png)

## Ejercicio 2

Vista `vw_usuarios_pago` sin la columna `email`:


```sql
CREATE OR ALTER VIEW dbo.vw_usuarios_pago
AS
SELECT usuario_id, nombre_usuario, pais, plan_suscripcion, fecha_alta
FROM dbo.usuarios
WHERE plan_suscripcion IN ('Premium', 'Familiar');
GO
```

![ej2-vista](img/03-ej2-vista.png)


```sql
SELECT usuario_id, nombre_usuario, pais, plan_suscripcion, fecha_alta
FROM dbo.vw_usuarios_pago
ORDER BY fecha_alta;
```

![ej2-consulta](img/04-ej2-consulta.png)

## Ejercicio 3

Vista `vw_saltos` con las canciones escuchadas menos de 30 segundos:


```sql
CREATE OR ALTER VIEW dbo.vw_saltos
AS
SELECT reproduccion_id, usuario_id, cancion_id, fecha_hora, segundos_escuchados
FROM dbo.reproducciones
WHERE tipo_contenido = 'Canción'
  AND segundos_escuchados < 30;
GO
```

![ej3-vista](img/05-ej3-vista.png)

Consulta uniéndola con `usuarios` y `canciones`:


```sql
SELECT u.nombre_usuario, c.titulo, s.segundos_escuchados, s.fecha_hora
FROM dbo.vw_saltos AS s
JOIN dbo.usuarios  AS u ON u.usuario_id = s.usuario_id
JOIN dbo.canciones AS c ON c.cancion_id = s.cancion_id
ORDER BY s.fecha_hora;
```

![ej3-consulta](img/06-ej3-consulta.png)

## Ejercicio 4

Ficha de catálogo con la duración en segundos y en minutos:


```sql
CREATE OR ALTER VIEW dbo.vw_catalogo_detalle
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
GO
```

![ej4-vista](img/07-ej4-vista.png)

Canciones de artistas españoles:


```sql
SELECT titulo, artista, genero, duracion_seg, duracion_min
FROM dbo.vw_catalogo_detalle
WHERE pais_artista = 'ES'
ORDER BY titulo;
```

![ej4-consulta](img/08-ej4-consulta.png)

**Por qué no aparece Sara Cometa:** la vista parte de `canciones` y une con `artistas` mediante `JOIN` (inner join). Sara Cometa no tiene ninguna canción publicada, así que no hay fila de `canciones` con la que emparejarla y desaparece del resultado. Para incluir a los artistas sin canciones habría que partir de `artistas` y usar `LEFT JOIN` hacia `canciones`.

## Ejercicio 5

La vista del compañero:


```sql
CREATE VIEW dbo.vw_canciones_por_dispositivo
AS
SELECT dispositivo, COUNT(*)
FROM dbo.reproducciones
WHERE tipo_contenido = 'Canción'
GROUP BY dispositivo
ORDER BY COUNT(*) DESC;
GO
```

![ej5-error](img/09-ej5-error.png)

**Los dos problemas:**

1. **`ORDER BY` en una vista** (Msg 1033): una vista representa un conjunto de filas y un conjunto no tiene orden. Solo se permite con `TOP`, `OFFSET` o `FOR XML`, y ni siquiera `TOP (100) PERCENT` garantiza el orden. La vista no ordena; ordena quien la consulta.
2. **Columna sin nombre** (Msg 4511): `COUNT(*)` no tiene alias y toda columna de una vista necesita un nombre.

Vista corregida:


```sql
CREATE OR ALTER VIEW dbo.vw_canciones_por_dispositivo
AS
SELECT dispositivo, COUNT(*) AS reproducciones
FROM dbo.reproducciones
WHERE tipo_contenido = 'Canción'
GROUP BY dispositivo;
GO
```

![ej5-vista](img/10-ej5-vista.png)

Consulta con el orden aplicado fuera de la vista:


```sql
SELECT dispositivo, reproducciones
FROM dbo.vw_canciones_por_dispositivo
ORDER BY reproducciones DESC, dispositivo;
```

![ej5-consulta](img/11-ej5-consulta.png)

## Ejercicio 6

Vista `vw_kpi_usuario` con una fila por usuario, incluidos los inactivos. Se parte de `usuarios` con `LEFT JOIN` hacia `vw_reproducciones_validas`:


```sql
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
GO
```

![ej6-vista](img/12-ej6-vista.png)

a) Usuarios sin ninguna reproducción válida:


```sql
SELECT nombre_usuario, plan_suscripcion, reproducciones_validas, minutos, ultima_reproduccion_valida
FROM dbo.vw_kpi_usuario
WHERE reproducciones_validas = 0
ORDER BY nombre_usuario;
```

![ej6-a](img/13-ej6-a.png)

b) Usuarios de pago ordenados por minutos:


```sql
SELECT nombre_usuario, plan_suscripcion, reproducciones_validas, minutos
FROM dbo.vw_kpi_usuario
WHERE plan_suscripcion IN ('Premium', 'Familiar')
ORDER BY minutos DESC, nombre_usuario;
```

![ej6-b](img/14-ej6-b.png)

## Ejercicio 7

La CTE recursiva del organigrama guardada como vista. La definición empieza directamente con `WITH`. El CEO es el empleado sin jefe (nivel 0):


```sql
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
GO
```

![ej7-vista](img/15-ej7-vista.png)

a) Personas que dependen, directa o indirectamente, de Raúl Benet: su nombre aparece en la ruta de todos sus subordinados, seguido de ` > `, lo que excluye al propio Raúl:


```sql
SELECT nombre, puesto, nivel
FROM dbo.vw_organigrama
WHERE ruta LIKE '%Raúl Benet > %'
ORDER BY nombre;
```

![ej7-a](img/16-ej7-a.png)

b) Empleados por nivel:


```sql
SELECT nivel, COUNT(*) AS empleados
FROM dbo.vw_organigrama
GROUP BY nivel
ORDER BY nivel;
```

![ej7-b](img/17-ej7-b.png)

## Ejercicio 8

Vista de las canciones de 2026 con `WITH CHECK OPTION`:


```sql
CREATE OR ALTER VIEW dbo.vw_canciones_2026
AS
SELECT cancion_id, titulo, artista_id, genero_id, duracion_seg, fecha_lanzamiento
FROM dbo.canciones
WHERE fecha_lanzamiento >= '2026-01-01'
WITH CHECK OPTION;
GO
```

![ej8-vista](img/18-ej8-vista.png)

Se abre la transacción y se ejecutan las cinco sentencias una a una:


```sql
BEGIN TRAN;
GO
```

**a)** Cambia la duración de una canción de 2026. La fila sigue cumpliendo el `WHERE`: `(1 row affected)`.


```sql
UPDATE dbo.vw_canciones_2026 SET duracion_seg = 170 WHERE titulo = 'Humo Violeta';
```

![ej8-a](img/19-ej8-a.png)

**b)** Cambia la fecha a 2025: la fila dejaría de cumplir `fecha_lanzamiento >= '2026-01-01'`, así que `WITH CHECK OPTION` la rechaza con Msg 550.


```sql
UPDATE dbo.vw_canciones_2026 SET fecha_lanzamiento = '2025-12-15' WHERE titulo = 'Humo Violeta';
```

![ej8-b](img/20-ej8-b.png)

**c)** Neón es de antes de 2026, por lo que no pertenece a la vista: el `WHERE` del `UPDATE` no encuentra ninguna fila y devuelve `(0 rows affected)`. No es un error, simplemente la fila es invisible a través de la vista.


```sql
UPDATE dbo.vw_canciones_2026 SET duracion_seg = 210 WHERE titulo = 'Neón';
```

![ej8-c](img/21-ej8-c.png)

**d)** Inserta una canción con fecha de 2025: la fila nueva no cumpliría el `WHERE` de la vista, Msg 550.


```sql
INSERT INTO dbo.vw_canciones_2026 (cancion_id, titulo, artista_id, genero_id, duracion_seg, fecha_lanzamiento)
VALUES (116, 'Eco Antiguo', 9, 2, 190, '2025-10-01');
```

![ej8-d](img/22-ej8-d.png)

**e)** Inserta una canción con fecha de 2026: cumple el `WHERE`, `(1 row affected)`.


```sql
INSERT INTO dbo.vw_canciones_2026 (cancion_id, titulo, artista_id, genero_id, duracion_seg, fecha_lanzamiento)
VALUES (117, 'Primer Vuelo', 9, 2, 195, '2026-10-02');
```

![ej8-e](img/23-ej8-e.png)

Se deshacen los cambios y se comprueba que `SonoraDB` queda como estaba (15 canciones y Humo Violeta con 167 segundos):


```sql
ROLLBACK;
GO

SELECT (SELECT COUNT(*) FROM dbo.canciones) AS canciones,
       (SELECT duracion_seg FROM dbo.canciones WHERE titulo = 'Humo Violeta') AS duracion_humo_violeta;
```

![ej8-rollback](img/24-ej8-rollback.png)

## Ejercicio 9

La vista `vw_catalogo_detalle` une tres tablas. Se abre la transacción y se ejecuta cada sentencia por separado:


```sql
BEGIN TRAN;
GO
```

**a)** Modifica solo `duracion_seg`, que pertenece únicamente a `canciones`: una sola tabla base, `(1 row affected)`.


```sql
UPDATE dbo.vw_catalogo_detalle SET duracion_seg = 205 WHERE titulo = 'Neón';
```

![ej9-a](img/25-ej9-a.png)

**b)** Modifica `titulo` (de `canciones`) y `artista` (de `artistas`) en la misma sentencia: afecta a varias tablas base, Msg 4405.


```sql
UPDATE dbo.vw_catalogo_detalle
SET titulo = 'Neón (Remix)', artista = 'Luna Roja & DJ Coral'
WHERE titulo = 'Neón';
```

![ej9-b](img/26-ej9-b.png)

**c)** `duracion_min` es una expresión calculada (`CAST(duracion_seg / 60.0 ...)`), no una columna real: Msg 4406.


```sql
UPDATE dbo.vw_catalogo_detalle SET duracion_min = 3.5 WHERE titulo = 'Neón';
```

![ej9-c](img/27-ej9-c.png)

**d)** Modifica solo `artista`, columna de `artistas`: una única tabla base, `(1 row affected)`.


```sql
UPDATE dbo.vw_catalogo_detalle SET artista = 'Luna Roja Oficial' WHERE titulo = 'Neón';
```

![ej9-d](img/28-ej9-d.png)

Consulta antes del `ROLLBACK`:


```sql
SELECT titulo, artista, duracion_seg
FROM dbo.vw_catalogo_detalle
WHERE artista LIKE 'Luna Roja%'
ORDER BY titulo;
```

![ej9-consulta](img/29-ej9-consulta.png)


```sql
ROLLBACK;
GO
```

**Por qué cambia también Verano en Bucle:** el `UPDATE` de la sentencia d) no modifica la fila de la canción, sino la fila de **`artistas`** correspondiente a Luna Roja (el filtro por Neón solo sirve para localizar qué artista es). El nombre del artista está almacenado una sola vez en `artistas`, y todas las canciones de Luna Roja lo comparten, así que al verlas a través de la vista las dos muestran el nuevo nombre. Hay que tener en cuenta que una modificación a través de una vista con `JOIN` puede afectar a más filas de las que se ven en el `WHERE`.

## Ejercicio 10

La vista del compañero:


```sql
CREATE OR ALTER VIEW dbo.vw_artistas_ficha
WITH SCHEMABINDING
AS
SELECT *
FROM artistas AS a
JOIN dbo.generos AS g ON g.genero_id = a.genero_id;
GO
```

![ej10-error](img/30-ej10-error.png)

a) **Los tres problemas:**

1. **`SELECT *`** no está permitido en objetos con `SCHEMABINDING` (Msg 1054): hay que listar las columnas.
2. **`artistas` sin esquema:** los nombres deben ir en formato de dos partes, `dbo.artistas` (Msg 4512).
3. **Nombres de columna duplicados:** con `*` el resultado tendría dos columnas `genero_id`, dos `nombre` y varias más repetidas, y toda columna de una vista debe tener un nombre único (Msg 4506). Se resuelve con una lista explícita y alias (`artista`, `genero`).

Vista corregida:


```sql
CREATE OR ALTER VIEW dbo.vw_artistas_ficha
WITH SCHEMABINDING
AS
SELECT a.artista_id,
       a.nombre AS artista,
       a.pais,
       g.nombre AS genero
FROM dbo.artistas AS a
JOIN dbo.generos  AS g ON g.genero_id = a.genero_id;
GO
```

![ej10-a-vista](img/31-ej10-a-vista.png)

Artistas españoles:


```sql
SELECT artista, pais, genero
FROM dbo.vw_artistas_ficha
WHERE pais = 'ES'
ORDER BY artista;
```

![ej10-a-consulta](img/32-ej10-a-consulta.png)

b) Ampliar la columna `nombre`:


```sql
ALTER TABLE dbo.artistas ALTER COLUMN nombre nvarchar(150) NOT NULL;
```

![ej10-b](img/33-ej10-b.png)

El cambio se **bloquea**: SQL Server devuelve un Msg 5074 por cada vista enlazada que usa la columna `nombre` y, al final, Msg 4922. Aparecen dos vistas porque ambas tienen `SCHEMABINDING` y leen `artistas.nombre`: `vw_artistas_ficha` (la de este ejercicio) y `vw_catalogo_canciones` (la del Ejemplo 11).

c) Vistas que dependen directamente de `dbo.artistas`:


```sql
SELECT referencing_schema_name, referencing_entity_name
FROM sys.dm_sql_referencing_entities(N'dbo.artistas', N'OBJECT')
ORDER BY referencing_entity_name;
```

![ej10-c](img/34-ej10-c.png)

**Cuáles impiden el cambio y cuáles no:** solo bloquean el `ALTER COLUMN` `vw_artistas_ficha` y `vw_catalogo_canciones`, porque son las únicas con `WITH SCHEMABINDING`. Las otras tres (`vw_catalogo_detalle`, `vw_kpi_cancion` y `vw_reproducciones_detalle`) dependen de `artistas`, pero son vistas normales: SQL Server no les impide nada, y quedarían con sus metadatos desactualizados hasta que se refrescaran (`sp_refreshview`).

## Ejercicio 11

La vista del compañero:


```sql
DROP VIEW IF EXISTS dbo.vw_ix_consumo_dispositivo;
GO

CREATE VIEW dbo.vw_ix_consumo_dispositivo
WITH SCHEMABINDING
AS
SELECT dispositivo,
       AVG(segundos_escuchados) AS media_segundos
FROM dbo.reproducciones
WHERE tipo_contenido = 'Canción'
  AND segundos_escuchados >= 30
GROUP BY dispositivo;
GO

CREATE UNIQUE CLUSTERED INDEX IX_vw_ix_consumo_dispositivo
    ON dbo.vw_ix_consumo_dispositivo (dispositivo);
```

![ej11-error](img/35-ej11-error.png)

a) **Por qué falla:** la vista se crea (cumple `SCHEMABINDING`), pero el índice clustered único se rechaza porque una vista indexada no admite `AVG`, y además con `GROUP BY` exige incluir `COUNT_BIG(*)`. Se guardan los componentes de la media (`COUNT_BIG(*)` y `SUM`) y la media se calcula después, al consultar.

Vista corregida e índice:


```sql
DROP VIEW IF EXISTS dbo.vw_ix_consumo_dispositivo;
GO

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
GO

CREATE UNIQUE CLUSTERED INDEX IX_vw_ix_consumo_dispositivo
    ON dbo.vw_ix_consumo_dispositivo (dispositivo);
GO
```

![ej11-a](img/36-ej11-a.png)

b) Consulta con `NOEXPAND`, calculando los minutos y la media al leer:


```sql
SELECT dispositivo,
       reproducciones_validas,
       CAST(segundos / 60.0 AS decimal(6,1))                         AS minutos,
       CAST(segundos * 1.0 / reproducciones_validas AS decimal(6,1)) AS media_segundos
FROM dbo.vw_ix_consumo_dispositivo WITH (NOEXPAND)
ORDER BY reproducciones_validas DESC, dispositivo;
```

![ej11-b](img/37-ej11-b.png)

c) Inserción dentro de una transacción para comprobar que la vista indexada se mantiene sola:


```sql
BEGIN TRAN;

INSERT INTO dbo.reproducciones
    (reproduccion_id, usuario_id, cancion_id, fecha_hora, segundos_escuchados, dispositivo, tipo_contenido)
VALUES (44, 6, 102, '2026-09-22 21:00', 201, 'Smart TV', 'Canción');

SELECT dispositivo, reproducciones_validas, segundos
FROM dbo.vw_ix_consumo_dispositivo WITH (NOEXPAND)
WHERE dispositivo = 'Smart TV';

ROLLBACK;
```

![ej11-c](img/38-ej11-c.png)

El `INSERT` en `reproducciones` actualiza el resultado guardado en la misma transacción (Smart TV pasa de 4 a 5 reproducciones válidas) y el `ROLLBACK` lo devuelve a su estado anterior.
