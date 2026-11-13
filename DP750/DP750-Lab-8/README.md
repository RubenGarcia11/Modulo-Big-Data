# Laboratorio 8: Limpieza, transformación y carga de datos en Unity Catalog

Guía original: [08-cleanse-transform-load-data-into-unity-catalog](https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/08-cleanse-transform-load-data-into-unity-catalog.html)
Notebook: [08-cleanse-transform-load-data-into-unity-catalog.ipynb](08-cleanse-transform-load-data-into-unity-catalog.ipynb)

**Escenario:** Pristine Properties, una plataforma de análisis inmobiliario para ciudades neerlandesas, recibe listados de propiedades con duplicados y nulos y debe perfilarlos, limpiarlos y transformarlos en una arquitectura bronze/silver.
**Requisitos:** workspace Databricks Premium con Unity Catalog, privilegio `CREATE CATALOG` y cómputo **Serverless**.

> En las capturas el catálogo se llama `realestate_lab_ruben`; aquí se usa `realestate_lab` como en la guía.

## Modelo

```
realestate_lab
├── bronze
│   ├── raw_files (volumen)   property_listings.csv · real_estate_agents.csv · property_sales.csv · market_stats_wide.csv
│   ├── listings              33 filas con duplicados y nulos
│   ├── agents                8 agentes
│   ├── sales                 3 ventas
│   └── market_stats          precios medios mensuales por ciudad (formato ancho)
└── silver
    └── listings_typed        listados con tipos explícitos (CTAS)
```

## Ejercicio 1: Preparación de la plataforma

Todo el código viene dado. Crea el catálogo reutilizando la ubicación de almacenamiento del catálogo por defecto:

![Catálogo](img/01-CREAR-CATALOGO.png)

Después crea los esquemas `bronze` y `silver` y el volumen gestionado `raw_files`:

![Esquemas y volumen](img/02-ESQUEMAS-VOLUMEN.png)

Se escriben los cuatro CSV de ejemplo en el volumen con `dbutils.fs.put`:

![CSV en el volumen](img/03-ESCRITURA-CSV-VOLUMEN.png)

Por último se cargan como tablas Delta bronze (`listings`, `agents`, `sales`, `market_stats`):

![Tablas bronze](img/04-CARGA-TABLAS-BRONZE.png)

## Ejercicio 2: Perfilado de los listados

`ANALYZE TABLE` calcula estadísticas de todas las columnas (número de valores distintos, nulos, mínimo, máximo, longitud media) que usa el optimizador de consultas.

```sql
ANALYZE TABLE realestate_lab.bronze.listings COMPUTE STATISTICS FOR ALL COLUMNS;
```

![ANALYZE TABLE](img/05-ANALYZE-TABLE.png)

`DESCRIBE TABLE EXTENDED` muestra el esquema inferido: `list_price` es `double`, `listing_date` es `date` y `last_updated` es `timestamp`.

```sql
DESCRIBE TABLE EXTENDED realestate_lab.bronze.listings;
```

![DESCRIBE TABLE EXTENDED](img/06-DESCRIBE-TABLE-EXTENDED.png)

Con PySpark, `describe()` devuelve count, mean, stddev, min y max de cada columna:

```python
df = spark.table("realestate_lab.bronze.listings")
display(df.describe())
```

## Ejercicio 3: Tipos de datos

### DECIMAL frente a DOUBLE

Con `DOUBLE`, `0.1 + 0.2` da `0.30000000000000004` y la comparación con `0.3` es `false`. Con `DECIMAL(2,1)` el resultado es exacto: `0.3` y `true`. Por eso los precios deben guardarse como `DECIMAL`.

![DOUBLE vs DECIMAL](img/07-DOUBLE-VS-DECIMAL.png)

Se crea la tabla silver con `CAST` explícito en cada columna y `list_price` como `DECIMAL(12,2)`:

```sql
CREATE OR REPLACE TABLE realestate_lab.silver.listings_typed AS
SELECT
  CAST(listing_id    AS INT)           AS listing_id,
  CAST(property_id   AS STRING)        AS property_id,
  CAST(agent_id      AS INT)           AS agent_id,
  CAST(city          AS STRING)        AS city,
  CAST(property_type AS STRING)        AS property_type,
  CAST(bedrooms      AS INT)           AS bedrooms,
  CAST(bathrooms     AS INT)           AS bathrooms,
  CAST(list_price    AS DECIMAL(12,2)) AS list_price,
  CAST(sqm           AS INT)           AS sqm,
  CAST(listing_date  AS DATE)          AS listing_date,
  CAST(last_updated  AS TIMESTAMP)     AS last_updated,
  CAST(status        AS STRING)        AS status
FROM realestate_lab.bronze.listings;
```

![listings_typed](img/08-CREAR-LISTINGS-TYPED.png)

### TIMESTAMP frente a TIMESTAMP_NTZ

Al cambiar la zona horaria de la sesión a `America/New_York`, `TIMESTAMP` se desplaza (09:00 UTC pasa a 05:00 con offset -04:00) y `TIMESTAMP_NTZ` se mantiene en 09:00. `TIMESTAMP_NTZ` es la opción adecuada para citas de visita locales, que no deben cambiar según la zona del usuario.

![TIMESTAMP vs NTZ](img/09-TIMESTAMP-VS-NTZ.png)

Se restablece la zona horaria a UTC:

![Reset UTC](img/10-RESET-TIMEZONE-UTC.png)

### ARRAY, MAP y STRUCT

Vista temporal con tres propiedades de ejemplo:

