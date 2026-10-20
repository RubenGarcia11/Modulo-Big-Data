# Práctica 10 · CTAS, tablas temporales y procedimientos almacenados (SonoraDB)

Documentación conjunta de la práctica sobre `SonoraDB` (SQL Server local).

- [Parte 1 · CTAS y tablas temporales](#parte-1--ctas-y-tablas-temporales): 25 ejercicios con capturas.
- [Parte 2 · Procedimientos almacenados](#parte-2--procedimientos-almacenados): 13 ejercicios con capturas.

---

## Parte 1 · CTAS y tablas temporales

Ejercicios de refuerzo sobre `SonoraDB` (SQL Server local, ejecutados desde VS Code).

- [01_ctas.sql](Parte%201/01_ctas.sql): `SELECT ... INTO` (CTAS), 13 ejercicios.
- [02_tablas_temporales.sql](Parte%201/02_tablas_temporales.sql): tablas temporales `#`, `##` y variables de tabla `@`, 12 ejercicios.
- Capturas en [img/](Parte%201/img/), nombradas `ctas-ejNN-*` y `temp-ejNN-*`.

Criterio de **reproducción válida**: `tipo_contenido = 'Canción'` y `segundos_escuchados >= 30`.

---

### Parte A · CTAS (`SELECT ... INTO`)

Todos los scripts empiezan con `DROP TABLE IF EXISTS` para poder ejecutarse varias veces (el destino de un CTAS no puede existir, si no da Msg 2714).

#### Ejercicio 1 · Copia de `artistas`

```sql
DROP TABLE IF EXISTS dbo.artistas_copia;
SELECT * INTO dbo.artistas_copia FROM dbo.artistas;
SELECT COUNT(*) AS filas FROM dbo.artistas_copia;
```

La copia tiene **9 filas**, las mismas que `artistas`. Sirve de red de seguridad antes de editar datos a mano.

![Ej 1](Parte%201/img/ctas-ej01-copia-artistas.png)

#### Ejercicio 2 · Usuarios de Latinoamérica

```sql
SELECT usuario_id, nombre_usuario, pais, plan_suscripcion
INTO dbo.usuarios_latam
FROM dbo.usuarios
WHERE pais IN ('MX', 'AR', 'CO', 'PR');
```

El `SELECT` decide columnas (sin email ni fecha de alta) y filas. Resultado: **6 usuarios** (sofi.trap, vale_indie, dani_dj, juanpi, nachox, kiara_perreo), ordenados por país y nombre.

![Ej 2](Parte%201/img/ctas-ej02-usuarios-latam.png)

#### Ejercicio 3 · Tabla vacía con la estructura de `usuarios`

```sql
SELECT * INTO dbo.stg_usuarios_2309 FROM dbo.usuarios WHERE 1 = 0;
```

`WHERE 1 = 0` no devuelve filas pero define las columnas. `COUNT(*)` da **0** y `INFORMATION_SCHEMA.COLUMNS` lista las 6 columnas: `usuario_id`, `nombre_usuario`, `email`, `pais`, `plan_suscripcion`, `fecha_alta`.

Preguntas teóricas:
- ¿Se puede insertar dos veces `usuario_id = 1`? **Sí**: el CTAS no copia la clave primaria ni los `UNIQUE`.
- ¿Y un `email` a `NULL`? **No** si en `usuarios` es `NOT NULL`: la nulabilidad de las columnas copiadas tal cual sí se hereda.

![Ej 3](Parte%201/img/ctas-ej03-tabla-vacia.png)

#### Ejercicio 4 · Anuncios emitidos

```sql
SELECT reproduccion_id, usuario_id, fecha_hora, dispositivo
INTO dbo.anuncios_emitidos
FROM dbo.reproducciones
WHERE tipo_contenido = 'Anuncio';
```

Re-ejecutable gracias al `DROP TABLE IF EXISTS`. En la captura salen **5 anuncios** (ids 5, 12, 19, 32, 37); el enunciado esperaba 6 porque incluye el id 41 del lote del 22/09, que no estaba cargado en la base en el momento de la captura.

![Ej 4](Parte%201/img/ctas-ej04-anuncios.png)

#### Ejercicio 5 · Cruce de países (alias obligatorios)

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

![Ej 5](Parte%201/img/ctas-ej05-cruce-paises.png)

#### Ejercicio 6 · Ficha de canciones con tipos controlados

`CAST` explícito para no depender de lo que deduce el motor:

```sql
CAST(duracion_seg / 60.0 AS decimal(4,1)) AS duracion_min,
CAST(CASE WHEN duracion_seg >= 300 THEN 'Larga'
          WHEN duracion_seg >= 180 THEN 'Media'
          ELSE 'Corta' END AS nvarchar(10)) AS categoria
```

Tipos creados (comprobados en `INFORMATION_SCHEMA.COLUMNS`): `cancion_id int`, `titulo nvarchar(150)`, `duracion_min decimal(4,1)`, `categoria nvarchar(10)`. Reparto: Corta 4, Larga 4, Media 7 (15 canciones).

![Ej 6](Parte%201/img/ctas-ej06-ficha-canciones.png)

#### Ejercicio 7 · Seguimiento de lanzamientos

Columnas calculadas con tipo explícito (`nvarchar(30)`, `nvarchar(100)` y `date`). Un literal sin `CAST` crearía `nvarchar(11)` y un `NULL` sin tipo sería `int`, y los `UPDATE` posteriores fallarían.

El `UPDATE` marca «Galaxia Dembow» como `Revisado: apta para portada` por Carmen Lozano el 2026-09-23. Las otras dos canciones (Humo Violeta, Sin Cobertura) siguen en `Sin revisar` con `NULL`.

![Ej 7](Parte%201/img/ctas-ej07-seguimiento.png)

#### Ejercicio 8 · Catálogo completo (tabla ancha)

CTAS con `JOIN` a artistas y géneros, y `LEFT JOIN` de `generos` consigo misma para el género padre. Se usa lista explícita de columnas con alias porque `SELECT *` repetiría nombres.

Canciones por género padre: Urbano 6, Electrónica 3, Rock 3, Música 2, Reguetón 1.

![Ej 8](Parte%201/img/ctas-ej08-catalogo.png)

#### Ejercicio 9 · Actividad de usuarios con CTE

`WITH actividad AS (...)` cuenta por usuario válidas, saltos (`< 30 s`) y anuncios; el `INTO` va en el `SELECT` final, con `LEFT JOIN` y `COALESCE(..., 0)` para que aparezcan también los usuarios sin actividad. Resultado: **10 usuarios**; vale_indie, pau.synth y kiara_perreo tienen todo a 0.

![Ej 9](Parte%201/img/ctas-ej09-actividad-cte.png)

#### Ejercicio 10 · Organigrama plano (CTE recursiva)

CTE recursiva sobre `empleados` que calcula `nivel` y `ruta` (`CAST(... AS nvarchar(1000))` en ancla y parte recursiva para que los tipos coincidan), con `OPTION (MAXRECURSION 100)`.

- Empleados por nivel: 1 en cada uno de los niveles 0 a 3 (4 en total).
- Equipo de Raúl Benet: él mismo (nivel 2, Head of Data) y Carmen Lozano, Elena Ruiz y Pablo Ortega (nivel 3).

![Ej 10](Parte%201/img/ctas-ej10-organigrama.png)

#### Ejercicio 11 · Personas por país (`UNION ALL`)

El `INTO` va solo en el primer `SELECT`, y las columnas se nombran ahí. Se fija el tipo del literal con `CAST('Usuario' AS nvarchar(10))`.

| pais | usuarios | artistas |
| --- | --- | --- |
| ES | 4 | 4 |
| AR | 2 | 1 |
| MX | 2 | 1 |
| CO | 1 | 1 |
| PR | 1 | 1 |
| DE | 0 | 1 |

![Ej 11](Parte%201/img/ctas-ej11-personas-pais.png)

#### Ejercicio 12 · Foto de usuarios por plan

Se hace un CTAS con el conteo por plan y, dentro de una transacción, se pasa a `nachox` de Free a Premium; la comparación foto vs. datos actuales muestra la diferencia y después se hace `ROLLBACK`, de modo que `usuarios` no cambia.

| plan_suscripcion | usuarios_foto | usuarios_ahora |
| --- | --- | --- |
| Free | 4 | 3 |
| Premium | 5 | 6 |

La tabla es una foto: no se entera de cambios posteriores, a diferencia de una vista.

![Ej 12](Parte%201/img/ctas-ej12-foto-rollback.png)

#### Ejercicio 13 · Ranking con sustitución transaccional

1. Se construye `ranking_artistas_nueva` con CTAS (reproducciones válidas y oyentes distintos por artista).
2. Se valida: **8 filas y 0 ids repetidos**.
3. Dentro de `BEGIN TRAN ... COMMIT`: `DROP` de la antigua, `sp_rename` de la nueva y creación de `PK_ranking_artistas` (la PK se crea después del `DROP` porque su nombre es único en la base).

Top: MC Brisa 11 reproducciones / 5 oyentes, Los Voltios 5 / 2, Luna Roja 3 / 2, Nébula 3 / 3 ...

![Ej 13](Parte%201/img/ctas-ej13-ranking-swap.png)

---

### Parte B · Tablas temporales

Resumen de tipos usados: `#t` (local a la sesión), `##t` (global, visible desde otras sesiones) y `@t` (variable de tabla, solo vive en su lote).

#### Ejercicio 1 · `#lanzamientos_2026`

CTAS con `JOIN` a artistas, filtrando por rango de fechas (`>= 20260101 AND < 20270101`). Lanzamientos por artista: MC Brisa 3, Nébula 3, DJ Coral 1, Los Voltios 1, Luna Roja 1.

![Ej 1](Parte%201/img/temp-ej01-lanzamientos.png)

#### Ejercicio 2 · `#usuarios_pago` con `CREATE TABLE` + `INSERT`

Aquí sí se define la estructura a mano (con PK y `NOT NULL`) y luego se carga con `INSERT ... SELECT` de los planes Premium y Familiar. Usuarios de pago por país: AR 2, ES 2, MX 1, PR 1.

![Ej 2](Parte%201/img/temp-ej02-usuarios-pago.png)

#### Ejercicio 3 · `#largas`

Canciones de más de 300 s: **4**.

![Ej 3](Parte%201/img/temp-ej03-largas.png)

#### Ejercicio 4 · Tabla temporal frente a variable de tabla con `GO`

Se crean `#paises` y `@paises`, se insertan ES y MX en ambas y se cuentan filas: **2 y 2** (dentro del mismo lote ambas existen). El `GO` final separa lotes: la temporal sobrevive al siguiente lote, la variable `@paises` desaparece.

![Ej 4](Parte%201/img/temp-ej04-lotes-go.png)

#### Ejercicio 5 · `#validas` reutilizada en tres consultas

Se calcula una sola vez y se consulta tres veces:
- Por país: ES 14 (42.5 min), MX 9 (38.3), AR 4 (11.3), CO 3 (12.4).
- Canciones sin ninguna reproducción válida (`NOT EXISTS`): Latido, Sin Cobertura.
- Usuarios sin reproducciones válidas: vale_indie, pau.synth, kiara_perreo.

![Ej 5](Parte%201/img/temp-ej05-validas.png)

#### Ejercicio 6 · Importe semanal con variable de tabla de tarifas

`#validas_semana` (del 16 al 22/09) más `@tarifas` (Premium y Familiar 0,08 €/min, Free 0,02 €/min).

| plan | minutos | euros_minuto | importe |
| --- | --- | --- | --- |
| Premium | 36.6 | 0.08 | 2.93 |
| Free | 23.4 | 0.02 | 0.47 |
| Familiar | 5.6 | 0.08 | 0.45 |

![Ej 6](Parte%201/img/temp-ej06-tarifas.png)

#### Ejercicio 7 · `#catalogo` modificable sin tocar la original

`SELECT INTO`, `ALTER TABLE #catalogo ADD formato`, `UPDATE` con `CASE` y `DELETE` de las cortas. Distribución: Estándar 7, Corta 4, Larga 4. Tras el `DELETE`, la temporal tiene **11 filas** y `dbo.canciones` sigue con **15**: la temporal es una copia independiente.

![Ej 7](Parte%201/img/temp-ej07-catalogo.png)

#### Ejercicio 8 · Temporal global `##artistas_semana`

Resumen semanal por artista, visible desde otras sesiones mientras la sesión que la creó siga abierta. Artistas con más de una reproducción: MC Brisa 8 (23.0 min), Los Voltios 4 (14.4), Luna Roja 3 (9.5), Verso Libre 2 (7.1).

![Ej 8](Parte%201/img/temp-ej08-global.png)

#### Ejercicio 9 · Efecto de `ROLLBACK` en `#precios` frente a `@cambios`

Dentro de la transacción se actualiza `#precios` (Premium a 11,99) y se inserta en `@cambios`; tras `ROLLBACK`:
- `#precios` vuelve a **Premium 10.99** y Familiar 17.99: la tabla temporal **sí** participa en la transacción.
- `@cambios` conserva la fila `Premium 11.99`: las variables de tabla **no** se deshacen con el `ROLLBACK`.

![Ej 9](Parte%201/img/temp-ej09-rollback.png)

#### Ejercicio 10 · `#arbol_generos` (CTE recursiva materializada)

Asigna cada subgénero a su género principal (hijos de «Música») y guarda el resultado para reutilizarlo en dos consultas.

| genero_principal | canciones | reproducciones | minutos |
| --- | --- | --- | --- |
| Urbano | 7 | 16 | 47.6 |
| Electrónica | 3 | 4 | 22.1 |
| Rock | 3 | 7 | 25.4 |
| Pop | 2 | 3 | 9.5 |

![Ej 10](Parte%201/img/temp-ej10-arbol-generos.png)

#### Ejercicio 11 · `#novedades` desde staging (error)

El script deduplica con `DISTINCT` las novedades de `dbo.stg_canciones_2509` y elimina las que ya existen en `dbo.canciones`. Al ejecutarlo en mi base falla:

```
Msg 208, Level 16, State 1, Line 135
Invalid object name 'dbo.stg_canciones_2509'.
```

La tabla de staging del lote del 25/09 no existe en esta base de datos (se crea en el script de preparación de la clase y no lo ejecuté). Por eso este ejercicio queda **sin resultado**, y el ejercicio 12 (que depende de `#novedades`) tampoco se pudo ejecutar ni capturar. El código de ambos está en [02_tablas_temporales.sql](Parte%201/02_tablas_temporales.sql) pendiente de ejecutar tras crear el staging.

![Ej 11](Parte%201/img/temp-ej11-error-stg.png)

#### Ejercicio 12 · `#novedades_rechazadas`

Depende de el ej 11 por lo que da error

---

## Parte 2 · Procedimientos almacenados

Ejercicios de refuerzo de la sesión de procedimientos almacenados (`usp_*`) sobre `SonoraDB`. Los ejecuté contra el SQL Server local (contenedor Docker `sql2025`) y los resultados de abajo son los obtenidos, que coinciden con los esperados del enunciado.

- [00_punto_de_partida.sql](Parte%202/00_punto_de_partida.sql): deja la base en 43 reproducciones, 10 usuarios, 15 canciones, 9 artistas y el lote del 23/09 en el buzón.
- [01_objetos_teoria.sql](Parte%202/01_objetos_teoria.sql): objetos de la teoría que los ejercicios reutilizan (`usp_top_canciones`, `usp_cifras_periodo`, `resumen_diario`, `log_cargas`). Los reconstruí a partir de los ejemplos 4, 5, 6 y 13 de la sesión.
- [02_ejercicios.sql](Parte%202/02_ejercicios.sql): los 13 ejercicios, en orden.

Capturas en [img/](Parte%202/img/), nombradas `sp-ejNN-*`. Los resultados también van como tablas de texto; los ejercicios 12 (teórico) y 13 (ver nota) no tienen captura de resultados.

Convenciones: procedimientos en `dbo`, prefijo `usp_`, `CREATE OR ALTER` y `SET NOCOUNT ON`. Reproducción **válida** = `Canción` con al menos 30 segundos; semana de análisis = 16/09 a 22/09 de 2026.

### Ejercicio 1 · `usp_usuarios_por_plan`

Procedimiento sin parámetros: `SELECT plan_suscripcion, COUNT(*) ... GROUP BY ... ORDER BY usuarios DESC`.

| plan_suscripcion | usuarios |
| --- | --- |
| Premium | 5 |
| Free | 4 |
| Familiar | 1 |

![Ej 1](Parte%202/img/sp-ej01-usuarios-por-plan.png)

### Ejercicio 2 · `usp_canciones_de_artista`

Recibe `@artista` y devuelve título, duración y fecha de lanzamiento ordenados por fecha. Para `MC Brisa`:

| titulo | duracion_seg | fecha_lanzamiento |
| --- | --- | --- |
| Calle 23 | 190 | 2026-03-15 |
| Perreo Lunar | 176 | 2026-07-01 |
| Galaxia Dembow | 158 | 2026-09-04 |

Para `Los Planetas` (no está en el catálogo) devuelve **un conjunto vacío, sin error**. Desde fuera no se distingue «el artista no existe» de «existe pero no tiene canciones»: ambos casos dan cero filas. Para separarlos habría que comprobar antes con `IF NOT EXISTS (SELECT 1 FROM dbo.artistas WHERE nombre = @artista) THROW 50030, N'El artista no existe.', 1;`.

![Ej 2](Parte%202/img/sp-ej02-canciones-artista.png)

### Ejercicio 3 · Cinco formas de llamar a `usp_top_canciones`

Firma: `@desde`, `@hasta`, `@top = 3`, `@plan = NULL`.

| Llamada | Qué ocurre | Resultado real |
| --- | --- | --- |
| a) `'2026-09-16'` | Falta `@hasta`, que es obligatorio | **Msg 201** (*expects parameter '@hasta', which was not supplied*) |
| b) por nombre, desordenado, `@plan = N'Familiar'` | El orden da igual al llamar por nombre | Sin error, **2 filas** (Galaxia Dembow y Perreo Lunar, 1 reproducción cada una) |
| c) `'2026-09-16', '2026-09-23', N'Free'` | Por posición, el tercer valor es `@top` (int), no `@plan` | **Msg 8114** (*Error converting data type nvarchar to int*) |
| d) `@desde = ..., '2026-09-23'` | Tras un parámetro por nombre, todos los siguientes deben ir por nombre | **Msg 119** |
| e) `'2026-09-23', '2026-09-16'` | Fechas al revés, nadie lo valida | Sin error, **0 filas** |

