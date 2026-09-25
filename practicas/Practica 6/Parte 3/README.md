# Práctica 6 - Parte 3: Azure Cosmos DB

## 1. Introducción
Laboratorio práctico para el despliegue y gestión de una base de datos NoSQL mediante **Azure Cosmos DB** (API NoSQL), inserción de documentos en formato JSON y ejecución de consultas SQL.

---

## 2. Aprovisionamiento del Servicio

### Creación de la Cuenta
Búsqueda y selección del servicio **Azure Cosmos DB** en el portal de Azure:

![Búsqueda de Cosmos DB](img/01-COSMOS.png)

Configuración de la cuenta con la API **Azure Cosmos DB for NoSQL**:
- **Suscripción y Grupo de Recursos**: Asignación correspondiente para la práctica.
- **Account Name**: Identificador único global.
- **Location**: Región seleccionada.
- **Capacity Mode**: *Provisioned throughput*.

![Configuración de cuenta](img/02-CREATION-PANEL-COSMOS.png)

### Despliegue
Validación y lanzamiento del despliegue del recurso:

![Despliegue en curso](img/03-DEPLOYMENT.png)

Confirmación del despliegue finalizado y acceso al recurso:

![Despliegue completado](img/04-COMPLETED-DEPLOYMENT.png)

---

## 3. Configuración de Base de Datos y Contenedor

Acceso al **Data Explorer** desde el panel del recurso:

![Data Explorer](img/05-COSMOS-DATA.png)

Creación del contenedor definiendo identificadores y la clave de partición (*Partition Key*):

![Creación de contenedor](img/06-CONTAINER-CREATION.png)

Estructura creada y disponible en el Data Explorer:

![Contenedor creado](img/07-SAMPLE-CONTAINER.png)

---

## 4. Inserción de Datos

Carga y guardado de documentos JSON mediante la opción **New Item**:

![Inserción de JSON](img/08-DATA-INSERT.png)

---

## 5. Consulta de Datos (SQL Query)

Ejecución de consultas SQL sobre los documentos JSON para filtrar registros:

```sql
SELECT * FROM c WHERE c.categoryId = 'gear-helmets'
```

![Consulta SQL](img/09-QUERY.png)

---

## 6. Limpieza de Recursos

Eliminación de la cuenta y grupo de recursos para evitar costes innecesarios:

![Eliminación de recursos](img/10-DELETE.png)

---

## 7. Conclusión
- Almacenamiento flexible sin esquema fijo mediante documentos JSON.
- Escalabilidad horizontal y optimización de costes mediante el uso de la *Partition Key*.
- Consultas ágiles sobre datos NoSQL utilizando sintaxis SQL estándar.