```sql
CREATE OR REPLACE TEMP VIEW listings_enriched AS
SELECT *
FROM VALUES
  ('PROP-001', ARRAY('Parking', 'Balcony', 'Storage'),
   MAP('energy_label', 'A', 'heating', 'central'),
   NAMED_STRUCT('street', 'Prinsengracht 10', 'city', 'Amsterdam', 'postal_code', '1015 DK')),
  ...
AS t(property_id, amenities, features, address);
```

![Vista enriquecida](img/11-VISTA-TIPOS-COMPLEJOS.png)

Acceso a cada tipo: índice para el `ARRAY`, clave para el `MAP` y punto para el `STRUCT`.

```sql
SELECT property_id, amenities[0] AS first_amenity,
       features['energy_label'] AS energy_label, address.city AS city
FROM listings_enriched;
```

![Consulta de tipos complejos](img/12-CONSULTA-TIPOS-COMPLEJOS.png)

## Ejercicio 4: Duplicados y valores nulos

### Detectar duplicados

`PROP-001`, `PROP-002` y `PROP-003` aparecen dos veces (el mismo inmueble reenviado con otro precio).

```sql
SELECT property_id, COUNT(*) AS occurrences
FROM realestate_lab.bronze.listings
GROUP BY property_id
HAVING COUNT(*) > 1;
```

![Duplicados](img/13-DUPLICADOS-HAVING.png)

### Conservar el listado más reciente (SQL)

`QUALIFY` filtra por el resultado de la función de ventana sin necesidad de subconsulta:

```sql
SELECT *
FROM realestate_lab.bronze.listings
QUALIFY ROW_NUMBER() OVER (PARTITION BY property_id ORDER BY last_updated DESC) = 1;
```

![QUALIFY](img/14-DEDUP-QUALIFY.png)

### Deduplicar con PySpark

Pasa de 33 a 30 filas al ordenar por `last_updated` descendente y aplicar `dropDuplicates`.

```python
df = spark.table("realestate_lab.bronze.listings")
df_dedup = df.orderBy(F.col("last_updated").desc()).dropDuplicates(["property_id"])
```

![Dedup PySpark](img/15-DEDUP-PYSPARK.png)

### Tratar los nulos

Se eliminan las filas sin `list_price` (33 a 31) y se rellenan `bedrooms` con 0, `bathrooms` con 1.0 y `status` con `'Unknown'`.

```python
df_clean = (df
    .dropna(subset=["list_price"])
    .fillna({"bedrooms": 0, "bathrooms": 1.0, "status": "Unknown"}))
```

![dropna y fillna](img/16-NULOS-DROPNA-FILLNA.png)

## Ejercicio 5: Joins

### Inner join con agentes

```python
joined = (listings
    .join(agents, F.col("l.agent_id") == F.col("a.agent_id"), "inner")
    .select("l.listing_id", "l.property_id", "l.city", "l.list_price", "a.agent_name", "a.agency"))
```

![Inner join](img/17-INNER-JOIN-AGENTES.png)

### Agentes sin listados

`left join` con agentes a la izquierda y filtro por `listing_id` nulo. Solo aparece Robert Mulder (108), de Canal Ring Realty.

![Agentes sin listados](img/18-AGENTES-SIN-LISTINGS.png)

### Listados sin vender

`left join` de listings con sales por `property_id` y filtro por `sale_id` nulo.

![Listados sin vender](img/19-LISTINGS-SIN-VENDER.png)

## Ejercicio 6: Pivot y unpivot

### PIVOT

Cuenta los listados activos por ciudad con una columna por tipo de propiedad. Las combinaciones sin datos salen como `null`.

```sql
SELECT *
FROM (SELECT city, property_type FROM realestate_lab.bronze.listings WHERE status = 'Active')
PIVOT (COUNT(*) FOR property_type IN ('Apartment', 'House', 'Studio', 'Villa'))
ORDER BY city;
```

![PIVOT](img/20-PIVOT-TIPO-PROPIEDAD.png)

### UNPIVOT

Convierte los 12 meses en filas: 7 ciudades por 12 meses dan 84 filas.

```sql
SELECT *
FROM realestate_lab.bronze.market_stats
UNPIVOT (avg_price FOR month IN (Jan, Feb, Mar, Apr, May, Jun, Jul, Aug, Sep, Oct, Nov, Dec));
```

![UNPIVOT](img/21-UNPIVOT-MERCADO.png)

## Limpieza

Se elimina el catálogo con todo su contenido:

```sql
DROP CATALOG IF EXISTS realestate_lab CASCADE;
```

![Limpieza](img/22-LIMPIEZA-CATALOGO.png)

## Conceptos

- **`ANALYZE TABLE`:** calcula estadísticas de columnas para que el optimizador elija mejores planes.
- **`DECIMAL` frente a `DOUBLE`:** `DOUBLE` es binario y acumula errores de redondeo; `DECIMAL` es exacto y adecuado para dinero.
- **`TIMESTAMP` frente a `TIMESTAMP_NTZ`:** el primero se guarda en UTC y se muestra según la zona de la sesión; el segundo se guarda tal cual, sin conversión.
- **`ARRAY`, `MAP`, `STRUCT`:** columnas anidadas; se accede con `[índice]`, `['clave']` y `.campo`.
- **`ROW_NUMBER()` con `QUALIFY`:** deduplicación declarativa que conserva una fila por clave.
- **`dropna` y `fillna`:** eliminan o rellenan nulos según reglas de negocio por columna.
- **`left join` con filtro de nulos:** patrón anti-join para hallar filas sin correspondencia.
- **`PIVOT` y `UNPIVOT`:** convierten filas en columnas y columnas en filas.