Tres errores con `Msg` distintos (201, 8114, 119), una llamada con dos filas y otra silenciosa con cero filas. La e) es la peligrosa: devolver vacío sin avisar. Se evitaría con una validación `THROW`, como en el ejercicio 11.

![Ej 3a · falta @hasta (Msg 201)](Parte%202/img/sp-ej03a-falta-hasta.png)

![Ej 3b · por nombre](Parte%202/img/sp-ej03b-por-nombre.png)

![Ej 3c · Msg 8114](Parte%202/img/sp-ej03c-error-tipo.png)

![Ej 3d · Msg 119](Parte%202/img/sp-ej03d-error-posicional.png)

![Ej 3e · fechas al revés, 0 filas](Parte%202/img/sp-ej03e-fechas-al-reves.png)

### Ejercicio 4 · `usp_altas_desde`

Parámetro obligatorio `@desde` y opcional `@pais = NULL` con el patrón `(@pais IS NULL OR pais = @pais)`.

Desde 2026-01-01, sin país:

| nombre_usuario | pais | plan_suscripcion | fecha_alta |
| --- | --- | --- | --- |
| sofi.trap | AR | Familiar | 2026-02-14 |
| vale_indie | AR | Premium | 2026-05-05 |
| dani_dj | CO | Free | 2026-08-30 |
| lucia.m | ES | Premium | 2026-09-01 |
| kiara_perreo | PR | Premium | 2026-09-21 |
| pau.synth | ES | Free | 2026-09-21 |

