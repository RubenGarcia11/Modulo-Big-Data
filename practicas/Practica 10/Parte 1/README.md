# Práctica 10 · Parte 1 — CTAS y tablas temporales (SonoraDB)

Ejercicios de refuerzo sobre `SonoraDB` (SQL Server local, ejecutados desde VS Code).

- [01_ctas.sql](01_ctas.sql): `SELECT ... INTO` (CTAS), 13 ejercicios.
- [02_tablas_temporales.sql](02_tablas_temporales.sql): tablas temporales `#`, `##` y variables de tabla `@`, 12 ejercicios.
- Capturas en [img/](img/), nombradas `ctas-ejNN-*` y `temp-ejNN-*`.

Criterio de **reproducción válida**: `tipo_contenido = 'Canción'` y `segundos_escuchados >= 30`.

---

## Parte A · CTAS (`SELECT ... INTO`)

Todos los scripts empiezan con `DROP TABLE IF EXISTS` para poder ejecutarse varias veces (el destino de un CTAS no puede existir, si no da Msg 2714).

### Ejercicio 1 · Copia de `artistas`

```sql
DROP TABLE IF EXISTS dbo.artistas_copia;
SELECT * INTO dbo.artistas_copia FROM dbo.artistas;
SELECT COUNT(*) AS filas FROM dbo.artistas_copia;
```

La copia tiene **9 filas**, las mismas que `artistas`. Sirve de red de seguridad antes de editar datos a mano.

![Ej 1](img/ctas-ej01-copia-artistas.png)

### Ejercicio 2 · Usuarios de Latinoamérica

```sql
SELECT usuario_id, nombre_usuario, pais, plan_suscripcion
INTO dbo.usuarios_latam
FROM dbo.usuarios
WHERE pais IN ('MX', 'AR', 'CO', 'PR');
```

El `SELECT` decide columnas (sin email ni fecha de alta) y filas. Resultado: **6 usuarios** (sofi.trap, vale_indie, dani_dj, juanpi, nachox, kiara_perreo), ordenados por país y nombre.

![Ej 2](img/ctas-ej02-usuarios-latam.png)

### Ejercicio 3 · Tabla vacía con la estructura de `usuarios`

```sql
SELECT * INTO dbo.stg_usuarios_2309 FROM dbo.usuarios WHERE 1 = 0;
```

`WHERE 1 = 0` no devuelve filas pero define las columnas. `COUNT(*)` da **0** y `INFORMATION_SCHEMA.COLUMNS` lista las 6 columnas: `usuario_id`, `nombre_usuario`, `email`, `pais`, `plan_suscripcion`, `fecha_alta`.

Preguntas teóricas:
- ¿Se puede insertar dos veces `usuario_id = 1`? **Sí**: el CTAS no copia la clave primaria ni los `UNIQUE`.
- ¿Y un `email` a `NULL`? **No** si en `usuarios` es `NOT NULL`: la nulabilidad de las columnas copiadas tal cual sí se hereda.

![Ej 3](img/ctas-ej03-tabla-vacia.png)

### Ejercicio 4 · Anuncios emitidos

```sql
SELECT reproduccion_id, usuario_id, fecha_hora, dispositivo
INTO dbo.anuncios_emitidos
FROM dbo.reproducciones
WHERE tipo_contenido = 'Anuncio';
```

Re-ejecutable gracias al `DROP TABLE IF EXISTS`. En la captura salen **5 anuncios** (ids 5, 12, 19, 32, 37); el enunciado esperaba 6 porque incluye el id 41 del lote del 22/09, que no estaba cargado en la base en el momento de la captura.

![Ej 4](img/ctas-ej04-anuncios.png)

### Ejercicio 5 · Cruce de países (alias obligatorios)

Los dos problemas del CTAS del compañero:
1. `u.pais` y `a.pais` darían dos columnas llamadas `pais` (Msg 2705, nombres duplicados).
2. `COUNT(*)` no tiene alias (Msg 1038, columna sin nombre).

Corrección: alias `pais_usuario`, `pais_artista` y `reproducciones`.

```sql
SELECT u.pais AS pais_usuario, a.pais AS pais_artista, COUNT(*) AS reproducciones
INTO dbo.cruce_paises
FROM dbo.reproducciones AS r
JOIN dbo.usuarios  AS u ON u.usuario_id = r.usuario_id
JOIN dbo.canciones AS c ON c.cancion_id = r.cancion_id
JOIN dbo.artistas  AS a ON a.artista_id = c.artista_id
WHERE r.tipo_contenido = N'Canción' AND r.segundos_escuchados >= 30
GROUP BY u.pais, a.pais;
```

Top 5: ES→PR 5, ES→ES 4, AR→PR 3, ES→AR 3, MX→ES 3.

![Ej 5](img/ctas-ej05-cruce-paises.png)

### Ejercicio 6 · Ficha de canciones con tipos controlados

`CAST` explícito para no depender de lo que deduce el motor:

