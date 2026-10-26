# Laboratorio 1: Explorar Azure Databricks

**Objetivo:** Familiarizarse con el workspace de Azure Databricks de *CityMoves Transit*: navegar por la interfaz, subir un dataset de ejemplo a un volumen de Unity Catalog y practicar con las celdas de un notebook (Python, SQL y Markdown).

Guía original: [01-explore-azure-databricks](https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/01-explore-azure-databricks.html)

---

## Ejercicio 1: Navegar por la interfaz del workspace

### Tarea 1: Explorar la barra lateral

En la barra lateral izquierda se identifican las secciones principales: **Workspace**, **Recents**, **Catalog**, **Jobs & Pipelines**, **Compute** y **Marketplace**.

![Home de Databricks y barra lateral](img/01-HOME-SIDEBAR.png)

El botón **+ New** muestra los tipos de objeto que se pueden crear (Notebook, Query, Dashboard, Job, ETL pipeline, etc.). No se creó nada.

![Menú New](img/02-MENU-NEW.png)

Al buscar `routes` aparecen solo resultados del Marketplace (datasets de terceros) y ninguno propio, ya que todavía no se ha subido el dataset.

![Búsqueda de "routes"](img/03-BUSQUEDA-ROUTES.png)

### Tarea 2: Explorar Genie Code

Desde el icono de Genie Code (arriba a la derecha) se abre el panel del asistente.

![Panel de Genie Code](img/04-GENIE-PANEL.png)

Prompt utilizado:

```
What can I do with Azure Databricks as a data engineer?
```

La respuesta resume capacidades como ingesta y ETL (Lakeflow Spark Declarative Pipelines, Auto Loader) y gestión de datos (Unity Catalog, Delta Lake, Liquid Clustering).

![Respuesta de Genie Code](img/05-GENIE-RESPUESTA.png)

### Tarea 3: Subir el dataset de transporte

**Crear el volumen en Unity Catalog.** Desde **Catalog**, en el esquema `default`, se elige **Create > Volume** con nombre `lab_data` y tipo **Managed**.

![Diálogo Create a new volume](img/06-CREAR-VOLUMEN.png)

Se selecciona el catálogo del workspace (`adb_dp750_7405614531015862`) y el esquema `default`, y se pulsa **Create**.

![Catálogo y esquema seleccionados](img/07-VOLUMEN-CATALOGO-SCHEMA.png)

**Subir `routes.csv`.** Con **Upload to this volume** se sube el fichero descargado de:

```
https://raw.githubusercontent.com/MicrosoftLearning/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/refs/heads/main/Allfiles/data/routes.csv
```

El destino es `/Volumes/adb_dp750_7405614531015862/default/lab_data`.

![Subida de routes.csv](img/08-UPLOAD-ROUTES-CSV.png)

**Verificación.** Al abrir `routes.csv` desde el volumen se ve su contenido (10 rutas, de `R001 City Express` a `R010 Night Owl`), con lo que la subida es correcta.

![Contenido de routes.csv](img/09-VERIF-ROUTES-CSV.png)

---

## Importar el notebook del laboratorio

En **Workspace** se crea la carpeta `Labs/01` y con **Import** > **URL** se importa el notebook:

```
https://raw.githubusercontent.com/MicrosoftLearning/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/refs/heads/main/Allfiles/01-explore-azure-databricks.ipynb
```

![Diálogo Import](img/10-IMPORTAR-NOTEBOOK.png)

Se abre `01-explore-azure-databricks` y en el selector de cómputo se elige **Serverless**.

![Notebook con Serverless](img/11-NOTEBOOK-SERVERLESS.png)

---

## Ejercicios del notebook

### Ejercicio 1: Ejecutar código Python

Se definen tres variables con datos de `routes.csv` y se imprime un resumen formateado:

```python
route_name = "City Express"
origin = "Central Station"
destination = "Airport Terminal"

print(f"Route: {route_name} | From: {origin} → To: {destination}")
```

Salida: `Route: City Express | From: Central Station → To: Airport Terminal`

![Ejercicio 1: Python](img/12-EJ1-PYTHON.png)

### Ejercicio 2: Ejecutar comandos SQL

Con el comando mágico `%sql` se cambia el lenguaje de la celda a SQL:

```sql
%sql
SELECT current_timestamp() AS current_datetime, 'CityMoves Transit' AS system_name
```

El resultado es una tabla de una fila con las columnas `current_datetime` y `system_name`. Databricks guarda el resultado como `_sqldf`, reutilizable desde celdas Python y SQL.

![Ejercicio 2: SQL](img/13-EJ2-SQL.png)

### Ejercicio 3: Documentar con Markdown

Se edita la celda Markdown con un título, un párrafo descriptivo y una lista de contenidos:

```markdown
%md
# CityMoves Transit: Explorando Azure Databricks

Este notebook introduce el entorno de Azure Databricks para el equipo de datos de CityMoves Transit, la autoridad de transporte público regional con servicios de autobús, tranvía y tren. Sirve como primer contacto antes de construir los pipelines de los siguientes laboratorios.

- Ejecución de código Python para resumir una ruta de transporte
- Uso de comandos mágicos `%sql` para consultar datos en el mismo notebook
- Documentación con celdas Markdown (títulos, párrafos y listas)
```

![Ejercicio 3: Markdown](img/14-EJ3-MARKDOWN.png)

---

