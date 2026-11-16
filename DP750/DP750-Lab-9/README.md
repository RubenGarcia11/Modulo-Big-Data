# Laboratorio 9: Implementar y gestionar restricciones de calidad de datos en Unity Catalog

Guía original: [09-implement-manage-data-quality-constraints-unity-catalog](https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/09-implement-manage-data-quality-constraints-unity-catalog.html)

Archivos de esta carpeta:
- Cuaderno resuelto: [09-implement-manage-data-quality-constraints-unity-catalog.ipynb](09-implement-manage-data-quality-constraints-unity-catalog.ipynb) (setup + consultas de los ejercicios 2 y 6)
- Pipeline resuelto: [09-implement-manage-data-quality-constraints.py](09-implement-manage-data-quality-constraints.py) (ejercicios 3, 4 y 5)

**Escenario:** ClearCover Insurance recibe reclamaciones con identificadores ausentes, importes en texto o negativos, fechas mal formadas y posibles columnas nuevas. Se construye un pipeline Lakeflow Spark Declarative Pipelines que aplica calidad de datos en cada capa.
**Requisitos:** workspace Azure Databricks Premium (Lab 00) y cómputo **Serverless**.

## Modelo

```
insurance_lab_ruben
├── bronze
│   ├── raw_files (volumen)   insurance_claims_raw.csv
│   └── claims_raw            20 filas con problemas (claim_date y claim_amount son STRING)
├── silver
│   ├── claims_validated      13 filas, tipadas y validadas   (pipeline)
│   └── claims_rescued        20 filas por Auto Loader        (pipeline)
└── gold
    └── claims_summary        agregado por claim_type y status (pipeline)
```

## Preparación: importar el cuaderno

1. **Workspace** → carpeta → **⋮ → Import** → **URL** y pega:
   `https://raw.githubusercontent.com/MicrosoftLearning/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/refs/heads/main/Allfiles/09-implement-manage-data-quality-constraints-unity-catalog.ipynb`
   > Ese cuaderno crea el catálogo `insurance_lab`. En esta carpeta el catálogo se llama `insurance_lab_ruben`, así que **importa mejor el cuaderno resuelto de esta carpeta** (Import → File) o cambia el nombre del catálogo en todas las celdas.
2. Ábrelo y selecciona cómputo **Serverless**.

## Ejercicio 1: Preparar la plataforma

![Cuaderno de setup con Serverless](img/01-CUADERNO-SETUP.png)

Ejecuta todas las celdas de arriba abajo. Crean el catálogo `insurance_lab_ruben`, los esquemas `bronze`, `silver`, `gold`, el volumen `bronze.raw_files`, escriben el CSV con 20 reclamaciones y cargan la tabla `bronze.claims_raw`.
Catálogo (reutiliza la ubicación de almacenamiento del catálogo por defecto):

![Crear catálogo](img/02-CREAR-CATALOGO.png)

Esquemas `bronze`, `silver`, `gold` y volumen `raw_files`:

![Esquemas y volumen](img/03-ESQUEMAS-VOLUMEN.png)

Escritura del CSV de reclamaciones en el volumen:

![CSV en el volumen](img/04-ESCRITURA-CSV-VOLUMEN.png)

Carga de la tabla bronze (20 filas):

![Tabla bronze claims_raw](img/05-CARGA-TABLA-BRONZE.png)

Comprobación de los datos y del esquema:

![SELECT claims_raw](img/06-CONSULTA-CLAIMS-RAW.png)

![DESCRIBE claims_raw](img/07-DESCRIBE-CLAIMS-RAW.png)

Verifica además en **Catalog Explorer** que existen todos los objetos.

## Ejercicio 2: Explorar los problemas de calidad

```sql
SELECT * FROM insurance_lab_ruben.bronze.claims_raw ORDER BY claim_id NULLS LAST;
DESCRIBE TABLE insurance_lab_ruben.bronze.claims_raw;
```

| Problema | Fila(s) de ejemplo |
|---|---|
| Identificador ausente | CLM-006 (sin `claim_id`), CLM-019 (sin `customer_id`) |
| Fecha no interpretable | CLM-007 (`not-a-date`) |
| Importe no interpretable | CLM-005 (vacío), CLM-008 (`N/A`) |
| Importe negativo | CLM-009 (-500), CLM-014 (-900) |
| Estado inválido | CLM-009 (`INVALID_STATUS`) |

Consulta completa de la tabla bronze:

![Exploración de claims_raw](img/08-EXPLORAR-CLAIMS-RAW.png)

Identificadores ausentes (CLM-006 sin `claim_id`, CLM-019 sin `customer_id`):

![IDs nulos](img/09-IDS-NULOS.png)

Fecha no interpretable (CLM-007):

![Fecha inválida](img/10-FECHA-INVALIDA.png)

