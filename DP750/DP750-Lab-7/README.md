# Laboratorio 7: Ingesta de datos en Unity Catalog

Guía original: [07-ingest-data-into-unity-catalog](https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/07-ingest-data-into-unity-catalog.html)
Notebook: [07-ingest-data-into-unity-catalog.ipynb](07-ingest-data-into-unity-catalog.ipynb)

**Escenario:** Solaris Energy (plantas solares y eólicas en Europa) ingiere lecturas de paneles y eventos de turbinas en una arquitectura bronze/silver.
**Requisitos:** workspace Databricks Premium con Unity Catalog, privilegio `CREATE CATALOG` y cómputo **Serverless**.

> En las capturas el catálogo se llama `solaris_lab_ruben`; aquí se usa `solaris_lab` como en la guía.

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

![Notebook](img/01-NOTEBOOK-EJERCICIO-1.png)

## Ejercicio 1: Estructura de Unity Catalog

El código de preparación viene dado. Crea el catálogo con la ubicación de almacenamiento heredada del catálogo por defecto:

![Catálogo](img/02-CREAR-CATALOGO.png)

Después crea los esquemas `bronze` y `silver` y el volumen gestionado `raw_files`, zona de aterrizaje de los CSV:

```sql
CREATE SCHEMA IF NOT EXISTS solaris_lab.bronze COMMENT 'Raw ingested data — unmodified, as received from field systems';
CREATE SCHEMA IF NOT EXISTS solaris_lab.silver COMMENT 'Cleansed and enriched data — ready for analytics and reporting';
CREATE VOLUME IF NOT EXISTS solaris_lab.bronze.raw_files COMMENT 'Landing zone for raw CSV files from SCADA systems and field sensors';
```

![Esquemas y volumen](img/03-ESQUEMAS-VOLUMEN.png)

Se escriben `solar_readings.csv` y `turbine_events.csv` en el volumen:

![CSV en el volumen](img/04-ESCRITURA-CSV-VOLUMEN.png)

## Ejercicio 2: Ingesta batch con PySpark

Lectura del CSV con cabecera e inferencia de esquema:

```python
df_solar = (
    spark.read
    .format("csv")
    .option("header", "true")
    .option("inferSchema", "true")
    .load("/Volumes/solaris_lab/bronze/raw_files/solar_readings.csv")
)
```

![Lectura](img/05-LECTURA-CSV-DATAFRAME.png)

El esquema inferido confirma que `power_kw` y `temperature_c` son `double` y `irradiance_w_m2` es `integer`; `reading_timestamp` se infiere como `timestamp`.

```python
df_solar.printSchema()
display(df_solar)
```

![Esquema y muestra](img/06-ESQUEMA-Y-MUESTRA.png)

Escritura como tabla Delta gestionada en modo `overwrite`:

```python
df_solar.write.mode("overwrite").saveAsTable("solaris_lab.bronze.solar_readings")
```

![Escritura](img/07-ESCRITURA-TABLA-SOLAR.png)

Verificación: la tabla tiene 35 filas y 3 con `status = 'Fault'`, todas del panel P-ES-004.

```sql
SELECT COUNT(*) AS total_rows FROM solaris_lab.bronze.solar_readings;
SELECT COUNT(*) AS fault_rows FROM solaris_lab.bronze.solar_readings WHERE status = 'Fault';
```

![Verificación de fallos](img/08-VERIF-FALLOS.png)

## Ejercicio 3: Ingesta con SQL

Tabla de destino con tipos explícitos (`COPY INTO` exige que exista):

```sql
CREATE TABLE IF NOT EXISTS solaris_lab.bronze.turbine_events (
  event_id STRING, turbine_id STRING, site_id STRING, event_timestamp TIMESTAMP,
  event_type STRING, severity STRING, description STRING, resolved BOOLEAN
) USING DELTA;
```

![Tabla de turbinas](img/09-CREAR-TABLA-TURBINAS.png)

Carga con `COPY INTO`: 20 filas insertadas.

