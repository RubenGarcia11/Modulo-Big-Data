# Práctica 8: Subconsultas en SQL Server 2025 (SonoraDB)

Resolución de los ejemplos de la sesión de subconsultas sobre la base de datos **SonoraDB** (caso Sonora, plataforma de streaming musical). Todo se ha ejecutado sobre SQL Server 2025 en un contenedor Docker, con `sqlcmd`. Las capturas muestran la consulta ejecutada y su resultado.

El script completo de creación y carga del entorno está en [setup.sql](setup.sql).

---

## Preparación del entorno

### Paso 1. Comprobar la versión del motor

```sql
SELECT @@VERSION AS version_completa,
       SERVERPROPERTY('ProductMajorVersion') AS version_principal;
```


`version_principal = 17`, que corresponde a SQL Server 2025.

### Paso 2. Crear la base de datos con nivel de compatibilidad 170

Se borra `SonoraDB` si existía, se crea de nuevo y se fija explícitamente el nivel de compatibilidad 170.


### Paso 3. Crear las tablas

Se crean `generos`, `artistas`, `canciones`, `usuarios`, `reproducciones`, las tablas de staging (`stg_reproducciones`, `stg_usuarios`) y `empleados`.


### Paso 4. Cargar los datos


### Paso 5. Verificar la carga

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


Los recuentos coinciden con los esperados (13, 9, 15, 8, 33, 7, 4 y 10).

---

## Ejemplo 1. Subconsulta escalar en `WHERE`

> **Pregunta de negocio:** ¿qué canciones del catálogo duran más que la media?

**Paso 1.** Se resuelve la pregunta interna por separado:

```sql
SELECT AVG(duracion_seg) FROM dbo.canciones;
```

![Ejemplo 1 paso 1](img/01-ej1-paso1.png)

Devuelve **232**. La media real es 232,2, pero `AVG` sobre una columna `int` devuelve un `int` y trunca los decimales.

**Paso 2.** Se usa ese valor dentro de la consulta principal:

```sql
SELECT titulo, duracion_seg
FROM dbo.canciones
WHERE duracion_seg > (SELECT AVG(duracion_seg) FROM dbo.canciones)
ORDER BY duracion_seg DESC;
```

![Ejemplo 1 paso 2](img/02-ej1-paso2.png)

Cinco canciones superan la media: Fábrica 4AM, Marea Alta, Latido, Forja y Corriente Alterna.

---

## Ejemplo 2. Subconsulta escalar en `SELECT`

> **Pregunta de negocio:** para las canciones de Luna Roja (artista 1), ¿cuánto se desvía su duración de la media del catálogo?

```sql
SELECT titulo,
       duracion_seg,
       (SELECT AVG(duracion_seg) FROM dbo.canciones) AS media_catalogo,
       duracion_seg - (SELECT AVG(duracion_seg) FROM dbo.canciones) AS diferencia
FROM dbo.canciones
WHERE artista_id = 1;
```

![Ejemplo 2](img/03-ej2.png)

Ambas canciones duran menos que la media (−47 s y −31 s).

Para obtener la media con decimales hay que forzar un tipo decimal:

```sql
SELECT AVG(duracion_seg * 1.0) AS media_decimal FROM dbo.canciones;
```

![Media con decimales](img/04-ej2-decimal.png)

Devuelve `232.200000`. Este truncamiento silencioso de `AVG` sobre enteros es una fuente clásica de errores en informes.

---

## Ejemplo 3. Subconsulta de lista con `IN` (subconsultas anidadas)

> **Pregunta de negocio:** Marketing quiere notificar a los usuarios que han escuchado alguna canción de **Nébula**.

Las subconsultas se resuelven de dentro hacia fuera: artista de Nébula (5) → sus canciones (108, 109, 114) → usuarios que las han reproducido → datos de esos usuarios.

```sql
SELECT nombre_usuario, plan_suscripcion
FROM dbo.usuarios
WHERE usuario_id IN (
    SELECT usuario_id
    FROM dbo.reproducciones
    WHERE cancion_id IN (
        SELECT cancion_id
        FROM dbo.canciones
        WHERE artista_id = (SELECT artista_id FROM dbo.artistas WHERE nombre = N'Nébula')
    )
)
ORDER BY nombre_usuario;
```

![Ejemplo 3](img/05-ej3.png)

`IN` elimina duplicados de forma natural: alexbeats ha escuchado varias veces a Nébula y aparece una sola vez. Con un `JOIN` habría que añadir `DISTINCT`.

---

## Ejemplo 4. Tabla derivada en `FROM`

> **Pregunta de negocio:** ¿qué usuarios han reproducido 5 o más canciones?

La tabla derivada `t` calcula cuántas canciones ha reproducido cada usuario, y la consulta externa la trata como una tabla más (el alias es obligatorio).

```sql
SELECT u.nombre_usuario, u.plan_suscripcion, t.num_reproducciones
FROM (
    SELECT usuario_id, COUNT(*) AS num_reproducciones
    FROM dbo.reproducciones
    WHERE tipo_contenido = N'Canción'
    GROUP BY usuario_id
) AS t
JOIN dbo.usuarios AS u ON u.usuario_id = t.usuario_id
WHERE t.num_reproducciones >= 5
ORDER BY t.num_reproducciones DESC, u.nombre_usuario;
```

![Ejemplo 4](img/06-ej4.png)

---

## Ejemplo 5. Subconsulta correlacionada

