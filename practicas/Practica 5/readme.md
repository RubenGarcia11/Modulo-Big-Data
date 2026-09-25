# Práctica 4: Fundamentos de datos y servicios de Azure

---

## Ejercicio 1 — Clasificación de las fuentes

| # | Fuente de Datos | Clasificación | Justificación |
| :--- | :--- | :--- | :--- |
| **1** | Exportación diaria del ERP en CSV | **Estructurada** | Tienen una estructura fija de filas y columnas bien separadas. |
| **2** | Lecturas de temperatura en JSON | **Semiestructurada** | Tienen una estructura flexible, con campos que pueden faltar o ir anidados unos dentro de otros. |
| **3** | Grabaciones MP3 de llamadas | **No estructurada** | Son archivos de audio, por lo que no tienen una estructura interna de filas o columnas que podamos leer directamente. |
| **4** | Tabla `Empleados` de RR. HH. | **Estructurada** | Es una tabla tradicional con columnas fijas y reglas estrictas (por ejemplo, números o textos definidos). |
| **5** | Logs de acceso de la web | **Semiestructurada** | Siguen un patrón de texto que podemos procesar, aunque varía un poco según lo que haya hecho el usuario. |
| **6** | Fotografías de los reponedores | **No estructurada** | Son archivos de imagen (píxeles), para sacar datos de ahí necesitaríamos inteligencia artificial visual. |

---

## Ejercicio 2 — Elección del formato

| # | Escenario | Formato Elegido | Por qué |
| :--- | :--- | :--- | :--- |
| **1** | Tarifa de proveedor pequeño en Excel | **CSV** | Es el formato más universal y sencillo para exportar desde Excel y luego leer los datos desde nuestra plataforma. |
| **2** | Análisis de 5 años de tickets de venta | **Parquet** | Como guarda los datos por columnas y los comprime mucho, es ideal y súper rápido para hacer análisis sobre históricos gigantes. |
| **3** | Tabla de socios que cambia a diario | **Delta** | Nos permite ver el historial del dato ("viajar al pasado") y podemos actualizar o borrar registros de forma totalmente segura. |
| **4** | Lecturas de sensores sin parar | **Avro** | Es muy rápido para escribir información fila a fila, lo que lo hace perfecto para recibir flujos continuos de datos. |
| **5** | Pedidos de compra (EDI) grandes | **JSON / XML** | Son ideales porque permiten guardar datos con distintos niveles, como la cabecera de un pedido y sus productos dentro. |

---

## Ejercicio 3 — Transaccional (OLTP) vs Analítico (OLAP)

1. Aplicar un cupón de descuento en la caja: **OLTP** *(Operación del día a día, rápida e inmediata)*
2. Calcular cómo han ido las ventas los últimos 3 años: **OLAP** *(Análisis de un gran volumen histórico)*
3. Mirar si queda aceite en Valencia en este momento: **OLTP** *(Consulta rápida del estado actual de una tienda)*
4. Ver qué tiendas suelen tener más roturas de stock: **OLAP** *(Búsqueda de patrones en el histórico)*
5. Cambiar la dirección de entrega de un pedido vivo: **OLTP** *(Actualización puntual de un cliente)*

---

## Ejercicio 4 — ¿Qué rol se encarga de esto?

1. Falla la actualización nocturna de ventas: **Ingeniero de Datos**
2. Recuperar una base de datos borrada sin querer: **Administrador de BD (DBA)**
3. Crear un nuevo gráfico para la dirección: **Analista de Datos**
4. Montar un asistente inteligente para clientes: **Ingeniero de IA**
5. Ocultar los números de teléfono por privacidad: **Ingeniero de Datos / Arquitecto de Datos**
6. Crear un modelo para predecir si un cliente se irá: **Científico de Datos**
7. Elegir si usar Fabric, Databricks o AWS: **Arquitecto de Datos**
8. Acordar la fórmula única para medir la "venta neta": **Analytics Engineer**

---

## Ejercicio 5 — Arquitecturas de Referencia

*   **Microsoft Fabric:** Plataforma "todo en uno". Engancha los datos (Data Factory), los guarda en un espacio central (OneLake), los procesa (Notebooks) y los muestra (Power BI).
    <br>![Fabric](img/fabric.svg)