Importes vacíos o `N/A` (CLM-005 y CLM-008):

![Importe nulo](img/11-IMPORTE-NULO.png)

Importes negativos (CLM-009 y CLM-014):

![Importe negativo](img/12-IMPORTE-NEGATIVO.png)

Estado inválido (CLM-009):

![Estado inválido](img/13-ESTADO-INVALIDO.png)

`DESCRIBE` confirma que `claim_date` y `claim_amount` son `string`. El cuaderno resuelto incluye una consulta por cada problema.

![Esquema con claim_date y claim_amount como string](img/14-DESCRIBE-ESQUEMA-STRING.png)


## Ejercicio 3: Nulabilidad y validación de estado

### Tarea 3.0: Crear el pipeline
1. Importa [el .py resuelto de esta carpeta](09-implement-manage-data-quality-constraints.py) (ya usa `insurance_lab_ruben`). Si prefieres el de partida, la URL es la siguiente, pero debes cambiar `insurance_lab` por `insurance_lab_ruben` en el código:
   `https://raw.githubusercontent.com/MicrosoftLearning/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/refs/heads/main/Allfiles/09-implement-manage-data-quality-constraints.py`
2. **Jobs & Pipelines → Create ETL pipeline** (Python).
3. Engranaje ⚙️ y configura:

| Ajuste | Valor |
|---|---|
| Pipeline name | `ClearCover Claims Quality Pipeline` |
| Pipeline mode | Triggered |
| Target | catálogo `insurance_lab_ruben`, esquema `silver` |
| Compute | Serverless |

4. En el panel izquierdo del editor: menú → **Import** y elige el `.py` importado como código fuente.

### Tarea 3.1: Expectations
Entre `@dp.table(...)` y `def claims_validated():`:

```python
@dp.expect_or_drop('valid_claim_id',    'claim_id IS NOT NULL')
@dp.expect_or_drop('valid_customer_id', 'customer_id IS NOT NULL')
@dp.expect(        'valid_status',      "status IN ('OPEN', 'PENDING', 'CLOSED')")
@dp.expect_or_fail('valid_coverage',    'coverage_amount > 0')
```

| Decorador | Efecto |
|---|---|
| `expect_or_drop` | descarta la fila |
| `expect` | solo avisa, conserva la fila |
| `expect_or_fail` | detiene el pipeline |

## Ejercicio 4: Comprobaciones de tipo

Antes del `return`, convierte las columnas. La guía usa `col().cast()`, pero en **Serverless** el modo ANSI está activo y `cast` **lanza error** con `not-a-date` o `N/A` en lugar de devolver NULL. Por eso la solución usa `try_cast`, que sí devuelve NULL (es la que usa el solucionario oficial):

```python
from pyspark.sql.functions import expr   # añade expr al import

    return (
        spark.readStream.table('insurance_lab_ruben.bronze.claims_raw')
        .withColumn('claim_date',   expr('try_cast(claim_date AS date)'))
        .withColumn('claim_amount', expr('try_cast(claim_amount AS decimal(12,2))'))
    )
```

Y añade las expectations que descartan los casts fallidos:

```python
@dp.expect_or_drop('valid_claim_date',    'claim_date IS NOT NULL')
@dp.expect_or_drop('valid_claim_amount',  'claim_amount IS NOT NULL')
@dp.expect_or_drop('non_negative_amount', 'claim_amount >= 0')
```

## Ejercicio 5: Deriva de esquema con datos rescatados

Sustituye el `pass` de `claims_rescued()`:

```python
return (
    spark.readStream
    .format('cloudFiles')
    .option('cloudFiles.format',              'csv')
    .option('header',                         'true')
    .option('cloudFiles.schemaLocation',      '/Volumes/insurance_lab_ruben/bronze/raw_files/_schema')
    .option('cloudFiles.schemaEvolutionMode', 'rescue')
    .option('rescuedDataColumn',              '_rescued_data')
    .option('cloudFiles.inferColumnTypes',    'true')
    .load('/Volumes/insurance_lab_ruben/bronze/raw_files/')
)
```

Si un fichero futuro trae columnas nuevas (`fraud_score`...), se guardan como JSON en `_rescued_data` en vez de romper el pipeline.

> El archivo de partida trae `@dp.table(name='gold.claims_summary')` **duplicado** sobre `claims_summary()`. Elimina una de las dos líneas.

El archivo completo ya resuelto es [09-implement-manage-data-quality-constraints.py](09-implement-manage-data-quality-constraints.py).

## Ejercicio 6: Ejecutar y monitorizar

1. Guarda el archivo y pulsa **Start**.
2. El DAG muestra tres nodos: `silver.claims_validated`, `silver.claims_rescued` y `gold.claims_summary`.
DAG del pipeline, con las dos ramas (Delta → `claims_validated` → `claims_summary` y Auto Loader → `claims_rescued`) y 7 registros descartados:

