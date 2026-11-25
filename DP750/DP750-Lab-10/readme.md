# Laboratorio 10: Diseñar e implementar pipelines de datos

Guía: [10-design-implement-data-pipelines](https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/10-design-implement-data-pipelines.html) · Cuaderno resuelto: [10-design-implement-data-pipelines.ipynb](10-design-implement-data-pipelines.ipynb)

Pipeline medallion (Bronze → Silver → Gold) de reservas hoteleras (GlobStay), orquestado con un Lakeflow Job que incluye dependencias, reintentos, notificaciones y una rama If/else. Se ejecuta en Serverless.

```
hospitality_lab_ruben
├── bronze.bookings_bronze        16 filas en crudo
├── silver.bookings_silver        11 filas limpias
└── gold.property_performance / gold.channel_performance
```

## Preparación

Workspace recreado con el script del Lab 00 desde Cloud Shell:

```bash
curl -sL https://raw.githubusercontent.com/MicrosoftLearning/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/refs/heads/main/Instructions/Labs/00-setup.sh | bash -s francecentral
```

![Cloud Shell](img/00-CLOUDSHELL-SETUP.jpg)

Importa el cuaderno: **Workspace → ⋮ → Import → File**. Luego selecciona cómputo **Serverless**.

![Importar](img/01-IMPORTAR-CUADERNO.jpg)

> El cuaderno incluye un widget `layer` (`all`, `bronze`, `silver`, `gold`, `quality`, `alert`, `proceed`). Con `all` ejecuta todo el cuaderno. En el job, cada tarea ejecuta solo su capa.

## Parte 1: Cuaderno

### Ej. 1: Bronze

```python
raw_df.write.mode("overwrite").saveAsTable(f"{catalog}.bronze.bookings_bronze")
```

![Catálogo](img/02-CATALOGO-ESQUEMAS.jpg)
![Datos raw](img/03-DATOS-RAW.jpg)
![Bronze](img/04-BRONZE.jpg)

### Ej. 2: Silver (16 → 11 filas)

```python
silver_df = (spark.table(bronze_table)
    .dropDuplicates(["booking_id"])                        # B001 duplicada
    .filter(col("room_type").isNotNull())                  # B005
    .withColumn("check_in_date",  to_date("check_in_date"))
    .withColumn("check_out_date", to_date("check_out_date"))
    .filter(col("check_out_date") > col("check_in_date"))  # B006
    .filter(col("rate_per_night") > 0))                    # B007, B012
```

![Silver](img/05-SILVER.jpg)

### Ej. 3: Gold

```sql
CREATE OR REPLACE TABLE hospitality_lab_ruben.gold.property_performance AS
SELECT property_id, property_name, COUNT(*) AS confirmed_bookings,
       SUM(DATEDIFF(check_out_date, check_in_date)) AS total_nights,
       SUM(DATEDIFF(check_out_date, check_in_date) * rate_per_night) AS total_revenue
FROM hospitality_lab_ruben.silver.bookings_silver
WHERE booking_status = 'confirmed'
GROUP BY property_id, property_name ORDER BY total_revenue DESC;
```

![Property performance](img/06-GOLD-PROPERTY.jpg)

`channel_performance` usa la misma consulta agrupada por `channel`, con `ROUND(AVG(...), 2) AS avg_revenue_per_booking`. Resultado: ota 3489 · corporate 2820 · direct 1805.

![Channel performance](img/07-GOLD-CHANNEL.jpg)

### Ej. 4: Gestión de errores

```python
def safe_read_table(table_name):
    try:
        df = spark.table(table_name)
        df.columns          # en Serverless spark.table es lazy: sin esto el error escapa del try
        return df
    except PySparkException as e:
        if e.getErrorClass() == "TABLE_OR_VIEW_NOT_FOUND":
            print(f"⚠️ Table '{table_name}' not found")
            return None
        raise
```

![safe_read_table](img/08-SAFE-READ-TABLE.jpg)

`report_pipeline_outcome()` construye el mensaje `SUCCESS: …` o `FAILED: …` y llama a `dbutils.notebook.exit(message)` fuera del `try`.

![notebook.exit](img/09-NOTEBOOK-EXIT.jpg)

### Ej. 5: Parámetros y task values

```python
dbutils.widgets.text("booking_status", "confirmed", "Booking Status Filter")  # → 10 reservas
dbutils.jobs.taskValues.set(key="silver_record_count", value=11)
dbutils.jobs.taskValues.set(key="properties_processed", value=["P01", ..., "P05"])
```

![Widget](img/10-WIDGET-BOOKING-STATUS.jpg)
![Task values](img/11-TASK-VALUES.jpg)

## Parte 2: Lakeflow Job `GlobStay Booking Pipeline`

| Tarea | Depende de | Parámetro | Extra |
|---|---|---|---|
| `ingest_bronze` | — | `layer=bronze` | |
| `clean_silver` | `ingest_bronze` | `layer=silver` | 2 reintentos, 60 s |
| `aggregate_gold` | `clean_silver` | `layer=gold` | |

Todas las tareas usan el mismo cuaderno y Serverless. La notificación **On failure** va por email.

![Tarea](img/12-TAREA-INGEST-BRONZE.jpg)
![Retry](img/13-RETRY-POLICY.jpg)
![clean_silver](img/14-TAREA-CLEAN-SILVER.jpg)
![aggregate_gold](img/15-TAREA-AGGREGATE-GOLD.jpg)
![DAG](img/16-DAG-3-TAREAS.jpg)
![Notificaciones](img/17-NOTIFICACIONES.jpg)

**Run now**: las 3 tareas terminan bien en 1 min 12 s. En `clean_silver` se ven los task values y la salida `Notebook exited: SUCCESS: Processed 11 records…`.

![Runs](img/18-JOB-RUNS.jpg)
![Run](img/19-JOB-RUN-GRAPH.jpg)
![Task values job](img/20-CLEAN-SILVER-TASK-VALUES.jpg)
![Exit](img/21-CLEAN-SILVER-EXIT.jpg)

## Ejercicio If/else

| Tarea | Tipo | Depende de | Config |
|---|---|---|---|
| `check_quality` | Notebook | `clean_silver` | `layer=quality` → `rejected_records` |
| `quality_gate` | If/else | `check_quality` | `{{tasks.check_quality.values.rejected_records}} > 5` |
| `alert_data_issues` | Notebook | `quality_gate (true)` | `layer=alert` |
| `proceed_gold` | Notebook | `quality_gate (false)` | `layer=proceed` |

![quality_gate](img/22-QUALITY-GATE.jpg)
![DAG If/else](img/23-DAG-IF-ELSE.jpg)

Hay 5 filas rechazadas y `5 > 5` es falso, así que se ejecuta `proceed_gold` y `alert_data_issues` queda *Excluded*.

![Run If/else](img/24-RUN-IF-ELSE.jpg)
![rejected_records](img/25-CHECK-QUALITY-TASK-VALUE.jpg)

**`try/except` frente a If/else:** `try/except` gestiona fallos técnicos *dentro* de una tarea. If/else decide *qué tareas* se ejecutan según una métrica (task value), y el resultado queda visible en el DAG.

## Notas

- Al escribir `{{` en la condición, el editor añade `}}` automáticamente: borra las sobrantes.
- La rama false hay que elegirla a mano: `quality_gate (false)`.
- Limpieza: `DROP CATALOG hospitality_lab_ruben CASCADE;`, borrar el job y `az group delete -n rg-dp750`.
