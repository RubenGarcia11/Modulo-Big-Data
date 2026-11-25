# Laboratorio 11: Implementar Lakeflow Jobs

Guía: [11-implement-lakeflow-jobs](https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/11-implement-lakeflow-jobs.html) · Cuaderno: [11-implement-lakeflow-jobs.ipynb](11-implement-lakeflow-jobs.ipynb)

Pipeline medallion (Bronze → Silver → Gold) de registros de llamadas (CDR) de TelConnect, orquestado con un Lakeflow Job. El job tiene una tarea de cuaderno y otra SQL, un parámetro dinámico, triggers, notificaciones, reintentos y timeout. Se ejecuta en Serverless.

```
telconnect_lab_ruben
├── bronze.raw_uploads (volumen)    telecom_cdrs.csv
├── bronze.cdr_bronze               30 filas en crudo
├── silver.cdr_silver               29 filas limpias
└── gold.network_summary            11 filas (región × tipo de red)
```

> El catálogo `telconnect_lab` ya existía en el metastore compartido y pertenecía a otro usuario (`PERMISSION_DENIED: User does not have USE CATALOG`). Por eso, igual que en el Lab 10, se usa el sufijo `_ruben`. Se cambió con **Edit → Replace** en el cuaderno (16 apariciones).

## Preparación

Se reutiliza el workspace `adb-dp750` del Lab 00. Importa el cuaderno: **Workspace → ⋮ → Import → URL**:

```
https://raw.githubusercontent.com/MicrosoftLearning/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/refs/heads/main/Allfiles/11-implement-lakeflow-jobs.ipynb
```

Luego selecciona el cómputo **Serverless**.

![Importar](img/01-IMPORTAR-CUADERNO.jpg)

## Parte 1: Cuaderno

El cuaderno ya viene resuelto (celdas ✅ *Provided*). **Run all**: se ejecutan las 11 celdas sin errores.

### Ej. 1: Catálogo y parámetro

```python
dbutils.widgets.text("processing_date", str(datetime.date.today()), "Processing Date (YYYY-MM-DD)")
spark.sql(f"CREATE CATALOG IF NOT EXISTS {catalog} MANAGED LOCATION '{storage_root}' ...")
```

![Catálogo](img/02-CATALOGO-ESQUEMAS.jpg)

### Ej. 2: Bronze

Se crea el volumen `raw_uploads`, se descarga `telecom_cdrs.csv` y se carga con un esquema explícito. Resultado: 30 registros.

![Volumen](img/03-VOLUMEN-CSV.jpg)
![Datos raw](img/04-DATOS-RAW.jpg)
![Bronze](img/05-BRONZE.jpg)

### Ej. 3: Silver (30 → 29 filas)

```python
silver_df = (bronze_df
    .filter(col("duration_seconds") >= 0)                                                # CDR010 (-240)
    .filter(~(col("call_type").isin("VOICE", "DATA") & col("callee_msisdn").isNull()))
    .filter(~((col("call_type") == "VOICE") & (col("call_status") == "COMPLETED") & (col("duration_seconds") == 0)))
    .filter(col("call_type").isin("VOICE", "DATA", "SMS")))
```

Solo se descarta CDR010. CDR007 tiene `callee` nulo, pero es un SMS, así que se mantiene. Las llamadas VOICE con duración 0 no están en estado `COMPLETED`.

![Silver](img/06-SILVER.jpg)

### Ej. 4: Gold

Agregado por `region` y `network_type`: `total_calls`, `completed_calls`, `drop_rate_pct`, `avg_voice_duration_sec` y `total_data_mb`. Resultado: 11 filas. La tasa de cortes más alta es Groningen 4G (50 %).

![Gold](img/07-GOLD.jpg)

### Ej. 5: Cuaderno listo para el job

```python
dbutils.jobs.taskValues.set(key="gold_row_count", value=gold_row_count)
dbutils.notebook.exit(json.dumps({"status": "success", "processing_date": processing_date, "gold_rows": gold_row_count}))
```

![notebook.exit](img/08-NOTEBOOK-EXIT.jpg)

## Parte 2: Lakeflow Job `TelConnect CDR Pipeline`

### Ej. 1: Job con la tarea del cuaderno

| Tarea | Tipo | Origen | Cómputo |
|---|---|---|---|
| `process_cdrs` | Notebook | Workspace → `11-implement-lakeflow-jobs` | Serverless |

Parámetro de job `processing_date` = `{{job.trigger.time.iso_date}}`. Es la fecha (YYYY-MM-DD) en que se dispara el run, el mismo formato que el valor por defecto del widget. El parámetro se envía automáticamente a la tarea (*pushed down*).

![Tarea](img/09-TAREA-PROCESS-CDRS.jpg)
![Parámetro](img/10-JOB-PARAMETER.jpg)