![DAG del pipeline](img/23-PIPELINE-DAG.png)

Resultado de la ejecución: `claims_validated` (13 filas, **1 met | 6 unmet**), `claims_rescued` (20 filas) y `claims_summary` (9 filas). Solo `valid_coverage` se cumple en todas las filas.

![Pipeline ejecutado, con el asistente Genie](img/15-PIPELINE-EJECUCION-GENIE.png)

![Tablas del pipeline y expectations](img/16-PIPELINE-TABLAS-EXPECTATIONS.png)

3. Haz clic en `claims_validated` → pestaña **Data quality**.

**Resultados reales** (20 filas de entrada; panel *Expectations → Failures only* de `claims_validated`: 65 % escritas = 13, 35 % descartadas = 7):

![Data quality](img/22-DATA-QUALITY-EXPECTATIONS.png)


| Expectation | Acción | Filas que la incumplen |
|---|---|---|
| valid_claim_id | drop | 1 (CLM-006) |
| valid_customer_id | drop | 1 (CLM-019) |
| valid_status | warn | 1 (CLM-009, se conserva por esta regla) |
| valid_coverage | fail | 0, el pipeline **no falla** (todos los `coverage_amount` son > 0) |
| valid_claim_date | drop | 1 (CLM-007) |
| valid_claim_amount | drop | 2 (CLM-005, CLM-008) |
| non_negative_amount | drop | **4** (CLM-005, 008, 009, 014): un NULL también se considera incumplimiento |

Una fila puede incumplir varias reglas a la vez. Se descartan **7** filas distintas (CLM-005, 006, 007, 008, 009, 014, 019) y quedan **13** en silver.

4. Consultas de verificación (también en el cuaderno):

```sql
SELECT COUNT(*) AS valid_claim_count FROM insurance_lab_ruben.silver.claims_validated;   -- 13

SELECT claim_type, status, COUNT(*) AS count
FROM insurance_lab_ruben.silver.claims_validated
GROUP BY claim_type, status ORDER BY claim_type, status;

SELECT * FROM insurance_lab_ruben.gold.claims_summary ORDER BY claim_type, status;

SELECT claim_id, _rescued_data FROM insurance_lab_ruben.silver.claims_rescued
WHERE _rescued_data IS NOT NULL;                                                   -- 0 filas
```

Recuento en silver (13) y desglose por tipo y estado:

![Conteo silver](img/17-CONTEO-SILVER-13.png)

![Silver por tipo y estado](img/18-SILVER-TIPO-ESTADO.png)

Resumen gold esperado:

| claim_type | status | claim_count | total_claim_amount |
|---|---|---|---|
| AUTO | OPEN | 3 | 15600.00 |
| AUTO | PENDING | 1 | 1800.00 |
| HEALTH | CLOSED | 2 | 800.00 |
| HEALTH | OPEN | 1 | 6400.00 |
| HOME | OPEN | 1 | 3750.00 |
| HOME | PENDING | 1 | 12000.00 |
| LIFE | CLOSED | 2 | 159000.00 |
| LIFE | PENDING | 1 | 18500.00 |
| VEHICLE | CLOSED | 1 | 15000.00 |

![Resumen gold](img/19-GOLD-CLAIMS-SUMMARY.png)

`claims_rescued` contiene las 20 filas con `_rescued_data` NULL, porque el CSV coincide con el esquema (la consulta no devuelve filas):

![Sin datos rescatados](img/20-RESCUED-DATA-VACIO.png)

Filas descartadas por el pipeline (7, las esperadas):

![Filas descartadas](img/21-FILAS-DESCARTADAS.png)


## Limpieza (opcional)

```sql
DROP CATALOG IF EXISTS insurance_lab_ruben CASCADE;
```

## Errores habituales

- **`AttributeError: module 'pyspark.pipelines' has no attribute 'expect_or_drop'`**: en tu entorno `pyspark.pipelines` no trae las expectations. Usa `import dlt as dp` (módulo de Databricks, mismos decoradores) en lugar de `from pyspark import pipelines as dp`.

- **`CAST_INVALID_INPUT`**: se usó `cast` en vez de `try_cast` (ANSI mode).
- **El pipeline falla por `valid_coverage`**: no debería con estos datos; revisa que `coverage_amount` no se haya modificado en el CSV.
- **Auto Loader no encuentra `_schema`**: el volumen `raw_files` debe existir antes de ejecutar el pipeline (Ejercicio 1).
- **Tablas en el esquema equivocado**: el target del pipeline debe ser `insurance_lab_ruben.silver`; los nombres `silver.` y `gold.` de los decoradores se resuelven dentro del catálogo.