```sql
CAST(duracion_seg / 60.0 AS decimal(4,1)) AS duracion_min,
CAST(CASE WHEN duracion_seg >= 300 THEN 'Larga'
          WHEN duracion_seg >= 180 THEN 'Media'
          ELSE 'Corta' END AS nvarchar(10)) AS categoria
```

Tipos creados (comprobados en `INFORMATION_SCHEMA.COLUMNS`): `cancion_id int`, `titulo nvarchar(150)`, `duracion_min decimal(4,1)`, `categoria nvarchar(10)`. Reparto: Corta 4, Larga 4, Media 7 (15 canciones).

![Ej 6](img/ctas-ej06-ficha-canciones.png)

### Ejercicio 7 · Seguimiento de lanzamientos

Columnas calculadas con tipo explícito (`nvarchar(30)`, `nvarchar(100)` y `date`). Un literal sin `CAST` crearía `nvarchar(11)` y un `NULL` sin tipo sería `int`, y los `UPDATE` posteriores fallarían.

El `UPDATE` marca «Galaxia Dembow» como `Revisado: apta para portada` por Carmen Lozano el 2026-09-23. Las otras dos canciones (Humo Violeta, Sin Cobertura) siguen en `Sin revisar` con `NULL`.

![Ej 7](img/ctas-ej07-seguimiento.png)

### Ejercicio 8 · Catálogo completo (tabla ancha)

CTAS con `JOIN` a artistas y géneros, y `LEFT JOIN` de `generos` consigo misma para el género padre. Se usa lista explícita de columnas con alias porque `SELECT *` repetiría nombres.

Canciones por género padre: Urbano 6, Electrónica 3, Rock 3, Música 2, Reguetón 1.

![Ej 8](img/ctas-ej08-catalogo.png)

### Ejercicio 9 · Actividad de usuarios con CTE

`WITH actividad AS (...)` cuenta por usuario válidas, saltos (`< 30 s`) y anuncios; el `INTO` va en el `SELECT` final, con `LEFT JOIN` y `COALESCE(..., 0)` para que aparezcan también los usuarios sin actividad. Resultado: **10 usuarios**; vale_indie, pau.synth y kiara_perreo tienen todo a 0.

![Ej 9](img/ctas-ej09-actividad-cte.png)

### Ejercicio 10 · Organigrama plano (CTE recursiva)

CTE recursiva sobre `empleados` que calcula `nivel` y `ruta` (`CAST(... AS nvarchar(1000))` en ancla y parte recursiva para que los tipos coincidan), con `OPTION (MAXRECURSION 100)`.

- Empleados por nivel: 1 en cada uno de los niveles 0 a 3 (4 en total).
- Equipo de Raúl Benet: él mismo (nivel 2, Head of Data) y Carmen Lozano, Elena Ruiz y Pablo Ortega (nivel 3).

![Ej 10](img/ctas-ej10-organigrama.png)

### Ejercicio 11 · Personas por país (`UNION ALL`)

El `INTO` va solo en el primer `SELECT`, y las columnas se nombran ahí. Se fija el tipo del literal con `CAST('Usuario' AS nvarchar(10))`.

| pais | usuarios | artistas |
| --- | --- | --- |
| ES | 4 | 4 |
| AR | 2 | 1 |
| MX | 2 | 1 |
| CO | 1 | 1 |
| PR | 1 | 1 |
| DE | 0 | 1 |

![Ej 11](img/ctas-ej11-personas-pais.png)

### Ejercicio 12 · Foto de usuarios por plan

Se hace un CTAS con el conteo por plan y, dentro de una transacción, se pasa a `nachox` de Free a Premium; la comparación foto vs. datos actuales muestra la diferencia y después se hace `ROLLBACK`, de modo que `usuarios` no cambia.

| plan_suscripcion | usuarios_foto | usuarios_ahora |
| --- | --- | --- |
| Free | 4 | 3 |
| Premium | 5 | 6 |

La tabla es una foto: no se entera de cambios posteriores, a diferencia de una vista.

![Ej 12](img/ctas-ej12-foto-rollback.png)

### Ejercicio 13 · Ranking con sustitución transaccional

1. Se construye `ranking_artistas_nueva` con CTAS (reproducciones válidas y oyentes distintos por artista).
2. Se valida: **8 filas y 0 ids repetidos**.
3. Dentro de `BEGIN TRAN ... COMMIT`: `DROP` de la antigua, `sp_rename` de la nueva y creación de `PK_ranking_artistas` (la PK se crea después del `DROP` porque su nombre es único en la base).

Top: MC Brisa 11 reproducciones / 5 oyentes, Los Voltios 5 / 2, Luna Roja 3 / 2, Nébula 3 / 3 ...

![Ej 13](img/ctas-ej13-ranking-swap.png)

---

## Parte B · Tablas temporales

Resumen de tipos usados: `#t` (local a la sesión), `##t` (global, visible desde otras sesiones) y `@t` (variable de tabla, solo vive en su lote).

### Ejercicio 1 · `#lanzamientos_2026`

CTAS con `JOIN` a artistas, filtrando por rango de fechas (`>= 20260101 AND < 20270101`). Lanzamientos por artista: MC Brisa 3, Nébula 3, DJ Coral 1, Los Voltios 1, Luna Roja 1.