> **Pregunta de negocio:** para cada usuario, ¿cuál fue su última reproducción?

Para cada fila `r` de la consulta externa, la subconsulta busca la fecha máxima **de ese mismo usuario** (`r2.usuario_id = r.usuario_id`) y solo se conservan las filas cuya fecha coincide.

```sql
SELECT u.nombre_usuario, r.fecha_hora, c.titulo
FROM dbo.reproducciones AS r
JOIN dbo.usuarios AS u ON u.usuario_id = r.usuario_id
LEFT JOIN dbo.canciones AS c ON c.cancion_id = r.cancion_id
WHERE r.fecha_hora = (
    SELECT MAX(r2.fecha_hora)
    FROM dbo.reproducciones AS r2
    WHERE r2.usuario_id = r.usuario_id
)
ORDER BY r.fecha_hora;
```

![Ejemplo 5](img/07-ej5.png)

`vale_indie` no aparece porque no tiene reproducciones.

---

## Ejemplo 6. `EXISTS`

> **Pregunta de negocio:** ¿qué artistas han publicado al menos una canción en 2026?

```sql
SELECT a.nombre, a.pais
FROM dbo.artistas AS a
WHERE EXISTS (
    SELECT 1
    FROM dbo.canciones AS c
    WHERE c.artista_id = a.artista_id
      AND c.fecha_lanzamiento >= '2026-01-01'
)
ORDER BY a.nombre;
```

![Ejemplo 6](img/08-ej6.png)

`EXISTS` se detiene en cuanto encuentra la primera fila que cumple la condición: no importa cuántas canciones haya, solo si hay alguna.

---

## Ejemplo 7. La trampa de `NOT IN` con valores `NULL`

> **Pregunta de negocio:** ¿qué canciones del catálogo no se han reproducido nunca?

**Paso 1.** Primer intento con `NOT IN`:

```sql
SELECT cancion_id, titulo
FROM dbo.canciones
WHERE cancion_id NOT IN (SELECT cancion_id FROM dbo.reproducciones);
```

![NOT IN](img/09-ej7-notin.png)

Devuelve **0 filas**, sin error y sin aviso.

**Paso 2.** El motivo: la subconsulta devuelve también los `NULL` de los anuncios. `NOT IN (101, 103, NULL, ...)` equivale a `cancion_id <> 101 AND cancion_id <> 103 AND cancion_id <> NULL ...`, y cualquier comparación con `NULL` da `UNKNOWN`. Como la condición completa nunca llega a ser `TRUE`, no se devuelve ninguna fila.

**Paso 3.** Versión correcta con `NOT EXISTS`, que no se ve afectada por los `NULL`:

```sql
SELECT c.cancion_id, c.titulo
FROM dbo.canciones AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.reproducciones AS r
    WHERE r.cancion_id = c.cancion_id
);
```

![NOT EXISTS](img/10-ej7-notexists.png)

**Regla práctica:** para "lo que no está en", usar `NOT EXISTS`; si se usa `NOT IN`, filtrar los nulos dentro de la subconsulta (`WHERE cancion_id IS NOT NULL`). Es un fallo especialmente peligroso en pipelines porque no rompe nada: simplemente deja de cargar datos.

---

## Ejemplo 8. `NOT EXISTS` como anti-join para la carga incremental

**Contexto:** el lote del 21/09 está en `stg_reproducciones`. La app reenvía a veces filas ya cargadas (las 32 y 33). Hay que cargar solo las nuevas y que la carga pueda repetirse sin duplicar.

**Paso 1.** Identificar las filas del staging que aún no están en destino:

```sql
SELECT s.reproduccion_id, s.usuario_id, s.cancion_id, s.fecha_hora
FROM dbo.stg_reproducciones AS s
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.reproducciones AS r
    WHERE r.reproduccion_id = s.reproduccion_id
)
ORDER BY s.reproduccion_id;
```

![Ejemplo 8 paso 1](img/11-ej8-paso1.png)

Solo las filas 34 a 38 son nuevas; la 32 y la 33 se descartan.

**Paso 2.** Convertir la consulta en la carga. Antes de ejecutarla, `reproducciones` tiene 33 filas:

![Filas antes](img/12-ej8-count-antes.png)

```sql
INSERT INTO dbo.reproducciones
    (reproduccion_id, usuario_id, cancion_id, fecha_hora, segundos_escuchados, dispositivo, tipo_contenido)
SELECT s.reproduccion_id, s.usuario_id, s.cancion_id, s.fecha_hora,
       s.segundos_escuchados, s.dispositivo, s.tipo_contenido
FROM dbo.stg_reproducciones AS s
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.reproducciones AS r
    WHERE r.reproduccion_id = s.reproduccion_id
);
```

![Carga](img/13-ej8-paso2-carga.png)

`(5 rows affected)`. La tabla pasa de 33 a 38 filas:

![Filas después](img/14-ej8-count-despues.png)

**Paso 3.** Se ejecuta la misma carga una segunda vez:

![Carga repetida](img/15-ej8-paso3-repetir.png)

`(0 rows affected)` y la tabla sigue con 38 filas:

![Filas final](img/16-ej8-count-final.png)

La carga es **idempotente**: repetirla no duplica datos. Este patrón es la base de la carga incremental.

> A partir de aquí, todos los ejemplos y ejercicios asumen que esta carga ya se ha realizado (38 reproducciones).