```sql
COPY INTO solaris_lab.bronze.turbine_events
FROM '/Volumes/solaris_lab/bronze/raw_files/turbine_events.csv'
FILEFORMAT = CSV
FORMAT_OPTIONS ('header' = 'true', 'inferSchema' = 'true')
COPY_OPTIONS ('mergeSchema' = 'true');
```

![COPY INTO](img/10-COPY-INTO.png)

**Idempotencia.** Conteo antes, `COPY INTO` repetido y conteo después. La segunda ejecución inserta 0 filas porque el fichero ya estaba cargado, y el total sigue siendo 20.

![Conteo antes](img/11-CONTEO-ANTES.png)

![COPY INTO repetido](img/12-COPY-INTO-REPETIDO.png)

![Conteo después](img/13-CONTEO-DESPUES.png)

**Tabla silver con CTAS.** La potencia total suma solo las lecturas `Normal`, y los fallos se cuentan aparte:

```sql
CREATE OR REPLACE TABLE solaris_lab.silver.daily_solar_production AS
SELECT
  CAST(reading_timestamp AS DATE) AS reading_date,
  site_id,
  SUM(CASE WHEN status = 'Normal' THEN power_kw ELSE 0 END) AS total_power_kw,
  AVG(irradiance_w_m2) AS avg_irradiance,
  COUNT(CASE WHEN status = 'Fault' THEN 1 END) AS fault_count
FROM solaris_lab.bronze.solar_readings
GROUP BY CAST(reading_timestamp AS DATE), site_id;
```

![CTAS](img/14-CTAS-SILVER.png)

Resultado: 3 filas (una por fecha y sitio). El único sitio con fallos es SITE_ES_001 el 2025-06-01, con 3.

![Resumen silver](img/15-CONSULTA-SILVER.png)

## Ejercicio 4: Auto Loader

Se simulan tres ficheros de 5 lecturas cada uno en `incoming/`:

![Ficheros wave](img/16-ARCHIVOS-INCOMING.png)

Lectura en streaming con `cloudFiles`, tipos inferidos y ubicación del esquema:

```python
df_autoloader = (
    spark.readStream
    .format("cloudFiles")
    .option("cloudFiles.format", "csv")
    .option("header", "true")
    .option("cloudFiles.inferColumnTypes", "true")
    .option("cloudFiles.schemaLocation", "/Volumes/solaris_lab/bronze/raw_files/schema")
    .load("/Volumes/solaris_lab/bronze/raw_files/incoming/")
)
```

![Lectura](img/17-AUTOLOADER-LECTURA.png)

Escritura con checkpoint y `trigger(availableNow=True)`, que procesa lo pendiente y se detiene:

```python
query = (
    df_autoloader.writeStream
    .option("checkpointLocation", "/Volumes/solaris_lab/bronze/raw_files/checkpoint")
    .trigger(availableNow=True)
    .toTable("solaris_lab.bronze.solar_readings_stream")
)
query.awaitTermination()
```

![Escritura](img/18-AUTOLOADER-ESCRITURA.png)

Verificación: se esperan 15 filas, y no se duplican al relanzar la celda de escritura.

```sql
SELECT COUNT(*) AS total_rows FROM solaris_lab.bronze.solar_readings_stream;
SELECT * FROM solaris_lab.bronze.solar_readings_stream ORDER BY reading_timestamp;
```

![Verificación](img/19-VERIF-STREAM.png)

## Conceptos

- **Arquitectura medallion:** bronze guarda el dato tal como llega; silver lo limpia y agrega.
- **Volumen gestionado:** zona de aterrizaje de ficheros bajo Unity Catalog.
- **`COPY INTO`:** carga incremental e idempotente; recuerda qué ficheros ya cargó.
- **CTAS:** crea una tabla a partir del resultado de una consulta.
- **Auto Loader (`cloudFiles`):** detecta ficheros nuevos y los procesa una sola vez gracias al checkpoint.
- **`trigger(availableNow=True)`:** procesa todo lo pendiente y se detiene; útil en jobs programados.