![Ej 1](img/temp-ej01-lanzamientos.png)

### Ejercicio 2 · `#usuarios_pago` con `CREATE TABLE` + `INSERT`

Aquí sí se define la estructura a mano (con PK y `NOT NULL`) y luego se carga con `INSERT ... SELECT` de los planes Premium y Familiar. Usuarios de pago por país: AR 2, ES 2, MX 1, PR 1.

![Ej 2](img/temp-ej02-usuarios-pago.png)

### Ejercicio 3 · `#largas`

Canciones de más de 300 s: **4**.

![Ej 3](img/temp-ej03-largas.png)

### Ejercicio 4 · Tabla temporal frente a variable de tabla con `GO`

Se crean `#paises` y `@paises`, se insertan ES y MX en ambas y se cuentan filas: **2 y 2** (dentro del mismo lote ambas existen). El `GO` final separa lotes: la temporal sobrevive al siguiente lote, la variable `@paises` desaparece.

![Ej 4](img/temp-ej04-lotes-go.png)

### Ejercicio 5 · `#validas` reutilizada en tres consultas

Se calcula una sola vez y se consulta tres veces:
- Por país: ES 14 (42.5 min), MX 9 (38.3), AR 4 (11.3), CO 3 (12.4).
- Canciones sin ninguna reproducción válida (`NOT EXISTS`): Latido, Sin Cobertura.
- Usuarios sin reproducciones válidas: vale_indie, pau.synth, kiara_perreo.

![Ej 5](img/temp-ej05-validas.png)

### Ejercicio 6 · Importe semanal con variable de tabla de tarifas

`#validas_semana` (del 16 al 22/09) más `@tarifas` (Premium y Familiar 0,08 €/min, Free 0,02 €/min).

| plan | minutos | euros_minuto | importe |
| --- | --- | --- | --- |
| Premium | 36.6 | 0.08 | 2.93 |
| Free | 23.4 | 0.02 | 0.47 |
| Familiar | 5.6 | 0.08 | 0.45 |

![Ej 6](img/temp-ej06-tarifas.png)

### Ejercicio 7 · `#catalogo` modificable sin tocar la original

`SELECT INTO`, `ALTER TABLE #catalogo ADD formato`, `UPDATE` con `CASE` y `DELETE` de las cortas. Distribución: Estándar 7, Corta 4, Larga 4. Tras el `DELETE`, la temporal tiene **11 filas** y `dbo.canciones` sigue con **15**: la temporal es una copia independiente.

![Ej 7](img/temp-ej07-catalogo.png)

### Ejercicio 8 · Temporal global `##artistas_semana`

Resumen semanal por artista, visible desde otras sesiones mientras la sesión que la creó siga abierta. Artistas con más de una reproducción: MC Brisa 8 (23.0 min), Los Voltios 4 (14.4), Luna Roja 3 (9.5), Verso Libre 2 (7.1).

![Ej 8](img/temp-ej08-global.png)

### Ejercicio 9 · Efecto de `ROLLBACK` en `#precios` frente a `@cambios`

Dentro de la transacción se actualiza `#precios` (Premium a 11,99) y se inserta en `@cambios`; tras `ROLLBACK`:
- `#precios` vuelve a **Premium 10.99** y Familiar 17.99: la tabla temporal **sí** participa en la transacción.
- `@cambios` conserva la fila `Premium 11.99`: las variables de tabla **no** se deshacen con el `ROLLBACK`.

![Ej 9](img/temp-ej09-rollback.png)

### Ejercicio 10 · `#arbol_generos` (CTE recursiva materializada)

Asigna cada subgénero a su género principal (hijos de «Música») y guarda el resultado para reutilizarlo en dos consultas.

| genero_principal | canciones | reproducciones | minutos |
| --- | --- | --- | --- |
| Urbano | 7 | 16 | 47.6 |
| Electrónica | 3 | 4 | 22.1 |
| Rock | 3 | 7 | 25.4 |
| Pop | 2 | 3 | 9.5 |

![Ej 10](img/temp-ej10-arbol-generos.png)

### Ejercicio 11 · `#novedades` desde staging (error)

El script deduplica con `DISTINCT` las novedades de `dbo.stg_canciones_2509` y elimina las que ya existen en `dbo.canciones`. Al ejecutarlo en mi base falla:

```
Msg 208, Level 16, State 1, Line 135
Invalid object name 'dbo.stg_canciones_2509'.
```

La tabla de staging del lote del 25/09 no existe en esta base de datos (se crea en el script de preparación de la clase y no lo ejecuté). Por eso este ejercicio queda **sin resultado**, y el ejercicio 12 (que depende de `#novedades`) tampoco se pudo ejecutar ni capturar. El código de ambos está en [02_tablas_temporales.sql](02_tablas_temporales.sql) pendiente de ejecutar tras crear el staging.

![Ej 11](img/temp-ej11-error-stg.png)

### Ejercicio 12 · `#novedades_rechazadas`

Depende de el ej 11 por lo que da error