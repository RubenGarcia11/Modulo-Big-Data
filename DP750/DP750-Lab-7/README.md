# Lab 07 – Ingesta de datos en Unity Catalog (DP-750)

Cuaderno: [07-ingest-data-into-unity-catalog.ipynb](07-ingest-data-into-unity-catalog.ipynb)
Enunciado: <https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/07-ingest-data-into-unity-catalog.html>

**Escenario:** Solaris Energy (plantas solares y eólicas en Europa) necesita ingerir lecturas de paneles y eventos de turbinas en una arquitectura bronze/silver.
**Requisitos:** workspace Databricks Premium con Unity Catalog, privilegio `CREATE CATALOG`, cómputo Serverless.

## Modelo

```
solaris_lab
├── bronze
│   ├── raw_files (volumen)       solar_readings.csv · turbine_events.csv · incoming/ · schema/ · checkpoint/
│   ├── solar_readings            carga batch con PySpark
│   ├── turbine_events            carga incremental con COPY INTO
│   └── solar_readings_stream     ingesta continua con Auto Loader
└── silver
    └── daily_solar_production    CTAS agregada por día y sitio
```

## Pasos

| Ej. | Qué se hace | Clave |
|---|---|---|
| 1 | Crear catálogo, esquemas `bronze`/`silver` y volumen `raw_files`; escribir los CSV de ejemplo | Código proporcionado |
| 2 | Ingesta batch del CSV de lecturas solares | `spark.read` con `header` e `inferSchema`; `saveAsTable` en modo `overwrite` |
| 3 | Ingesta de eventos de turbinas | `CREATE TABLE ... USING DELTA` con tipos explícitos y `COPY INTO` con `FORMAT_OPTIONS` |
| 3 | Comprobar idempotencia | Repetir `COPY INTO`: el conteo sigue en 20 |
| 3 | Tabla silver con CTAS | `CREATE OR REPLACE TABLE ... AS SELECT`; `SUM(CASE WHEN status='Normal' ...)` y `COUNT(CASE WHEN status='Fault' ...)` |
| 4 | Auto Loader sobre `incoming/` | `readStream` con `cloudFiles`, `inferColumnTypes`, `schemaLocation`; `writeStream` con `checkpointLocation`, `trigger(availableNow=True)` y `toTable` |

## Resultados esperados

- `solar_readings`: 35 filas, 3 con `status = 'Fault'` (panel P-ES-004 en las lecturas de 2025-06-01).
- `turbine_events`: 20 filas, también tras repetir `COPY INTO`.
- `daily_solar_production`: una fila por fecha y sitio, con `total_power_kw` solo de lecturas `Normal`.
- `solar_readings_stream`: 15 filas (3 ficheros × 5), sin duplicados al relanzar.

## Conceptos

- **Arquitectura medallion:** bronze guarda el dato tal como llega; silver lo limpia y agrega.
- **Volumen gestionado:** zona de aterrizaje de ficheros bajo Unity Catalog.
- **`COPY INTO`:** carga incremental e idempotente; recuerda qué ficheros ya cargó.
- **CTAS:** crea una tabla a partir del resultado de una consulta.
- **Auto Loader (`cloudFiles`):** detecta ficheros nuevos y los procesa una sola vez gracias al checkpoint.
- **`trigger(availableNow=True)`:** procesa todo lo pendiente y se detiene; útil en jobs programados.
