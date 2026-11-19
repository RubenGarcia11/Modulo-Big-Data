# StreamFlow con dbt + DuckDB

```text
raw_streams (13) → stg_streams (12) → int_valid_streams (10) → artist_metrics → tests (7 ✔)
```

## 0. Instalación y configuración

```bash
dbt --version
dbt debug --project-dir . --profiles-dir .
```

![dbt version](img/01_dbt_version.png)
![dbt debug](img/02_dbt_debug.png)

`All checks passed!`: dbt 1.12.7 + adaptador duckdb 1.11.1, conexión OK.

## 1. Seed

```bash
dbt seed --profiles-dir .
dbt show --select raw_streams --profiles-dir . --limit -1
```

![dbt seed](img/03_dbt_seed.png)

### Captura 1 · raw_streams

![raw_streams](img/04_raw_streams.png)

**Dos problemas de calidad:** espacios y mayúsculas inconsistentes (` Nova Echo `, `MOBILE`) y una fila sin artista (P013). No se tratan igual: el primero se **corrige** (`trim`, `upper/lower`); el segundo se **descarta** porque no se puede atribuir a nadie.

## 2. Staging · stg_streams (13 → 12 filas)

```bash
dbt run --select stg_streams --profiles-dir .
dbt show --select stg_streams --profiles-dir . --limit -1
```

### Captura 2 · stg_streams

![stg_streams](img/05_stg_streams.png)

**Eliminamos P013** (sin artista, inútil para las métricas). **Conservamos país/dispositivo desconocido** porque la reproducción es válida; se etiqueta como `UNKNOWN`/`unknown` en vez de perder el dato.

## 3. Intermediate · int_valid_streams (12 → 10 filas)

```bash
dbt run --select int_valid_streams --profiles-dir .
dbt show --inline "select play_id, artist, track, played_seconds, track_duration_s, completion_pct from {{ ref('int_valid_streams') }}" --profiles-dir . --limit -1
```

### Captura 3 · int_valid_streams

![int_valid_streams](img/06_int_valid_streams.png)

**Desaparecen P002 (25 s) y P007 (12 s)**: duran menos de 30 s, no cuentan como reproducción válida. `completion_pct` es el **% de la canción escuchado** (`played_seconds / track_duration_s × 100`).

## 4. Mart · artist_metrics

```bash
dbt run --select artist_metrics --profiles-dir .
dbt show --select artist_metrics --profiles-dir . --limit -1
```

### Captura 4 · artist_metrics

![artist_metrics](img/07_artist_metrics.png)

**Diferencia:** las capas anteriores tienen una fila por reproducción; esta tiene una fila por artista (agregada, materializada como tabla). Es más útil para **usuarios de negocio/analistas** que comparan artistas.

## 5. Pipeline completo

```bash
dbt run --profiles-dir .
```

![dbt run](img/08_dbt_run_completo.png)

**¿Cómo sabe dbt el orden?** Por `ref()`: cada `ref` crea una dependencia y dbt construye un grafo (DAG) que ejecuta en el orden correcto.

## 6. Tests

```bash
dbt test --profiles-dir .
```

### Captura 5 · dbt test

![dbt test](img/09_dbt_test.png)

`PASS=7 ERROR=0`. **Que pasen no significa que los datos sean perfectos:** dbt solo verifica las reglas que hemos definido (unicidad, no nulos, valores permitidos, `completion_pct` entre 0 y 100). Lo que no testeamos, no se comprueba.