*   **Databricks:** Funciona como un "Lakehouse". Guarda los datos en la nube (S3/ADLS), organiza quién puede ver qué (Unity Catalog), recoge datos nuevos y sirve análisis mediante Databricks SQL.
    <br>![Databricks](img/databricks.svg)
*   **AWS:** Ecosistema propio de Amazon. Los archivos van a S3, AWS Glue los cataloga y transforma, y Amazon Redshift funciona como el gran almacén para analizarlos con QuickSight.
    <br>![AWS](img/aws.svg)
*   **GCP (Google):** Archivos a Cloud Storage, se limpian y mueven con Dataflow, y acaban en BigQuery, un almacén analítico potentísimo de Google.
    <br>![GCP](img/gcp.svg)
*   **Open Source:** Ecosistema libre. Se usan herramientas como Apache Kafka para eventos rápidos, se guardan en MinIO, se procesan con Apache Spark y se visualizan en Superset.
    <br>![Open Source](img/opensource.svg)
*   **Modern Stack (Snowflake / dbt / DuckDB):** 
    *   *Snowflake:* Un almacén de datos gigante en la nube.
    *   *dbt:* Una herramienta que limpia y transforma los datos escribiendo comandos SQL directamente dentro del almacén.
    *   *DuckDB:* Un motor muy ágil para que tu ordenador analice archivos de datos rápidos sin depender de servidores gigantes.
    <br>![Snowflake / dbt / DuckDB](img/snowflake.svg)

---

## Sección 10: Caso práctico — Grupo Alimenta

### 1. Clasificando las fuentes
| Origen | Tipo | Categoría |
| :--- | :--- | :--- |
| TPV y ERP | Estructurado | Operativa diaria (OLTP) |
| App fidelización | Semiestructurado | Eventos (OLTP) |
| Sensores (Frigoríficos) | Semiestructurado | Flujo continuo (Streaming) |
| Tarifas (CSV) | Estructurado | Archivo suelto |
| Facturas (PDF) | No estructurado | Archivo suelto |
| El Tiempo (API) | Semiestructurado | Archivo programado |

### 2. Capas de la Arquitectura (Medallón)
*   **Capa Bronce:** Datos crudos tal cual llegan. *Podemos usar Fabric OneLake.*
*   **Capa Plata (Silver):** Datos limpios, filtrados y seguros. *Podemos usar Fabric Notebooks.*
*   **Capa Oro (Gold):** Datos listos para negocio. *Podemos usar Fabric Warehouse.*

### 3. Los mejores formatos
*   **Bronce:** Los dejamos en sus formatos originales (CSV, JSON, PDF).
*   **Plata y Oro:** Usamos **Delta o Parquet**. Son formatos que comprimen muy bien la información y aceleran muchísimo las lecturas de los analistas.

### 4. El Modelo de Datos (Esquema Estrella)
*   **Tabla Central (Hechos):** `ventas`
*   **Nivel de Detalle:** Cada fila será un producto concreto dentro de un ticket de compra.
*   **Métricas numéricas:** `cantidad vendida`, `euros totales`, `descuento aplicado`.
*   **Tablas descriptivas (Dimensiones):** `fechas`, `tiendas`, `productos`, `clientes`.

### 5. Reparto del trabajo
*   **Arquitecto:** Decide si todo se monta en Fabric o Databricks.
*   **Ingeniero de Datos:** Monta las tuberías para que los datos lleguen a la Capa Plata.
*   **Analytics Engineer:** Crea el modelo Estrella en la Capa Oro para negocio.
*   **Científico de Datos:** Usa los datos para programar predicciones de ventas.
*   **Ingeniero de IA:** Conecta el modelo de lenguaje (chatbot) a los datos.

### 6. Control de Calidad
*   **Regla de Negocio (Rotura de stock):** Consideramos que hay rotura si cerramos la tienda con 0 unidades pero algún cliente intentó comprar el producto ese día.
*   **Pruebas:** (1) Revisar que ninguna venta esté sin asignar a una tienda. (2) Revisar que ningún ticket aparezca duplicado en el sistema.

### 7. Predicciones con Datos
*   **Qué necesita el Científico:** Todo el histórico de ventas y la tabla del tiempo (la lluvia puede afectar qué se compra).
*   **Devolver valor:** Las predicciones se guardan como una nueva tabla en la Capa Oro para que los jefes las vean en Power BI junto a las ventas reales.