Solo España (`@pais = 'ES'`): lucia.m (Premium, 2026-09-01) y pau.synth (Free, 2026-09-21).

![Ej 4](Parte%202/img/sp-ej04-altas-desde.png)

### Ejercicio 5 · `usp_actividad_usuario` (parámetros `OUTPUT`)

Devuelve en `@reproducciones` y `@minutos` las cifras de todo el histórico y no emite ninguna tabla. El `SELECT @a = COUNT(*), @b = ...` sin `GROUP BY` siempre produce una fila, aunque no haya coincidencias.

| usuario | reproducciones | minutos |
| --- | --- | --- |
| alexbeats | 6 | 17.3 |
| vale_indie | 0 | 0.0 |
| fantasma | 0 | 0.0 |

**No se puede distinguir** `vale_indie` (existe, sin escuchas válidas) de `fantasma` (no existe): los dos devuelven `0` y `0.0`. Para diferenciarlos haría falta un tercer parámetro de salida (por ejemplo `@existe bit`) o un `THROW` cuando el usuario no exista.

![Ej 5](Parte%202/img/sp-ej05-actividad-output.png)

### Ejercicio 6 · `usp_segmento_usuario`

Si el usuario no existe: `PRINT` y `RETURN 1`. Si existe, calcula los minutos del periodo y los clasifica con `IF ... ELSE IF` encadenados (`>= 10` Intensivo, `>= 6` Habitual, `> 0` Ocasional, resto Sin actividad), devuelve una fila y `RETURN 0`.

