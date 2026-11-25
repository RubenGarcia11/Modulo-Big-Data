# Laboratorio 12: Implementar procesos de ciclo de vida de desarrollo en Azure Databricks

Guía: [12-implement-development-lifecycle-processes-in-azure-databricks](https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/12-implement-development-lifecycle-processes-in-azure-databricks.html) · Cuaderno: [12-implement-development-lifecycle-processes-in-azure-databricks.ipynb](12-implement-development-lifecycle-processes-in-azure-databricks.ipynb) · Bundle: [order-pipeline-bundle/](order-pipeline-bundle/)

El lab parte de un pipeline de pedidos con tres pasos: descarta registros inválidos, normaliza los estados y calcula el total con IVA. Sobre él se aplican prácticas de SDLC:

1. **Testing**: tests unitarios con `pytest` y un test de integración que usa la sesión de Spark.
2. **Empaquetado**: el job se define como código en un **Declarative Automation Bundle** (`databricks.yml`).
3. **Despliegue**: validar, planificar y desplegar el bundle en el target `dev`, y comprobar el job resultante.

Todo se ha hecho desde el navegador, en el workspace `adb-dp750` del Lab 00. La Parte 2 y la Parte 3 usan la **UI de bundles del workspace** en lugar de la CLI local (ver [Notas](#notas)).

```
order-pipeline-bundle/
├── databricks.yml          bundle + variables + job + targets dev/prod
└── notebooks/
    ├── validate.py         # Databricks notebook source
    └── transform.py        # Databricks notebook source
```

## Preparación

Importa el cuaderno: **Workspace → ⋮ → Import → URL**:

```
https://raw.githubusercontent.com/MicrosoftLearning/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/refs/heads/main/Allfiles/12-implement-development-lifecycle-processes-in-azure-databricks.ipynb
```

Después selecciona el cómputo **Serverless**.

![Importar](img/01-IMPORTAR-CUADERNO.jpg)

> El cuaderno, ya con los `# TODO` resueltos y el Ejercicio 3 añadido, se subió con **Import → File** y reemplazó al original. **Run all** termina con *7 succeeded*.

## Parte 1: Estrategia de testing

### Ej. 1: Entorno de pruebas

`%pip install pytest` (ya viene incluido en Serverless) y creación de `/tmp/lab12`.

![pip](img/02-PIP-INSTALL.jpg)

Con `%%writefile` se escribe `/tmp/lab12/transforms.py`, que contiene las cuatro funciones a probar:

| Función | Qué hace |
|---|---|
| `filter_valid_orders(df)` | `dropna(subset=['order_id','customer_id'])` |
| `normalize_status(df)` | `status` → `.str.lower().str.strip()` |
| `calculate_total_with_tax(df, tax_rate=0.21)` | `total_with_tax = round(total * (1+tax), 2)` |
| `run_order_pipeline(df, tax_rate=0.21)` | encadena las tres anteriores |

![transforms.py](img/03-TRANSFORMS-PY.jpg)
![Módulo cargado](img/04-MODULO-CARGADO.jpg)

### Ej. 2: Tests unitarios (8/8)

La fixture devuelve las 5 filas del enunciado:

```python
@pytest.fixture
def sample_orders():
    return pd.DataFrame({
        'order_id':    [1001,        1002,      None,        1004,        1005        ],
        'customer_id': ['C001',      'C002',    'C003',      None,        'C005'      ],
        'status':      ['Completed', 'PENDING', 'cancelled', 'completed', '  Pending  '],
        'total':       [150.00,      200.50,    75.00,       300.00,      125.75      ],
    })
```

![Fixture](img/05-FIXTURE.jpg)

Hay un test por comportamiento esperado:

```python
def test_filter_retains_correct_row_count(sample_orders):
    result = filter_valid_orders(sample_orders)
    assert len(result) == 3
    assert result['order_id'].tolist() == [1001, 1002, 1005]

def test_normalize_status_strips_whitespace(sample_orders):
    result = normalize_status(sample_orders)
    assert (result['status'] == result['status'].str.strip()).all()

def test_calculate_total_with_tax_custom_rate(sample_orders):
    result = calculate_total_with_tax(sample_orders, tax_rate=0.10)
    assert result['total_with_tax'].iloc[1] == round(200.50 * 1.10, 2)
```

![Unit tests](img/06-UNIT-TESTS.jpg)

`pytest.main([... '-v', '-p', 'no:cacheprovider'])` devuelve **8 passed in 0.10s**. Se usa `no:cacheprovider` para que pytest no intente escribir `.pytest_cache`.

![8 passed](img/07-UNIT-TESTS-PASSED.jpg)

### Ej. 3: Test de integración (3/3)

> El cuaderno del repositorio termina en el Ej. 2, así que este ejercicio se añadió siguiendo el enunciado: *test de integración del pipeline completo con datos creados mediante una sesión de Spark*.

Los datos se crean con `spark.createDataFrame` (como si vinieran de una tabla) y se pasan a pandas para ejecutar el pipeline de principio a fin:

```python
@pytest.fixture(scope="module")
def spark():
    return SparkSession.builder.getOrCreate()      # sesión activa de Serverless

@pytest.fixture
def raw_orders_pdf(spark):
    schema = "order_id INT, customer_id STRING, status STRING, total DOUBLE"
    return spark.createDataFrame(rows, schema).toPandas()

def test_pipeline_end_to_end(raw_orders_pdf):
    result = run_order_pipeline(raw_orders_pdf)
    assert result['order_id'].tolist() == [1001, 1002, 1005]
    assert result['status'].tolist() == ['completed', 'pending', 'pending']
    assert result['total_with_tax'].tolist() == [round(150.00*1.21, 2), round(200.50*1.21, 2), round(125.75*1.21, 2)]
```

Además se comprueba un `tax_rate` personalizado y la vuelta a Spark (`spark.createDataFrame(result).count() == 3`).

![Integration test](img/08-INTEGRATION-TEST.jpg)
![3 passed](img/09-INTEGRATION-PASSED.jpg)

La suite completa (`pytest /tmp/lab12`) da **11 passed**: 8 unitarios y 3 de integración.

![11 passed](img/10-SUITE-COMPLETA.jpg)

> Las comparaciones de importes usan `round(x * 1.10, 2)` en vez de literales. Por ejemplo, `125.75 * 1.10 = 138.325` se redondea según la representación en coma flotante, y escribir el literal puede hacer fallar el test.

## Parte 2: Configurar el bundle

En el workspace, **Create → Bundle** solo funciona dentro de una **Git folder** ("Open a Git Folder to create a Declarative Automation Bundle"). Como Git folder se clonó el repo público del curso (`MicrosoftLearning/DP-750T00-...`) con el nombre `dp750-lab12-sdlc`. Dentro se creó el bundle `order-pipeline-bundle` con la plantilla **Empty project**.

![Crear bundle](img/11-CREAR-BUNDLE.jpg)

### `databricks.yml`

```yaml
bundle:
  name: order-pipeline-bundle

variables:
  environment:
    description: The deployment environment name
    default: development
  cluster_policy_id:                       # opcional: default vacío
    description: The cluster policy ID used for job clusters
    default: ""

resources:
  jobs:
    order-pipeline-job:
      name: ${var.environment}-order-pipeline
      tasks:
        - task_key: validate-data
          notebook_task:
            notebook_path: ./notebooks/validate.py
        - task_key: transform-data
          depends_on:
            - task_key: validate-data      # transform espera a validate
          notebook_task:
            notebook_path: ./notebooks/transform.py

targets:
  dev:
    default: true
    mode: development                      # prefija recursos con [dev <usuario>]
    variables:
      environment: development
  prod:
    mode: production
    workspace:
      host: https://adb-7405611803307050.10.azuredatabricks.net
    variables:
      environment: production
```

![databricks.yml](img/12-DATABRICKS-YML.jpg)
![Targets](img/13-DATABRICKS-YML-TARGETS.jpg)

### Notebooks placeholder

`notebooks/validate.py` y `notebooks/transform.py` tienen solo dos líneas: `# Databricks notebook source` y `# validate` (o `# transform`).

> **Detalle importante:** si se crean con **Create → File**, quedan como *ficheros* de workspace y no como notebooks, y el job muestra **"Notebook not found"**. Es el equivalente en la UI del error *"is not a notebook"* que describe el lab (en local lo provoca el BOM de `Set-Content`). La solución fue borrarlos e **importarlos** (`Import → File`) como `.py` con la cabecera: Databricks los convierte en notebooks `validate` y `transform`.

![Notebooks](img/14-NOTEBOOKS-PLACEHOLDER.jpg)

## Parte 3: Validar, desplegar y verificar

Las acciones se lanzan desde el panel **Deployments** (icono del cohete) del bundle:

| CLI del lab | Equivalente en la UI |
|---|---|
| `databricks bundle validate` | ⋮ → **Validate bundle** |
| `databricks bundle plan` | **Deploy** → diálogo *Deploy to dev* (lista recursos y acción) |
| `databricks bundle deploy -t dev` | **Deploy** (target `dev`) |
| `databricks bundle summary` | **Bundle resources** → enlace al job |
| `databricks bundle destroy -t dev` | ⋮ → **Delete deployed resources** |

### Validate

```
Name: order-pipeline-bundle
Target: dev
Workspace:
  User: ruben.garcia@tajamar365.com
  Path: /Workspace/Users/ruben.garcia@tajamar365.com/.bundle/order-pipeline-bundle/dev

Validation OK!
```

![Validate](img/15-BUNDLE-VALIDATE.jpg)

### Plan y deploy

El plan muestra 1 recurso: `[dev ruben_garcia] development-order-pipeline` (Job → **Create**). El prefijo `[dev ruben_garcia]` lo añade `mode: development`, y `development-` sale de `${var.environment}`.

![Plan](img/16-BUNDLE-PLAN.jpg)

```
Created jobs.order-pipeline-job
Resources: 1 created, 0 changed, 0 deleted, 0 unchanged
Finished "deploy" on "dev" target successfully
```

![Deploy](img/17-BUNDLE-DEPLOY.jpg)

> El deploy desde el workspace es *source-linked*: el job apunta a los ficheros de la Git folder en lugar de subir una copia (`Files: 0 uploaded`).

Después de convertir los placeholders en notebooks se volvió a desplegar: `0 created, 0 changed, 1 unchanged`, porque las rutas no cambian.

![Redeploy](img/20-REDEPLOY.jpg)

### Verificación

El job aparece como **Managed by Declarative Automation Bundles · YAML sync**.

![Job](img/18-JOB-DESPLEGADO.jpg)

El DAG muestra `validate-data → transform-data`, las dos en Serverless. `transform-data` tiene **Depends on: validate-data** y *Run if: All succeeded*, y su Path ya no muestra el aviso.

![DAG](img/19-JOB-DAG.jpg)
![Depends on](img/21-DEPENDS-ON.jpg)

Como comprobación extra se lanzó **Run now**: las dos tareas terminan en **Succeeded** en 19 s.

![Run](img/22-JOB-RUN.jpg)

## Notas

- **Sin CLI local:** se pidió hacer todo desde Chrome. `winget`/`databricks auth login`/`bundle …` se sustituyeron por la UI de bundles del workspace (ver tabla de equivalencias). En [order-pipeline-bundle/](order-pipeline-bundle/) se deja una copia de los ficheros, lista para `databricks bundle validate|deploy` si se quiere repetir con la CLI.
- **Git folder:** el repo propio es privado y Databricks no tiene credencial de GitHub vinculada, por eso se usó el repo público del curso. Para desplegar no hace falta hacer *push*.
- **Target `prod`:** solo se define (host + `mode: production`), no se despliega.
- **Limpieza (opcional):** en el bundle, ⋮ → **Delete deployed resources** (equivale a `bundle destroy -t dev`). Después se puede borrar la Git folder `dp750-lab12-sdlc`. Al terminar el curso: `az group delete -n rg-dp750`.