### 8. Seguridad y Gobierno
*   **Bronce:** La herramienta Microsoft Purview analiza los datos y detecta que hay correos y teléfonos (datos privados).
*   **Plata:** Al limpiar los datos, enmascaramos o borramos los teléfonos para proteger la privacidad.

### 9. El Chatbot de Inteligencia Artificial
*   **Necesidades:** El ingeniero de IA necesita que los datos estén muy actualizados y bien explicados (documentados). Si los datos son viejos o confusos, el robot se inventará respuestas (alucinaciones) al hablar con los clientes.

---

## Sección 12: Repaso de conceptos (Test)

**1. Un fichero donde cada evento puede tener campos distintos y anidados es un ejemplo de dato:**
a) Estructurado
b) Semiestructurado
c) No estructurado
d) Binario
> **Correcta: b) Semiestructurado**

**2. ¿Qué formato almacena juntos los valores de cada columna y es el estándar de facto de los lakehouses?**
a) Avro
b) CSV
c) Parquet
d) XML
> **Correcta: c) Parquet**

**3. ¿Qué aporta Delta Lake sobre Parquet?**
a) Legibilidad humana
b) Un registro de transacciones con ACID y versionado
c) Almacenamiento orientado a filas
d) Soporte exclusivo para imágenes
> **Correcta: b) Un registro de transacciones con ACID y versionado**

**4. Si una transacción crea un pedido pero falla la reserva de stock y se deshace todo, se está garantizando la:**
a) Durabilidad
b) Atomicidad
c) Consistencia
d) Disponibilidad
> **Correcta: b) Atomicidad**

**5. En el patrón ELT, las transformaciones se realizan:**
a) Antes de extraer
b) En un servidor intermedio
c) En el sistema de destino
d) En la aplicación de origen
> **Correcta: c) En el sistema de destino**

**6. ¿Qué capa de la arquitectura medallón contiene datos limpios, deduplicados y con tipos estandarizados?**
a) Bronze
b) Silver
c) Gold
d) Platinum
> **Correcta: b) Silver**

**7. ¿Qué rol es el responsable de monitorizar que los pipelines de carga se ejecutan correctamente?**
a) DBA
b) Analista de datos
c) Ingeniero de datos
d) Ingeniero de IA
> **Correcta: c) Ingeniero de datos**

**8. ¿Qué característica de Azure Storage permite usarlo como data lake?**
a) File shares
b) Tables
c) Espacio de nombres jerárquico sobre Blob
d) Colas
> **Correcta: c) Espacio de nombres jerárquico sobre Blob**

**9. ¿Cuál es la opción recomendada de orquestación cuando todo el trabajo de datos se realiza dentro de Microsoft Fabric?**
a) Azure Data Factory
b) Fabric Data Factory
c) Azure Stream Analytics
d) Azure Data Explorer
> **Correcta: b) Fabric Data Factory**

**10. ¿Qué servicio usarías para trazar el linaje de un dato desde el TPV hasta un informe de Power BI?**
a) Microsoft Foundry
b) Azure Cosmos DB
c) Microsoft Purview
d) Azure Databricks
> **Correcta: c) Microsoft Purview**

**11. Microsoft Fabric se ofrece como:**
a) IaaS
b) PaaS
c) SaaS
d) On-premises
> **Correcta: c) SaaS**

**12. Una empresa necesita detectar en tiempo real cámaras frigoríficas que superan un umbral de temperatura. ¿Qué servicio encaja mejor?**
a) Power BI
b) Azure Stream Analytics
c) Azure SQL Managed Instance
d) Microsoft Purview
> **Correcta: b) Azure Stream Analytics**

**13. ¿Qué rol es responsable de que la métrica "venta neta" tenga una única definición oficial, probada y documentada?**
a) DBA
b) Analytics engineer
c) Ingeniero de IA
d) Científico de datos
> **Correcta: b) Analytics engineer**

**14. ¿Qué rol construiría un modelo para predecir qué clientes dejarán de comprar en los próximos meses?**
a) Analista de datos
b) Arquitecto de datos
c) Científico de datos
d) DBA
> **Correcta: c) Científico de datos**

**15. ¿Qué rol decide si la plataforma de la empresa se organiza por dominios y qué servicios se usan en cada capa?**
a) Arquitecto de datos
b) Analytics engineer
c) Analista de datos
d) Ingeniero de IA
> **Correcta: a) Arquitecto de datos**