Semana de análisis, recogiendo el código de retorno:

| nombre_usuario | minutos | segmento | código de retorno |
| --- | --- | --- | --- |
| lucia.m | 12.1 | Intensivo | 0 |
| marta_rock | 7.2 | Habitual | 0 |
| sofi.trap | 5.6 | Ocasional | 0 |
| vale_indie | 0.0 | Sin actividad | 0 |
| fantasma | (sin resultado) | `Usuario no encontrado: fantasma` | 1 |

![Ej 6](Parte%202/img/sp-ej06-segmento-usuario.png)

### Ejercicio 7 · `usp_cifras_por_dia` (`WHILE` + variable de tabla)

Recorre el periodo día a día, llama a `usp_cifras_periodo` en cada vuelta (calculando antes el día siguiente en una variable, porque `EXEC` no admite `DATEADD`), guarda el resultado en `@cifras` y al final la devuelve ordenada. Los días sin actividad aparecen con 0.

`EXEC dbo.usp_cifras_por_dia @desde = '2026-09-20', @hasta = '2026-09-25';`

| dia | reproducciones | minutos |
| --- | --- | --- |
| 2026-09-20 | 3 | 10.4 |
| 2026-09-21 | 3 | 10.9 |
| 2026-09-22 | 2 | 8.9 |
| 2026-09-23 | 0 | 0.0 |
| 2026-09-24 | 0 | 0.0 |