Con **Run now**, la tarea termina bien en 53 s.

![Primer run](img/11-PRIMER-RUN.jpg)

### Ej. 2: Tarea SQL

El tipo *SQL query* no admite SQL inline, así que primero se guarda la consulta en el SQL Editor como `summarize_gold_query`, con el warehouse *Serverless Starter Warehouse*:

```sql
SELECT region, network_type, total_calls, drop_rate_pct
FROM telconnect_lab_ruben.gold.network_summary
ORDER BY drop_rate_pct DESC;
```

![Query](img/12-SQL-QUERY.jpg)

| Tarea | Tipo | Depende de | Run if |
|---|---|---|---|
| `summarize_gold` | SQL query → `summarize_gold_query` | `process_cdrs` | All succeeded |

![summarize_gold](img/13-TAREA-SUMMARIZE-GOLD.jpg)
![DAG](img/14-DAG-2-TAREAS.jpg)

### Ej. 3: Trigger *File arrival*

- Storage location: `/Volumes/telconnect_lab_ruben/bronze/raw_uploads/`
- Wait after last change: `00h 01m` (60 s). Así, varios ficheros que llegan seguidos se agrupan en un único run.

![File arrival](img/15-TRIGGER-FILE-ARRIVAL.jpg)
![File arrival activo](img/16-FILE-ARRIVAL-ACTIVO.jpg)

### Ej. 4: Programación nocturna

Se borra el trigger *File arrival* (**Delete**) y se añade uno *Scheduled* → **Advanced** → **Show cron syntax**:

```
0 0 2 * * ?    →  seg 0 · min 0 · hora 2 · cualquier día · cualquier mes · cualquier día de la semana
```

Zona horaria: `Europe/Amsterdam`. El panel muestra *At 02:00 AM (UTC+01:00 — Europe/Amsterdam) DST*: el desfase con UTC cambia con el horario de verano.

![Cron](img/17-TRIGGER-CRON.jpg)
![Schedule](img/18-SCHEDULE-ACTIVO.jpg)

### Ej. 5: Notificaciones de fallo

- **Job**: email → *Failure*.
- **Tarea `process_cdrs`**: email → *Failure*, con **Mute notifications until the last retry**. Así no llega un aviso por cada reintento, solo si falla el último.

![Notificación job](img/19-NOTIF-JOB.jpg)
![Notificación tarea](img/20-NOTIF-TAREA.jpg)

### Ej. 6: Reintentos y timeout

| Ajuste | Valor |
|---|---|
| Retries | 2 (3 intentos en total), 60 s entre intentos |
| Run duration · Warning | 20 min |
| Run duration · Timeout | 30 min |

> En Serverless, la tarea trae por defecto *"Immediately, at most 3x"* gracias a la **serverless auto-optimization**. Se desactivó para que se aplique exactamente la política del lab (2 × 60 s).

El timeout hace que una tarea colgada falle de forma limpia, y entonces pueden entrar los reintentos.

![Retry](img/21-RETRY-POLICY.jpg)
![Thresholds](img/22-METRIC-THRESHOLDS.jpg)
![Resumen tarea](img/23-PROCESS-CDRS-RESUMEN.jpg)

### Ej. 7: Ejecutar y monitorizar

**Run now** → pestaña **Runs**. `process_cdrs` se ejecuta mientras `summarize_gold` queda *Blocked*. Después ambas terminan en **Succeeded**, en 1 min 3 s en total.

![Run en curso](img/24-RUN-EN-CURSO.jpg)
![Run OK](img/25-RUN-SUCCEEDED.jpg)

En el run de `process_cdrs` aparecen el parámetro resuelto `processing_date = 2026-11-25`, el task value `gold_row_count = 11` y la salida `Notebook exited: {"status": "success", ...}`.

![Parámetro y task values](img/26-PARAM-TASK-VALUES.jpg)
![Exit](img/27-PROCESS-CDRS-EXIT.jpg)

`summarize_gold` devuelve las 11 filas de Gold ordenadas por `drop_rate_pct`.

![Resultado SQL](img/28-SUMMARIZE-GOLD-RESULT.jpg)

## Notas

- `telconnect_lab` estaba ocupado en el metastore compartido, así que se usó `telconnect_lab_ruben`.
- Los campos de duración (*Wait after last change*, *Metric thresholds*) son segmentados: hay que hacer clic en el segmento de minutos y escribir el número.
- Al lanzar *Run now*, el job activa **Performance optimized**.
- Limpieza: pausar o borrar el trigger de las 02:00 y el job, `DROP CATALOG telconnect_lab_ruben CASCADE;` y, al acabar el curso, `az group delete -n rg-dp750`.
