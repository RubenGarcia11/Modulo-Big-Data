# Caso práctico · StreamFlow con dbt + DuckDB

Tiempo orientativo del ejercicio: **15 minutos**, una vez que dbt esté instalado.

> En estos ordenadores DuckDB ya está disponible, pero **dbt no viene instalado**.

## 0. Instalar dbt y comprobar la configuración

```powershell
python -m pip install dbt
dbt --version
```

Si Windows dice que `dbt` no se reconoce, busca en el mensaje de instalación la ruta que termina en `Scripts`, añádela al **PATH** de Windows, cierra y vuelve a abrir PowerShell o VS Code y comprueba:

```powershell
dbt --version
where.exe dbt
```

Abre una terminal dentro de `caso-practico/` y ejecuta:

```powershell
dbt debug --project-dir . --profiles-dir .
```

Debe terminar con:

```text
All checks passed!
```

`--profiles-dir .` indica a dbt que busque `profiles.yml` en la carpeta actual.

---

## 1. Cargar la seed

```powershell
dbt seed --profiles-dir .
dbt show --select raw_streams --profiles-dir . --limit -1
```

Hay 13 registros y algunos problemas intencionados: espacios, mayúsculas/minúsculas distintas, valores vacíos, una fila sin artista y reproducciones demasiado cortas.

### Captura 1 · raw_streams

**Pregunta:** menciona dos problemas de calidad que encuentres. ¿Los tratarías de la misma manera?

---

## 2. Crear staging

Crea `models/staging/stg_streams.sql`:

```sql
{{ config(materialized='view') }}

select
    trim(play_id) as play_id,
    trim(user_id) as user_id,
    trim(track_id) as track_id,
    trim(artist) as artist,
    trim(track) as track,
    cast(track_duration_s as integer) as track_duration_s,
    cast(played_seconds as integer) as played_seconds,
    coalesce(nullif(upper(trim(country)), ''), 'UNKNOWN') as country,
    coalesce(nullif(lower(trim(device)), ''), 'unknown') as device,
    cast(played_at as timestamp) as played_at
from {{ ref('raw_streams') }}
where artist is not null
  and trim(artist) <> ''
```

```powershell
dbt run --select stg_streams --profiles-dir .
dbt show --select stg_streams --profiles-dir . --limit -1
```

Debes pasar de **13 a 12 filas**.

### Captura 2 · stg_streams

**Pregunta:** ¿qué dato eliminamos y por qué? ¿Por qué sí conservamos país o dispositivo desconocido?

---

## 3. Crear intermediate

Crea `models/intermediate/int_valid_streams.sql`:

```sql
{{ config(materialized='view') }}

select
    *,
    round(
        100.0 * played_seconds / track_duration_s,
        1
    ) as completion_pct
from {{ ref('stg_streams') }}
where played_seconds >= 30
  and played_seconds <= track_duration_s
```

```powershell
dbt run --select int_valid_streams --profiles-dir .
dbt show --inline "select play_id, artist, track, played_seconds, track_duration_s, completion_pct from {{ ref('int_valid_streams') }}" --profiles-dir . --limit -1
```

Debes pasar de **12 a 10 filas**.

### Captura 3 · int_valid_streams

**Pregunta:** ¿qué dos reproducciones desaparecieron? Explica qué representa `completion_pct`.

---

## 4. Crear el mart

Crea `models/marts/artist_metrics.sql`:

```sql
{{ config(materialized='table') }}

select
    artist,
    count(*) as valid_plays,
    count(distinct user_id) as unique_listeners,
    round(sum(played_seconds) / 60.0, 2) as total_listening_minutes,
    round(avg(completion_pct), 1) as avg_completion_pct
from {{ ref('int_valid_streams') }}
group by artist
order by valid_plays desc, artist
```

```powershell
dbt run --select artist_metrics --profiles-dir .
dbt show --select artist_metrics --profiles-dir . --limit -1
```

### Captura 4 · artist_metrics

**Pregunta:** ¿qué diferencia ves entre esta tabla y las capas anteriores? ¿Para qué usuario sería más útil?

---

## 5. Ejecutar el pipeline completo

```powershell
dbt run --profiles-dir .
```

**Pregunta para pensar:** ¿cómo sabe dbt qué modelo ejecutar primero? Pista: `ref()`.

---

## 6. Añadir tests

Crea `models/schema.yml`:

```yaml
version: 2

models:
  - name: stg_streams
    columns:
      - name: play_id
        data_tests:
          - unique
          - not_null
      - name: artist
        data_tests:
          - not_null
      - name: device
        data_tests:
          - accepted_values:
              arguments:
                values:
                  - mobile
                  - desktop
                  - tv
                  - unknown

  - name: artist_metrics
    columns:
      - name: artist
        data_tests:
          - unique
          - not_null
```

Crea `tests/assert_completion_pct_valid.sql`:

```sql
select *
from {{ ref('int_valid_streams') }}
where completion_pct < 0
   or completion_pct > 100
```

```powershell
dbt test --profiles-dir .
```

### Captura 5 · dbt test

**Pregunta:** si los tests pasan, ¿significa que los datos son perfectos? ¿Qué está comprobando realmente dbt?

---

# Entrega

Entrega 5 capturas con una respuesta breve debajo de cada una:

1. `raw_streams`
2. `stg_streams`
3. `int_valid_streams`
4. `artist_metrics`
5. `dbt test`

## Resultado esperado

```text
raw_streams          13 filas
      ↓
stg_streams          12 filas
      ↓
int_valid_streams    10 filas
      ↓
artist_metrics
      ↓
tests
```