![Ej 7 · creación del procedimiento](Parte%202/img/sp-ej07-cifras-por-dia-creacion.png)

### Ejercicio 8 · Qué filas devuelve el script con `TRY ... CATCH`

Predicción, confirmada al ejecutarlo: **cuatro filas** (1, 4, 6 y 7).

| paso | texto |
| --- | --- |
| 1 | inicio |
| 4 | en el CATCH |
| 6 | ¿y esta? |
| 7 | fin del script |

Razonamiento:
1. El paso 1 se inserta.
2. El paso 2 intenta insertar `NULL` en una columna `NOT NULL` y falla con el **Msg 515**: el control salta al `CATCH` y el paso 3 **no se ejecuta**.
3. En el `CATCH` se inserta el paso 4.
4. El `IF ERROR_NUMBER() = 2627` es falso (el error es 515), y como no tiene `BEGIN ... END` solo controlaba el paso 5, que se salta.
5. El paso 6 está sangrado como si fuera del `IF`, pero **se ejecuta siempre**.
6. Tras el `CATCH` el script sigue y se inserta el paso 7.

**Si se añade `THROW;` justo antes de `END CATCH;`:** los pasos 4 y 6 siguen insertándose, pero después el error 515 se vuelve a lanzar, no lo captura nadie y **el lote termina**. El paso 7 no se inserta y el `SELECT` final no llega a ejecutarse (la tabla queda con los pasos 1, 4 y 6, pero no se muestra nada).

