# Laboratorio 2: Seleccionar y configurar el cómputo en Azure Databricks

**Objetivo:** Crear y configurar un clúster de propósito general con Databricks Runtime y Photon, instalar una librería a nivel de clúster y usar librerías a nivel de notebook para generar datos sintéticos de pacientes para *HealthBridge*.

Guía original: [02-select-and-configure-compute](https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/02-select-and-configure-compute.html)

---

## Ejercicio 1: Crear y configurar un clúster de propósito general

Desde **Compute > Create compute** (con **Simple form** desactivado) se crea el clúster con esta configuración:

| Parámetro | Valor |
|---|---|
| Nombre | `healthbridge-dev` |
| Policy | Unrestricted |
| Cluster mode | Multi node |
| Access mode | Standard |
| Runtime | Última versión LTS de Databricks Runtime |
| Worker type | Optimizado en memoria (serie E) |
| Autoscaling | 1 worker mínimo, 3 máximo |
| Auto termination | 15 minutos |
| Photon Acceleration | Habilitado |

Se pulsa **Create compute** y se espera a que el estado sea *Running*.

## Ejercicio 2: Instalar una librería a nivel de clúster

En el clúster `healthbridge-dev`, pestaña **Libraries > Install new**, se elige **PyPI** y se instala `faker==40.8.0`. Fijar la versión garantiza un entorno reproducible, y las librerías de clúster se reinstalan automáticamente en cada reinicio.

![Librería faker instalándose en el clúster](img/01-CLUSTER-LIBRERIA-FAKER.png)

Al terminar, el clúster se termina (**Terminate**) o se elimina, ya que el resto del laboratorio usa cómputo **Serverless**.

---

## Importar el notebook

Se importa `02-select-and-configure-compute.ipynb` en el workspace y se adjunta a **Serverless** desde el selector de cómputo.

## Ejercicio 3: Trabajar con librerías en un notebook

### Tarea 3.1: Instalar la librería en el notebook

Con el comando mágico `%pip` se instala la librería a nivel de notebook (ámbito de sesión, no afecta a otros usuarios ni notebooks):

```python
%pip install faker==40.8.0
```

Databricks avisa de que puede ser necesario reiniciar el kernel (`%restart_python`) y de que la dependencia queda añadida al entorno del notebook.

![Instalación con %pip](img/02-NOTEBOOK-PIP-INSTALL.png)

### Tarea 3.2: Verificar la instalación

Se importa la clase `Faker`, se crea una instancia y se imprime un nombre y una fecha de nacimiento aleatorios:

```python
from faker import Faker

fake = Faker()
print("Name:", fake.name())
print("Date of birth:", fake.date_of_birth())
```

Salida de ejemplo: `Name: Tyler Wilson` / `Date of birth: 1976-09-01`.

![Verificación de faker](img/03-VERIF-FAKER.png)

## Ejercicio 4: Generar y analizar datos sintéticos de pacientes

Se genera un conjunto de 100 admisiones de pacientes (`patient_id`, `full_name`, `date_of_birth`, `admission_date`, `diagnosis_code`), se convierte en un DataFrame de Spark y se muestran las primeras 10 filas:

```python
patients_df = spark.createDataFrame(records)
patients_df = patients_df.select("patient_id", "full_name", "date_of_birth",
                                 "admission_date", "diagnosis_code")
display(patients_df.limit(10))
```

![DataFrame de pacientes](img/04-PACIENTES-DATAFRAME.png)

Después se analizan las admisiones agrupando por código de diagnóstico:

```python
from pyspark.sql import functions as F

display(
    patients_df.groupBy("diagnosis_code")
    .agg(F.count("*").alias("admissions"))
    .orderBy(F.col("admissions").desc())
)
```

| diagnosis_code | admissions |
|---|---|
| J18 | 24 |
| I21 | 23 |
| E11 | 22 |
| N39 | 16 |
| K80 | 15 |

![Admisiones por diagnóstico](img/05-ADMISIONES-POR-DIAGNOSTICO.png)