![Ej 8](Parte%202/img/sp-ej08-try-catch.png)

### Ejercicio 9 · `usp_alta_artista`

Valida con `THROW` (50010 género inexistente, 50011 nombre repetido), calcula `MAX(artista_id) + 1`, inserta y devuelve el id por `OUTPUT`. Se recibe el **nombre** del género y se traduce a `genero_id` dentro del procedimiento.

| Llamada | Resultado |
| --- | --- |
| `Aurora Boreal`, `ES`, `Synthwave` | **Msg 50010**: El género indicado no existe. |
| `Aurora Boreal`, `ES`, `House` | Devuelve `@artista_id = 10` |
| `Aurora Boreal`, `ES`, `House` (otra vez) | **Msg 50011**: Ya existe un artista con ese nombre. |

Fila creada:

| artista_id | nombre | pais | genero_id |
| --- | --- | --- | --- |
| 10 | Aurora Boreal | ES | 11 |

Al terminar se borra el artista (`DELETE ... WHERE nombre = N'Aurora Boreal'`) para conservar el punto de partida.

![Ej 9](Parte%202/img/sp-ej09-alta-artista.png)

### Ejercicio 10 · `usp_baja_usuario`: todo o nada

Se creó `dbo.bajas_usuarios` con un `CHECK` sobre el motivo y la versión de Hugo (con `BEGIN TRAN ... COMMIT` pero sin `XACT_ABORT` ni `TRY ... CATCH`).

**a) Versión de Hugo, motivo `Se ha cansado`.** El `INSERT` falla con el **Msg 547** (el `CHECK` rechaza el motivo), pero un error de restricción solo cancela **esa instrucción**: la transacción sigue abierta, se ejecuta el `DELETE` del usuario y el `COMMIT` confirma. Resultado: se borraron las reproducciones y el usuario, y **no quedó constancia de la baja**.

**c) Versión con la plantilla:** `SET XACT_ABORT ON`, validación previa que lanza el error 50020 antes de abrir la transacción, y `BEGIN TRY / BEGIN TRAN ... COMMIT / END TRY / BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; THROW; END CATCH`. Con el mismo motivo inválido, el `ROLLBACK` deshace los dos `DELETE` y se relanza el error 547: no cambia nada.

**d) Versión con la plantilla, motivo `Solicitud del usuario`:** las tres operaciones se confirman a la vez.

| Apartado | reproducciones | usuarios | bajas |
| --- | --- | --- | --- |
| a) Versión de Hugo, motivo no admitido | 41 | 9 | 0 |
| c) Versión con plantilla, motivo no admitido | 43 | 10 | 0 |
| d) Versión con plantilla, motivo admitido | 41 | 9 | 1 |

Entre los apartados se ejecuta `00_punto_de_partida.sql` para recuperar a `pau.synth` y sus reproducciones (apartado b) y al terminar.

![Ej 10 · tabla bajas_usuarios](Parte%202/img/sp-ej10-tabla-bajas.png)

![Ej 10a · versión de Hugo (Msg 547)](Parte%202/img/sp-ej10a-baja-hugo.png)

![Ej 10c · versión con plantilla (Msg 50020 en validación)](Parte%202/img/sp-ej10c-baja-plantilla.png)

### Ejercicio 11 · `usp_refrescar_resumen_diario` con transacción y log

Cambios respecto a la versión anterior:
- Anota cada ejecución en `dbo.log_cargas`: `INSERT` inicial con estado `En curso` y `SCOPE_IDENTITY()` para localizar la fila.
- La validación del periodo lanza el **error 50001**, **dentro del `TRY`**, para que una llamada inválida también quede registrada.
- `DELETE` + `INSERT` van en una sola transacción, con `SET XACT_ABORT ON`.
- El `CATCH` hace `ROLLBACK` si hay transacción, anota `Error` y el mensaje **después del `ROLLBACK`** (así el log no se deshace) y relanza con `THROW;`.

Las dos últimas filas del log, de la más reciente a la más antigua (primero se llamó con la semana de análisis y luego con las fechas al revés):

| proceso | filas_insertadas | estado | mensaje_error |
| --- | --- | --- | --- |
| usp_refrescar_resumen_diario | NULL | Error | Periodo no válido: @desde debe ser anterior a @hasta. |
| usp_refrescar_resumen_diario | 7 | OK | NULL |

**Sin la transacción**, si el `INSERT` fallara justo después del `DELETE`, el periodo se quedaría **borrado y sin recalcular**: los cuadros de mando verían días sin datos (o la semana vacía) hasta la siguiente ejecución correcta.

![Ej 11](Parte%202/img/sp-ej11-refrescar-resumen.png)

### Ejercicio 12 · Idempotencia de cinco fragmentos

| Fragmento | ¿Idempotente? | Segunda ejecución y arreglo |
| --- | --- | --- |
| A · `INSERT ... SELECT` de las cifras de la semana en `resumen_diario` | **No, arreglar** | La segunda vez choca con la clave primaria `dia`: **Msg 2627**. Arreglo: borrar el periodo antes de insertar, dentro de una transacción (como en el ejercicio 11), o insertar solo los días que no existan |
| B · `UPDATE ... SET duracion_seg = duracion_seg + 5` | **No, arreglar** | Cada ejecución **suma otros 5 s** y las canciones acaban con la duración equivocada, sin error. Arreglo: fijar el valor final (`SET duracion_seg = <valor correcto>`) o registrar que la corrección ya se aplicó y comprobarlo antes |
| C · `UPDATE usuarios SET pais = 'PR' WHERE nombre_usuario = ...` | **Sí** | Asigna un valor absoluto: repetirlo deja el mismo dato |
| D · `DELETE FROM stg_reproducciones_app WHERE fecha_hora < '2026-09-23'` | **Sí** | La segunda vez no encuentra filas que borrar y no cambia nada |
| E · `INSERT` en `log_cargas` con estado `En curso` | **No, y no se debe arreglar** | Cada ejecución añade una fila nueva, y es lo correcto: el log debe dejar un registro por cada ejecución |

### Ejercicio 13 · `usp_cargar_usuarios`

Procedimiento con las cuatro etapas:
1. **Inicio** en `log_cargas` (`En curso`).
2. **Limpieza** en `#altas`: `DISTINCT` (quita el duplicado exacto de `ines_wave`), `NOT EXISTS` contra `usuarios` (quita a `kiara_perreo`, que ya existe) y `CASE` que corrige `Family` a `Familiar`.
3. **Transacción** (con `XACT_ABORT ON`): guarda en `rechazos_altas` las filas sin email (`Email vacío`, se evalúa primero) o con plan fuera de `Free`/`Premium`/`Familiar` (`Plan no reconocido`) y carga el resto en `usuarios`.
4. **Final** en el log con filas leídas, insertadas y rechazadas; el `CATCH` hace `ROLLBACK`, anota el error y lo relanza.

Dos ejecuciones seguidas (la segunda no inserta nada porque las altas buenas ya existen), en orden de ejecución:

| proceso | filas_leidas | filas_insertadas | filas_rechazadas | estado |
| --- | --- | --- | --- | --- |
| usp_cargar_usuarios | 8 | 4 | 2 | OK |
| usp_cargar_usuarios | 8 | 0 | 2 | OK |

Rechazos de la primera ejecución:

| usuario_id | nombre_usuario | motivo |
| --- | --- | --- |
| 13 | rober.mx | Plan no reconocido |
| 14 | cami_ar | Email vacío |

`usuarios` queda con **14 filas** (10 + las 4 altas: `teo.bass`, `ines_wave`, `lola.pop` y `max_techno`). Al terminar se borran con `DELETE FROM dbo.usuarios WHERE usuario_id > 10`.

> Las rechazadas 13 y 14 se vuelven a rechazar en la segunda ejecución (de ahí `filas_rechazadas = 2` otra vez): como nunca llegan a `usuarios`, el procedimiento las vuelve a ver en cada carga.

> La captura del ejercicio 13 muestra Msg 156 / Msg 102: se ejecutó solo un fragmento seleccionado (sin el `GO` del procedimiento), por eso falla. No es el resultado final de la carga.

![Ej 13 · error de sintaxis al ejecutar solo una selección](Parte%202/img/sp-ej13-error-sintaxis.png)

> La captura del ejercicio 13 muestra Msg 156 / Msg 102: se ejecutó solo un fragmento seleccionado (sin el `GO` del procedimiento), por eso falla. No es el resultado final de la carga.
