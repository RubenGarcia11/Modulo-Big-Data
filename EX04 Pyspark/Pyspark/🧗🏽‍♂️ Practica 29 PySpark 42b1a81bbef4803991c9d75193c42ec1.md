# 🧗🏽‍♂️ Practica 29: PySpark

Date: December 3, 2026
Publicar a alumnos: Yes
Status: In progress
check: No

![image.png](image.png)

## Sección 0. Preparar el entorno de trabajo

### Antes de empezar

|  | Databricks Serverless | Tutorial 1: local | Tutorial 2: Docker |
| --- | --- | --- | --- |
| Catálogo de tablas | Unity Catalog: `workspace.practica_spark` | Hive (Derby): `practica_spark` | Hive (Derby): `practica_spark` |
| Carpeta de datos (`RUTA`) | `/Volumes/workspace/practica_spark/datos` | `C:/SparkLocal/workspace/datos/practica_spark` | `/opt/datos/practica_spark` |
| Broker para las preguntas 18 a 21 | Namespace de **Event Hubs** de la Clase 29 (Paso previo D) | Contenedor `kafka` de la Clase 29 (Paso previo B) | Contenedor `kafka` del clúster (Paso previo A) |
1. **Derby admite una sola sesión a la vez** (local y Docker): cierra con `spark.stop()` los notebooks de las clases anteriores antes de empezar.
2. **Kafka** (preguntas 18 a 21). Se usan los topics de la Clase 29 (`envios`, `telemetria`, `pagos`, `maquinas` y `alertas`). Arranca el contenedor (`docker compose start kafka` en `C:\cursos\spark-cluster`, o `docker compose start` en `C:\SparkLocal\kafka`). Si borraste el contenedor con `docker compose down`, vuelve a crearlo y a crear los topics (Clase 29, Pasos previos A, B y C). En Databricks, si borraste el namespace de Event Hubs, vuelve a crearlo (Paso previo D) y pega su nombre y su cadena de conexión en la celda de configuración.
3. **Si no vas a hacer las preguntas de Kafka** (por ejemplo, porque tu cuenta de Databricks Free Edition no llega a Event Hubs), pon `USAR_KAFKA = False` en la celda de configuración. El resto de la práctica no lo necesita.
4. Si la celda de configuración da un error de Hive en el Tutorial 1, repite el paso previo de la Clase 27 (`winutils.exe chmod`) y reinicia el kernel.

### Celda 1 · Configuración común

Parte de la celda de la Clase 29: catálogo de Hive, conector de Kafka, ajustes de streaming y conexión con el broker.

```python
import os
from pathlib import Path

# 1. Detectar el entorno
if "DATABRICKS_RUNTIME_VERSION" in os.environ:
    ENTORNO = "databricks"
elif Path("/opt/datos").is_dir():
    ENTORNO = "docker"            # contenedor jupyter del Tutorial 2
else:
    ENTORNO = "local"             # Spark local del Tutorial 1

# 2. Carpeta base de los datos (fuera de Databricks)
if ENTORNO == "docker":
    BASE = "/opt/datos"
elif os.name == "nt":
    BASE = "C:/SparkLocal/workspace/datos"
else:
    BASE = str(Path.home() / "spark_datos")                    # por si alguien usa Linux o macOS

# 3. ¿Vas a hacer las preguntas de Kafka (18 a 21)? Necesitan el broker de la Clase 29
USAR_KAFKA = True

# 4. SparkSession: en Databricks ya existe; en los otros dos se crea con el catálogo de Hive
#    y, si se usa Kafka, con su conector
if ENTORNO != "databricks":
    import pyspark
    from pyspark.sql import SparkSession

    builder = SparkSession.builder.appName("practica_spark").enableHiveSupport()
    if USAR_KAFKA:
        builder = builder.config(
            "spark.jars.packages", f"org.apache.spark:spark-sql-kafka-0-10_2.13:{pyspark.__version__}")
    if ENTORNO == "local":
        builder = (
            builder.master("local[*]")
            .config("spark.sql.warehouse.dir", f"{BASE}/warehouse")
            .config("spark.hadoop.javax.jdo.option.ConnectionURL",
                    f"jdbc:derby:;databaseName={BASE}/metastore/metastore_db;create=true")
        )
        if os.name == "nt":       # Windows: caché de JARs y carpeta temporal de Hive del Tutorial 1
            builder = (
                builder.config("spark.jars.ivy", "C:/SparkLocal/tools/cache/ivy2")
                .config("spark.hadoop.hive.exec.scratchdir", "C:/SparkLocal/tmp/hive")
            )
    spark = builder.getOrCreate()
    spark.sparkContext.setLogLevel("ERROR")

# 5. Ajustes de las clases de streaming
spark.conf.set("spark.sql.shuffle.partitions", "4")
spark.conf.set("spark.sql.session.timeZone", "UTC")

# 6. Base de datos de las tablas (BD) y carpeta de ficheros de la práctica (RUTA)
if ENTORNO == "databricks":
    spark.sql("CREATE SCHEMA IF NOT EXISTS workspace.practica_spark")
    spark.sql("CREATE VOLUME IF NOT EXISTS workspace.practica_spark.datos")
    BD = "workspace.practica_spark"
    RUTA = "/Volumes/workspace/practica_spark/datos"
else:
    spark.sql("CREATE DATABASE IF NOT EXISTS practica_spark")
    BD = "practica_spark"
    RUTA = f"{BASE}/practica_spark"
Path(RUTA).mkdir(parents=True, exist_ok=True)

# 7. Conexión con el broker de la Clase 29: Kafka en Docker o Azure Event Hubs
USAR_EVENT_HUBS = ENTORNO == "databricks"
EH_NAMESPACE = "ehclase29jperez"                 # nombre de tu namespace
EH_CONEXION = "Endpoint=sb://...;SharedAccessKeyName=RootManageSharedAccessKey;SharedAccessKey=..."
if USAR_EVENT_HUBS:
    paquete = "kafkashaded.org.apache.kafka" if ENTORNO == "databricks" else "org.apache.kafka"
    KAFKA = {
        "kafka.bootstrap.servers": f"{EH_NAMESPACE}.servicebus.windows.net:9093",
        "kafka.security.protocol": "SASL_SSL",
        "kafka.sasl.mechanism": "PLAIN",
        "kafka.sasl.jaas.config": (
            f"{paquete}.common.security.plain.PlainLoginModule required "
            f'username="$ConnectionString" password="{EH_CONEXION}";'
        ),
        "kafka.request.timeout.ms": "60000",
        "kafka.session.timeout.ms": "30000",
    }
else:
    KAFKA = {"kafka.bootstrap.servers": "kafka:9092" if ENTORNO == "docker" else "localhost:9094"}

print("Entorno:", ENTORNO)
print("Versión de Spark:", spark.version)
print("Carpeta de datos:", RUTA)
print("Base de datos de las tablas:", BD)
print("Particiones de shuffle:", spark.conf.get("spark.sql.shuffle.partitions"))
```

**Salida esperada** (una de las tres):

```
# Databricks Serverless
Entorno: databricks
Versión de Spark: 4.x.x        (la que tenga Databricks en ese momento)
Carpeta de datos: /Volumes/workspace/practica_spark/datos
Base de datos de las tablas: workspace.practica_spark
Particiones de shuffle: 4

# Tutorial 1: Spark local en Windows
Entorno: local
Versión de Spark: 4.1.4
Carpeta de datos: C:/SparkLocal/workspace/datos/practica_spark
Base de datos de las tablas: practica_spark
Particiones de shuffle: 4

# Tutorial 2: clúster Docker
Entorno: docker
Versión de Spark: 4.1.4
Carpeta de datos: /opt/datos/practica_spark
Base de datos de las tablas: practica_spark
Particiones de shuffle: 4
```

---

### Celda 2 · Funciones auxiliares

Son las funciones de las Clases 28, 29 y 30, más `llega_lote()`, que deja varios ficheros de golpe en una carpeta.

```python
import io
import json
import time
import shutil
import contextlib
from pathlib import Path

from pyspark.sql import functions as F
from pyspark.sql.functions import col
from pyspark.sql.window import Window

PARTICIONES = 3        # los topics de la Clase 29 tienen 3 particiones

# --- Ficheros y tablas (Clases 27 y 28) -----------------------------------------
def preparar_carpeta(nombre):
    """Borra (si existe) y crea vacía la carpeta RUTA/nombre. Devuelve su ruta."""
    carpeta = Path(f"{RUTA}/{nombre}")
    shutil.rmtree(carpeta, ignore_errors=True)
    carpeta.mkdir(parents=True)
    return str(carpeta)

def llega_fichero(carpeta, nombre, registros):
    """Simula la llegada de un fichero JSON Lines con una lista de diccionarios."""
    Path(carpeta).mkdir(parents=True, exist_ok=True)
    lineas = "".join(json.dumps(r, ensure_ascii=False) + "\n" for r in registros)
    Path(f"{carpeta}/{nombre}").write_text(lineas, encoding="utf-8")

def llega_lote(carpeta, lote):
    """Simula la llegada de un lote: un diccionario {nombre_fichero: lista de registros}."""
    for nombre, registros in lote.items():
        llega_fichero(carpeta, nombre, registros)

def guardar_en_tabla(tabla):
    """Función para foreachBatch: añade cada micro-batch a la tabla, con su número."""
    def escribir(df_lote, id_lote):
        (df_lote.withColumn("micro_batch", F.lit(id_lote))
         .write.mode("append").saveAsTable(tabla))
    return escribir

# --- Kafka (Clase 29) ------------------------------------------------------------
def enviar_a_kafka(topic, registros, clave):
    """Publica cada diccionario como un mensaje JSON, con el campo `clave` como clave."""
    filas = [(str(r[clave]), json.dumps(r, ensure_ascii=False)) for r in registros]
    (spark.createDataFrame(filas, "key STRING, value STRING")
     .coalesce(1)
     .write.format("kafka")
     .options(**KAFKA)
     .option("topic", topic)
     .save())

def posicion_final(topic):
    """Offset del siguiente mensaje de cada partición, en el formato de startingOffsets."""
    posiciones = {str(p): -2 for p in range(PARTICIONES)}
    ultimos = (spark.read.format("kafka").options(**KAFKA)
               .option("subscribe", topic)
               .option("startingOffsets", "earliest")
               .load()
               .groupBy("partition").agg(F.max("offset").alias("ultimo"))
               .collect())
    for fila in ultimos:
        posiciones[str(fila["partition"])] = fila["ultimo"] + 1
    return json.dumps({topic: posiciones})

# --- Optimización (Clase 30) -----------------------------------------------------
def contar_particiones(df):
    """Número de particiones que tienen al menos una fila."""
    return df.select(F.spark_partition_id().alias("p")).distinct().count()

def filas_por_particion(df):
    """Filas de cada partición no vacía, de mayor a menor."""
    filas = df.groupBy(F.spark_partition_id().alias("p")).count().collect()
    return sorted((f["count"] for f in filas), reverse=True)

def plan(df):
    """El plan físico de df.explain() como texto."""
    salida = io.StringIO()
    with contextlib.redirect_stdout(salida):
        df.explain()
    return salida.getvalue()

def hay_shuffle(df):
    """True si el plan tiene algún intercambio (shuffle) que no sea un broadcast."""
    return any("Exchange" in linea and "BroadcastExchange" not in linea
               for linea in plan(df).splitlines())

def cachear(df):
    """Intenta guardar el DataFrame en caché. False si el entorno no lo permite."""
    try:
        df.cache()
        return True
    except Exception:
        return False

def nivel_de_cache(df):
    """Dónde guarda Spark el DataFrame en caché: memoria, disco, ambos o ninguno."""
    nivel = df.storageLevel
    sitios = [n for n, usa in [("memoria", nivel.useMemory), ("disco", nivel.useDisk)] if usa]
    return " + ".join(sitios) if sitios else "sin caché"

def ficheros_de_datos(carpeta):
    """Número de ficheros de datos (part-...) dentro de una carpeta y sus subcarpetas."""
    return len([p for p in Path(carpeta).rglob("part-*") if p.is_file()])

print("Funciones auxiliares listas")
```

**Salida esperada:**

```
Funciones auxiliares listas
```

---

### Celda 3 · Datasets sintéticos

| Dataset | Tipo | Contenido |
| --- | --- | --- |
| `tiendas` | Dimensión (7 filas) | Código, nombre, ciudad, región y fecha de apertura de cada tienda. La de Bilbao (`T-07`) abrió el 28/11/2026 |
| `productos` | Dimensión (9 filas) | SKU, nombre, categoría, precio e IVA. El turrón (`P-09`) aún no se ha vendido |
| `ventas` | Hechos (20 000 filas, Parquet) | Una línea por venta entre el 01/09/2026 y el 30/11/2026: tienda, producto, unidades, canal (`web` o `tienda`) y descuento (`NULL` si no hay). 21 líneas tienen la tienda `T-99`, que no existe |
| `clientes_cambios` | Registro de cambios (8 filas) | Cambios de email, ciudad y nivel de los clientes del programa de fidelización |

Las preguntas de streaming, de Kafka y de optimización generan sus propios datos en el bloque **Datos de la pregunta**.

Las ventas se generan con `spark.range()` y números pseudoaleatorios calculados con **aritmética entera**: dan exactamente los mismos datos en los tres entornos.

```python
from datetime import date

# 1. Tiendas (dimensión): T-07 todavía no ha vendido nada
tiendas = spark.createDataFrame(
    [("T-01", "Mercavía Sol", "Madrid", "Centro", date(2019, 3, 1)),
     ("T-02", "Mercavía Chamartín", "Madrid", "Centro", date(2021, 6, 15)),
     ("T-03", "Mercavía Gràcia", "Barcelona", "Este", date(2020, 9, 1)),
     ("T-04", "Mercavía Ruzafa", "Valencia", "Este", date(2022, 2, 1)),
     ("T-05", "Mercavía Triana", "Sevilla", "Sur", date(2018, 11, 20)),
     ("T-06", "Mercavía Soho", "Málaga", "Sur", date(2023, 4, 10)),
     ("T-07", "Mercavía Indautxu", "Bilbao", "Norte", date(2026, 11, 28))],
    "id_tienda STRING, tienda STRING, ciudad STRING, region STRING, apertura DATE",
)

# 2. Productos (dimensión): P-09 es un producto de Navidad que aún no se ha vendido
productos = spark.createDataFrame(
    [("P-01", "Aceite de oliva 1 L", "Despensa", 8.95, 0.10),
     ("P-02", "Café molido 250 g", "Desayuno", 3.40, 0.10),
     ("P-03", "Yogur natural x4", "Lácteos", 1.85, 0.10),
     ("P-04", "Detergente 3 L", "Limpieza", 11.50, 0.21),
     ("P-05", "Vino tinto crianza", "Bebidas", 7.90, 0.21),
     ("P-06", "Agua mineral 6x1,5 L", "Bebidas", 3.10, 0.10),
     ("P-07", "Papel higiénico 12 rollos", "Limpieza", 5.75, 0.21),
     ("P-08", "Galletas integrales", "Desayuno", 2.60, 0.10),
     ("P-09", "Turrón artesano", "Dulces", 12.90, 0.10)],
    "sku STRING, producto STRING, categoria STRING, precio DOUBLE, iva DOUBLE",
)

# 3. Ventas (hechos): 20 000 líneas entre el 1 de septiembre y el 30 de noviembre de 2026.
#    r1, r2 y r3 son números pseudoaleatorios calculados con aritmética entera:
#    dan el mismo resultado en todos los entornos.
idv = F.col("id")
r1 = (idv * 2654435761) % 1000003
r2 = (idv * 40503 + 7919) % 999983
r3 = (idv * 69069 + 1) % 1000033
tienda = (F.when(r1 % 20 < 6, "T-01").when(r1 % 20 < 10, "T-02").when(r1 % 20 < 13, "T-03")
           .when(r1 % 20 < 16, "T-04").when(r1 % 20 < 18, "T-05").otherwise("T-06"))
sku = (F.when(r2 % 20 < 4, "P-01").when(r2 % 20 < 6, "P-02").when(r2 % 20 < 9, "P-03")
        .when(r2 % 20 < 10, "P-04").when(r2 % 20 < 13, "P-05").when(r2 % 20 < 16, "P-06")
        .when(r2 % 20 < 18, "P-07").otherwise("P-08"))
(spark.range(0, 20_000, numPartitions=4)
 .select(
     F.concat(F.lit("V-"), F.lpad(idv.cast("string"), 5, "0")).alias("id_venta"),
     F.date_add(F.lit("2026-09-01").cast("date"), ((r1 / 20).cast("long") % 91).cast("int")).alias("fecha"),
     F.when(idv % 997 == 0, F.lit("T-99")).otherwise(tienda).alias("id_tienda"),
     sku.alias("sku"),
     ((r3 % 5) + 1).cast("int").alias("unidades"),
     F.when((r3 / 5).cast("long") % 4 == 0, "web").otherwise("tienda").alias("canal"),
     F.when(idv % 10 == 0, 0.10).when(idv % 10 == 5, 0.05).alias("descuento"),
 )
 .write.mode("overwrite").parquet(f"{RUTA}/ventas"))

# 4. Cambios de los clientes del programa de fidelización (CRM)
clientes_cambios = spark.createDataFrame(
    [("CL-101", "2026-09-04", "ana.ruiz@correo.es", "Madrid", "plata"),
     ("CL-102", "2026-09-10", "jordi.puig@correo.es", "Barcelona", "bronce"),
     ("CL-101", "2026-10-02", "ana.ruiz@correo.es", "Madrid", "oro"),
     ("CL-103", "2026-10-15", "lucia.mora@correo.es", "Sevilla", "bronce"),
     ("CL-102", "2026-11-03", "jordi.puig@empresa.es", "Barcelona", "plata"),
     ("CL-101", "2026-11-20", "ana.ruiz@empresa.es", "Getafe", "oro"),
     ("CL-104", "2026-11-21", "pablo.leon@correo.es", "Málaga", "bronce"),
     ("CL-103", "2026-11-25", "lucia.mora@correo.es", "Sevilla", "bronce")],
    "id_cliente STRING, actualizado STRING, email STRING, ciudad STRING, nivel STRING",
).withColumn("actualizado", F.to_date("actualizado"))

ventas = spark.read.parquet(f"{RUTA}/ventas")
print("Tiendas:", tiendas.count(), "| productos:", productos.count(),
      "| ventas:", ventas.count(), "| cambios de clientes:", clientes_cambios.count())
ventas.printSchema()
ventas.orderBy("id_venta").show(5)
```

**Salida esperada:**

```
Tiendas: 7 | productos: 9 | ventas: 20000 | cambios de clientes: 8
root
 |-- id_venta: string (nullable = true)
 |-- fecha: date (nullable = true)
 |-- id_tienda: string (nullable = true)
 |-- sku: string (nullable = true)
 |-- unidades: integer (nullable = true)
 |-- canal: string (nullable = true)
 |-- descuento: double (nullable = true)

+--------+----------+---------+----+--------+------+---------+
|id_venta|     fecha|id_tienda| sku|unidades| canal|descuento|
+--------+----------+---------+----+--------+------+---------+
| V-00000|2026-09-01|     T-99|P-08|       2|   web|      0.1|
| V-00001|2026-09-05|     T-06|P-01|       1|tienda|     NULL|
| V-00002|2026-09-10|     T-06|P-02|       5|tienda|     NULL|
| V-00003|2026-11-04|     T-04|P-03|       4|tienda|     NULL|
| V-00004|2026-11-09|     T-04|P-05|       3|tienda|     NULL|
+--------+----------+---------+----+--------+------+---------+
only showing top 5 rows
```

---

## Sección 1. Clase 27 · Agregaciones, joins, ventanas, Spark SQL y escritura

### Pregunta 1 · Resumen global de las ventas

**Contenido:** Agregaciones sobre todo el DataFrame y nulos (Clase 27)

#### Enunciado

El director financiero de Mercavía quiere una única fila con el resumen del trimestre a partir de `ventas`:

- `ventas`: número de líneas de venta.
- `con_descuento`: número de líneas que tienen descuento (la columna `descuento` es `NULL` cuando no lo hay).
- `unidades`: unidades vendidas en total.
- `tiendas`: número de códigos de tienda distintos que aparecen en las ventas.
- `primera` y `ultima`: primera y última fecha de venta.
- `pct_descuento`: porcentaje de líneas con descuento, redondeado a 1 decimal.

Muestra el resultado con `show()`, con las columnas en ese orden.

#### Salida esperada

```
+------+-------------+--------+-------+----------+----------+-------------+
|ventas|con_descuento|unidades|tiendas|   primera|    ultima|pct_descuento|
+------+-------------+--------+-------+----------+----------+-------------+
| 20000|         4000|   59989|      7|2026-09-01|2026-11-30|         20.0|
+------+-------------+--------+-------+----------+----------+-------------+
```

---

### Pregunta 2 · Facturación por región y categoría

**Contenido:** Joins con broadcast, groupBy, WHERE y HAVING (Clase 27)

#### Enunciado

1. Construye el DataFrame **`lineas`**: cada venta con los datos de su tienda y de su producto (joins `inner` con `tiendas` por `id_tienda` y con `productos` por `sku`, pidiendo **broadcast** de las dos tablas pequeñas) y una columna `importe` = `unidades × precio × (1 − descuento)`, tratando el descuento nulo como 0 y redondeando a 2 decimales. Imprime cuántas líneas tiene.
2. Con `lineas`, calcula por `region` y `categoria`: `ventas` (líneas), `unidades` y `facturacion` (suma de `importe` redondeada a 2 decimales). Quédate solo con los grupos que facturan **10 000 € o más** y ordena por región (A-Z) y facturación (de mayor a menor).

📌 `lineas` se reutiliza en las preguntas 3, 4, 5, 7, 8 y 10.

#### Salida esperada

```
Líneas enriquecidas: 19979
+------+---------+------+--------+-----------+
|region|categoria|ventas|unidades|facturacion|
+------+---------+------+--------+-----------+
|Centro| Despensa|  2008|    6012|    53007.1|
|Centro|  Bebidas|  2990|    8958|   48474.63|
|Centro| Limpieza|  1503|    4500|    34023.5|
|Centro| Desayuno|  1995|    5988|   17693.08|
|  Este| Despensa|  1191|    3582|   31607.71|
|  Este|  Bebidas|  1803|    5423|   29341.69|
|  Este| Limpieza|   896|    2712|   20523.98|
|  Este| Desayuno|  1196|    3602|   10643.66|
|   Sur| Despensa|   799|    2379|   20947.37|
|   Sur|  Bebidas|  1203|    3620|   19684.46|
|   Sur| Limpieza|   599|    1787|   13434.88|
+------+---------+------+--------+-----------+
```

---

### Pregunta 3 · Canal web y descuentos por tienda

**Contenido:** Agregaciones condicionales (Clase 27)

#### Enunciado

Marketing quiere, **en una sola pasada** sobre `lineas` y para cada `tienda` (nombre de la tienda):

- `ventas`: líneas totales.
- `ventas_web`: líneas del canal `web`.
- `facturacion_web`: suma del importe de las líneas web, redondeada a 2 decimales.
- `ticket_medio_dto`: importe medio de las líneas **con** descuento, redondeado a 2 decimales.
- `ticket_medio_sin_dto`: importe medio de las líneas **sin** descuento, redondeado a 2 decimales.
- `pct_web`: porcentaje de líneas web, redondeado a 1 decimal.

Ordena por el nombre de la tienda. No se puede usar `filter()` antes de agrupar.

#### Salida esperada

```
+------------------+------+----------+---------------+----------------+--------------------+-------+
|            tienda|ventas|ventas_web|facturacion_web|ticket_medio_dto|ticket_medio_sin_dto|pct_web|
+------------------+------+----------+---------------+----------------+--------------------+-------+
|Mercavía Chamartín|  4000|       998|       16126.72|           14.88|               16.47|   25.0|
|   Mercavía Gràcia|  2993|       738|       12078.12|            15.4|               16.42|   24.7|
|   Mercavía Ruzafa|  2995|       757|       12268.77|           15.32|               16.44|   25.3|
|     Mercavía Soho|  2004|       513|        8335.19|           14.87|                16.3|   25.6|
|      Mercavía Sol|  5986|      1502|       24235.67|           15.29|               16.37|   25.1|
|   Mercavía Triana|  2001|       486|        7783.91|           15.02|               16.45|   24.3|
+------------------+------+----------+---------------+----------------+--------------------+-------+
```

---

### Pregunta 4 · Cuadro de facturación por región y mes

**Contenido:** Tablas dinámicas (pivot) y fechas (Clase 27)

#### Enunciado

Dirección quiere un cuadro con una fila por `region` y una columna por mes (`2026-09`, `2026-10` y `2026-11`, en ese orden) con la facturación de `lineas`, redondeada a 2 decimales, y una columna final `total` con la suma de los tres meses (redondeada a 2 decimales). Ordena de mayor a menor `total`.

El mes se obtiene de la columna `fecha` con el formato `yyyy-MM`.

#### Salida esperada

```
+------+--------+--------+--------+---------+
|region| 2026-09| 2026-10| 2026-11|    total|
+------+--------+--------+--------+---------+
|Centro|51709.07|56801.44|52795.37|161305.88|
|  Este|32393.17|32456.07| 32238.0| 97087.24|
|   Sur|20038.38|23075.12|21325.55| 64439.05|
+------+--------+--------+--------+---------+
```

---

### Pregunta 5 · Días laborables frente a fines de semana

**Contenido:** Funciones de fecha (Clase 27)

#### Enunciado

El área de operaciones quiere saber si se factura más los fines de semana. Con `lineas`, calcula por mes (`yyyy-MM`) y tipo de día (`"fin de semana"` si la fecha es sábado o domingo, `"laborable"` en otro caso):

- `dias`: número de días distintos con ventas.
- `ventas`: líneas.
- `facturacion_por_dia`: facturación total dividida entre el número de días distintos, redondeada a 2 decimales.

Ordena por mes y tipo de día.

#### Salida esperada

```
+-------+-------------+----+------+-------------------+
|    mes|     tipo_dia|dias|ventas|facturacion_por_dia|
+-------+-------------+----+------+-------------------+
|2026-09|fin de semana|   8|  1723|            3508.71|
|2026-09|    laborable|  22|  4740|            3457.77|
|2026-10|fin de semana|   9|  2016|            3598.99|
|2026-10|    laborable|  22|  4923|            3633.72|
|2026-11|fin de semana|   9|  1966|            3503.74|
|2026-11|    laborable|  21|  4611|            3563.11|
+-------+-------------+----+------+-------------------+
```

---

### Pregunta 6 · Controles de integridad antes de cargar

**Contenido:** Joins left_anti y left_semi (controles de integridad) (Clase 27)

#### Enunciado

Antes de publicar los informes, el equipo de datos comprueba la calidad del modelo. Usando **`ventas`, `tiendas` y `productos`** (no `lineas`), imprime:

1. Cuántas ventas apuntan a una tienda que no existe y qué códigos de tienda son.
2. La lista de nombres de las tiendas sin ninguna venta.
3. La lista de nombres de los productos sin ninguna venta.
4. Cuántos productos tienen al menos una venta, con un join que no duplique productos.

#### Salida esperada

```
Ventas con tienda desconocida: 21 | tiendas: ['T-99']
Tiendas sin ventas: ['Mercavía Indautxu']
Productos sin ventas: ['Turrón artesano']
Productos con alguna venta: 8
```

---

### Pregunta 7 · Los productos más vendidos de cada región

**Contenido:** Funciones de ventana: ranking (Clase 27)

#### Enunciado

Calcula con `lineas`, por `region` y `producto`, las `unidades` vendidas y la `facturacion` (redondeada a 2 decimales). Después obtén el **top 3 por unidades** de cada región con una función de ranking que **no deje fuera a los empatados** y que **no salte puestos**, en una columna `puesto`.

Muestra `region`, `puesto`, `producto`, `unidades` y `facturacion`, ordenado por región, puesto y producto, sin truncar.

#### Salida esperada

```
+------+------+--------------------+--------+-----------+
|region|puesto|producto            |unidades|facturacion|
+------+------+--------------------+--------+-----------+
|Centro|1     |Aceite de oliva 1 L |6012    |53007.1    |
|Centro|2     |Agua mineral 6x1,5 L|4491    |13712.21   |
|Centro|3     |Vino tinto crianza  |4467    |34762.42   |
|Este  |1     |Aceite de oliva 1 L |3582    |31607.71   |
|Este  |2     |Yogur natural x4    |2731    |4970.2     |
|Este  |3     |Agua mineral 6x1,5 L|2724    |8319.85    |
|Sur   |1     |Aceite de oliva 1 L |2379    |20947.37   |
|Sur   |2     |Vino tinto crianza  |1830    |14218.93   |
|Sur   |3     |Yogur natural x4    |1803    |3293.16    |
+------+------+--------------------+--------+-----------+
```

---

### Pregunta 8 · Evolución mensual de dos tiendas

**Contenido:** Funciones de ventana: lag y acumulado (Clase 27)

#### Enunciado

Calcula la facturación mensual (`yyyy-MM`) de cada tienda a partir de `lineas` (columna `facturacion`, redondeada a 2 decimales) y añade, dentro de cada tienda y en orden de mes:

- `mes_anterior`: la facturación del mes anterior.
- `variacion_pct`: variación porcentual respecto al mes anterior, redondeada a 1 decimal.
- `acumulado`: facturación acumulada desde el primer mes, redondeada a 2 decimales.

Muestra solo `Mercavía Sol` y `Mercavía Soho`, ordenado por tienda y mes.

#### Salida esperada

```
+-------------+-------+-----------+------------+-------------+---------+
|       tienda|    mes|facturacion|mes_anterior|variacion_pct|acumulado|
+-------------+-------+-----------+------------+-------------+---------+
|Mercavía Soho|2026-09|   10616.24|        NULL|         NULL| 10616.24|
|Mercavía Soho|2026-10|   10325.51|    10616.24|         -2.7| 20941.75|
|Mercavía Soho|2026-11|   11148.57|    10325.51|          8.0| 32090.32|
| Mercavía Sol|2026-09|    31055.1|        NULL|         NULL|  31055.1|
| Mercavía Sol|2026-10|   34271.08|     31055.1|         10.4| 65326.18|
| Mercavía Sol|2026-11|    31355.9|    34271.08|         -8.5| 96682.08|
+-------------+-------+-----------+------------+-------------+---------+
```

---

### Pregunta 9 · Versión vigente de los clientes del programa de fidelización

**Contenido:** Spark SQL: CTE y ROW_NUMBER (Clase 27)

#### Enunciado

El CRM envía todos los cambios de los clientes del programa de fidelización (`clientes_cambios`). Resuelve **con Spark SQL** (vista temporal + una CTE) la versión vigente de cada cliente (la de `actualizado` más reciente) y añade una columna `cambios` con el número de registros de ese cliente. Muestra `id_cliente`, `actualizado`, `email`, `ciudad`, `nivel` y `cambios`, ordenado por cliente, sin truncar.

Después comprueba con la API de DataFrames (`Window` + `row_number()`) que se obtienen los mismos `id_cliente`, `email`, `ciudad` y `nivel`, e imprime el resultado de la comparación.

#### Salida esperada

```
+----------+-----------+---------------------+---------+------+-------+
|id_cliente|actualizado|email                |ciudad   |nivel |cambios|
+----------+-----------+---------------------+---------+------+-------+
|CL-101    |2026-11-20 |ana.ruiz@empresa.es  |Getafe   |oro   |3      |
|CL-102    |2026-11-03 |jordi.puig@empresa.es|Barcelona|plata |2      |
|CL-103    |2026-11-25 |lucia.mora@correo.es |Sevilla  |bronce|2      |
|CL-104    |2026-11-21 |pablo.leon@correo.es |Málaga   |bronce|1      |
+----------+-----------+---------------------+---------+------+-------+

¿Misma respuesta con la API de DataFrames? True
```

---

### Pregunta 10 · Histórico particionado y tabla de resumen

**Contenido:** Escritura particionada y tablas del catálogo (Clase 27)

#### Enunciado

1. Escribe en Parquet, en `f"{RUTA}/ventas_por_mes"` y en modo `overwrite`, las columnas `id_venta`, `fecha`, `mes` (`yyyy-MM`), `region`, `tienda`, `producto`, `unidades` e `importe` de `lineas`, **particionando por `mes`**.
2. Imprime los nombres de las subcarpetas creadas (ordenados).
3. Lee la carpeta filtrando `mes == "2026-10"` e imprime cuántas filas tiene y la lista de sus columnas.
4. Con todo el histórico leído de la carpeta, calcula por `mes` y `region` las `ventas` y la `facturacion` (redondeada a 2 decimales) y guárdalo como la **tabla** `f"{BD}.resumen_mes_region"`. Comprueba que está registrada en el catálogo.
5. Con **Spark SQL** sobre la tabla, muestra por región el total de `ventas` y de `facturacion` (redondeada a 2 decimales), de mayor a menor facturación.

#### Salida esperada

```
Carpetas: ['mes=2026-09', 'mes=2026-10', 'mes=2026-11']
Ventas de octubre: 6939 | columnas: ['id_venta', 'fecha', 'region', 'tienda', 'producto', 'unidades', 'importe', 'mes']
¿Tabla registrada? True
+------+------+-----------+
|region|ventas|facturacion|
+------+------+-----------+
|Centro|  9986|  161305.88|
|  Este|  5988|   97087.24|
|   Sur|  4005|   64439.05|
+------+------+-----------+
```

---

## Sección 2. Clase 28 · Structured Streaming

> Todas las consultas usan `.trigger(availableNow=True)`, que es el único trigger que admite Databricks Serverless, y cada ejecución simula una ejecución de un job programado. Define cada flujo (`readStream`) **después** de que llegue el primer lote: sobre una carpeta que todavía no existe, `readStream` da error.
> 

### Pregunta 11 · Pedidos online listos para preparar

**Contenido:** Primera consulta en streaming, maxFilesPerTrigger y sink memory (Clase 28)

#### Enunciado

La tienda online de Mercavía deja cada 15 minutos un fichero con los pedidos. Crea un flujo sobre la carpeta `entrada` que lea **un fichero por micro-batch**, se quede solo con los pedidos `pagado` y añada:

- `envio`: 3,95 € si el importe es menor de 50 €; 0 en otro caso.
- `total`: `importe + envio`, redondeado a 2 decimales.

Escribe el resultado en el sink `memory` con el nombre `q11_pedidos` (modo `append`, trigger `availableNow`, checkpoint en `f"{base}/checkpoint"`) y, al terminar, imprime si el DataFrame es un flujo, cuántos micro-batches han tenido datos y la tabla con `pedido`, `cliente`, `importe`, `envio` y `total`, ordenada por pedido.

**Datos de la pregunta** (cópialos tal cual al principio de la celda):

```python
base = preparar_carpeta("q11_pedidos_online")
entrada = f"{base}/entrada"
llega_lote(entrada, {
    "pedidos_1000.json": [
        {"pedido": "PO-1", "cliente": "CL-101", "importe": 42.30, "estado": "pagado"},
        {"pedido": "PO-2", "cliente": "CL-102", "importe": 87.10, "estado": "cancelado"},
        {"pedido": "PO-3", "cliente": "CL-103", "importe": 64.00, "estado": "pagado"},
    ],
    "pedidos_1015.json": [
        {"pedido": "PO-4", "cliente": "CL-104", "importe": 19.95, "estado": "pagado"},
        {"pedido": "PO-5", "cliente": "CL-101", "importe": 120.00, "estado": "pagado"},
    ],
    "pedidos_1030.json": [
        {"pedido": "PO-6", "cliente": "CL-102", "importe": 49.99, "estado": "pagado"},
        {"pedido": "PO-7", "cliente": "CL-105", "importe": 15.00, "estado": "cancelado"},
    ],
})
```

#### Salida esperada

```
¿Es un flujo? True
Micro-batches con datos: 3
+------+-------+-------+-----+-----+
|pedido|cliente|importe|envio|total|
+------+-------+-------+-----+-----+
|  PO-1| CL-101|   42.3| 3.95|46.25|
|  PO-3| CL-103|   64.0|  0.0| 64.0|
|  PO-4| CL-104|  19.95| 3.95| 23.9|
|  PO-5| CL-101|  120.0|  0.0|120.0|
|  PO-6| CL-102|  49.99| 3.95|53.94|
+------+-------+-------+-----+-----+
```

---

### Pregunta 12 · Carga incremental de los tickets de caja

**Contenido:** Checkpoint e ingesta incremental (Clase 28)

#### Enunciado

Las cajas de las tiendas dejan ficheros de tickets cada hora. Escribe un job que lea la carpeta `entrada` como flujo (esquema `ticket STRING, tienda STRING, caja INT, importe DOUBLE`) y lo cargue en Parquet en la carpeta `destino`, con trigger `availableNow` y checkpoint en `f"{base}/checkpoint"`. Encapsúlalo en una función que, al terminar, imprima las filas leídas en esa ejecución y las filas totales del destino.

Simula **tres ejecuciones**: después de que llegue `LOTE_1`, después de que llegue `LOTE_2` y sin ficheros nuevos. Al final, muestra del destino el número de tickets y el importe total (redondeado a 2 decimales) por tienda.

**Datos de la pregunta** (cópialos tal cual al principio de la celda):

```python
base = preparar_carpeta("q12_tickets_cajas")
entrada, destino = f"{base}/entrada", f"{base}/destino"
LOTE_1 = {"caja_0900.json": [
    {"ticket": "TK-01", "tienda": "T-01", "caja": 1, "importe": 23.40},
    {"ticket": "TK-02", "tienda": "T-01", "caja": 2, "importe": 8.15},
    {"ticket": "TK-03", "tienda": "T-03", "caja": 1, "importe": 54.90},
]}
LOTE_2 = {
    "caja_1000.json": [
        {"ticket": "TK-04", "tienda": "T-02", "caja": 1, "importe": 12.00},
        {"ticket": "TK-05", "tienda": "T-03", "caja": 2, "importe": 31.75},
    ],
    "caja_1100.json": [
        {"ticket": "TK-06", "tienda": "T-01", "caja": 1, "importe": 6.60},
    ],
}
```

#### Salida esperada

```
Ejecución 1: leídas = 3 | en el destino = 3
Ejecución 2: leídas = 3 | en el destino = 6
Ejecución 3: leídas = 0 | en el destino = 6
+------+-------+-------+
|tienda|tickets|importe|
+------+-------+-------+
|  T-01|      3|  38.15|
|  T-02|      1|   12.0|
|  T-03|      2|  86.65|
+------+-------+-------+
```

---

### Pregunta 13 · Resumen de devoluciones que se actualiza

**Contenido:** Agregaciones con estado y modo complete (Clase 28)

#### Enunciado

Atención al cliente quiere un resumen de devoluciones por `motivo` que se actualice con cada fichero: `devoluciones` (número), `importe` (suma, redondeada a 2 decimales) e `importe_medio` (media, redondeada a 2 decimales).

Escribe la agregación en el sink `memory` con el nombre `q13_devoluciones`, en el modo de salida que deja **la tabla entera** en cada ejecución, con trigger `availableNow` y checkpoint en `f"{base}/checkpoint"`. Haz dos ejecuciones (después del lunes y después del martes) y, tras cada una, muestra la tabla ordenada por número de devoluciones (de mayor a menor) y motivo.

**Datos de la pregunta** (cópialos tal cual al principio de la celda):

```python
base = preparar_carpeta("q13_devoluciones")
entrada = f"{base}/entrada"
LUNES = {"devoluciones_lunes.json": [
    {"devolucion": "D-1", "motivo": "caducado", "importe": 3.40},
    {"devolucion": "D-2", "motivo": "roto", "importe": 11.50},
    {"devolucion": "D-3", "motivo": "caducado", "importe": 1.85},
    {"devolucion": "D-4", "motivo": "error de pedido", "importe": 7.90},
]}
MARTES = {"devoluciones_martes.json": [
    {"devolucion": "D-5", "motivo": "roto", "importe": 5.75},
    {"devolucion": "D-6", "motivo": "caducado", "importe": 2.60},
    {"devolucion": "D-7", "motivo": "no le gusta", "importe": 8.95},
]}
```

#### Salida esperada

```
Después del lunes:
+---------------+------------+-------+-------------+
|         motivo|devoluciones|importe|importe_medio|
+---------------+------------+-------+-------------+
|       caducado|           2|   5.25|         2.63|
|error de pedido|           1|    7.9|          7.9|
|           roto|           1|   11.5|         11.5|
+---------------+------------+-------+-------------+

Después del martes:
+---------------+------------+-------+-------------+
|         motivo|devoluciones|importe|importe_medio|
+---------------+------------+-------+-------------+
|       caducado|           3|   7.85|         2.62|
|           roto|           2|  17.25|         8.63|
|error de pedido|           1|    7.9|          7.9|
|    no le gusta|           1|   8.95|         8.95|
+---------------+------------+-------+-------------+
```

---

### Pregunta 14 · Qué emite cada modo de salida

**Contenido:** Modos de salida update y complete con foreachBatch (Clase 28)

#### Enunciado

Se cuentan las unidades escaneadas por `seccion` (`F.sum("unidades")` con el alias `unidades`). Lanza la **misma** agregación con dos consultas, una en modo `update` y otra en modo `complete`, que guarden cada micro-batch en las tablas `f"{BD}.q14_salida_update"` y `f"{BD}.q14_salida_complete"` con la función `guardar_en_tabla()` (cada consulta con su propio checkpoint: `f"{base}/checkpoint_update"` y `f"{base}/checkpoint_complete"`).

Ejecuta las dos consultas después de `LOTE_1` y otra vez después de `LOTE_2`. Para cada modo, imprime cuántas filas se emitieron en el **micro-batch 1** y muéstralas ordenadas por sección.

**Datos de la pregunta** (cópialos tal cual al principio de la celda):

```python
base = preparar_carpeta("q14_secciones")
entrada = f"{base}/entrada"
for modo in ["update", "complete"]:
    spark.sql(f"DROP TABLE IF EXISTS{BD}.q14_salida_{modo}")
LOTE_1 = {"escaneos_1.json": [
    {"escaneo": "E-1", "seccion": "Bebidas", "unidades": 6},
    {"escaneo": "E-2", "seccion": "Lácteos", "unidades": 4},
    {"escaneo": "E-3", "seccion": "Bebidas", "unidades": 2},
]}
LOTE_2 = {"escaneos_2.json": [
    {"escaneo": "E-4", "seccion": "Limpieza", "unidades": 1},
    {"escaneo": "E-5", "seccion": "Lácteos", "unidades": 3},
]}
```

#### Salida esperada

```
Modo update: filas emitidas en el micro-batch 1 = 2
+--------+--------+-----------+
| seccion|unidades|micro_batch|
+--------+--------+-----------+
|Limpieza|       1|          1|
| Lácteos|       7|          1|
+--------+--------+-----------+

Modo complete: filas emitidas en el micro-batch 1 = 3
+--------+--------+-----------+
| seccion|unidades|micro_batch|
+--------+--------+-----------+
| Bebidas|       8|          1|
|Limpieza|       1|          1|
| Lácteos|       7|          1|
+--------+--------+-----------+
```

---

### Pregunta 15 · Temperatura de los arcones congeladores cada 10 minutos

**Contenido:** Ventanas de tiempo fijas (Clase 28)

#### Enunciado

Los arcones congeladores de las tiendas envían su temperatura. Calidad necesita, por **ventana fija de 10 minutos** y arcón: `lecturas`, `media` (redondeada a 2 decimales), `maxima` y `alerta` (`True` si la máxima supera los **−15 °C**).

Usa el sink `memory` (`q15_arcones`) en modo `complete`, trigger `availableNow` y checkpoint en `f"{base}/checkpoint"`. Muestra `inicio` y `fin` de la ventana en formato `HH:mm`, `arcon`, `lecturas`, `media`, `maxima` y `alerta`, ordenado por inicio y arcón.

**Datos de la pregunta** (cópialos tal cual al principio de la celda):

```python
base = preparar_carpeta("q15_arcones")
entrada = f"{base}/entrada"
llega_fichero(entrada, "lecturas.json", [
    {"arcon": "AR-1", "momento": "2026-11-30 07:01:00", "temperatura": -19.2},
    {"arcon": "AR-2", "momento": "2026-11-30 07:03:00", "temperatura": -21.0},
    {"arcon": "AR-1", "momento": "2026-11-30 07:08:00", "temperatura": -18.4},
    {"arcon": "AR-1", "momento": "2026-11-30 07:12:00", "temperatura": -14.9},
    {"arcon": "AR-2", "momento": "2026-11-30 07:16:00", "temperatura": -20.6},
    {"arcon": "AR-1", "momento": "2026-11-30 07:19:00", "temperatura": -13.8},
    {"arcon": "AR-2", "momento": "2026-11-30 07:20:00", "temperatura": -19.9},
])
```

#### Salida esperada

```
+------+-----+-----+--------+------+------+------+
|inicio|  fin|arcon|lecturas| media|maxima|alerta|
+------+-----+-----+--------+------+------+------+
| 07:00|07:10| AR-1|       2| -18.8| -18.4| false|
| 07:00|07:10| AR-2|       1| -21.0| -21.0| false|
| 07:10|07:20| AR-1|       2|-14.35| -13.8|  true|
| 07:10|07:20| AR-2|       1| -20.6| -20.6| false|
| 07:20|07:30| AR-2|       1| -19.9| -19.9| false|
+------+-----+-----+--------+------+------+------+
```

---

### Pregunta 16 · Ventas por hora escritas solo cuando la hora está cerrada

**Contenido:** Watermark, modo append y sink de ficheros (Clase 28)

#### Enunciado

Las cajas envían los tickets con retraso. Hay que guardar en **Parquet** (carpeta `destino`) los tickets y el importe (redondeado a 2 decimales) de cada **hora** (ventana fija de 1 hora, columna `hora` = inicio de la ventana), escribiendo cada hora **una sola vez**, cuando esté completa. Se aceptan retrasos de hasta **20 minutos**.

Haz una función que lance la consulta (trigger `availableNow`, checkpoint en `f"{base}/checkpoint"`) y que, al terminar, imprima el watermark de la consulta y la lista de horas escritas en el destino como tuplas `(hora en formato HH:mm, tickets, importe)`, ordenada por hora. Ejecútala después de cada lote.

**Datos de la pregunta** (cópialos tal cual al principio de la celda):

```python
base = preparar_carpeta("q16_ventas_hora")
entrada, destino = f"{base}/entrada", f"{base}/ventas_por_hora"
LOTE_1 = {"lote_1.json": [
    {"ticket": "H-1", "momento": "2026-11-30 09:05:00", "importe": 12.0},
    {"ticket": "H-2", "momento": "2026-11-30 09:40:00", "importe": 30.5},
]}
LOTE_2 = {"lote_2.json": [
    {"ticket": "H-3", "momento": "2026-11-30 09:55:00", "importe": 8.25},
    {"ticket": "H-4", "momento": "2026-11-30 10:25:00", "importe": 41.0},
]}
LOTE_3 = {"lote_3.json": [
    {"ticket": "H-5", "momento": "2026-11-30 09:50:00", "importe": 5.0},
    {"ticket": "H-6", "momento": "2026-11-30 11:35:00", "importe": 17.75},
]}
```

#### Salida esperada

```
Lote 1: watermark = 2026-11-30T09:20:00.000Z
   horas escritas: []
Lote 2: watermark = 2026-11-30T10:05:00.000Z
   horas escritas: [('09:00', 3, 50.75)]
Lote 3: watermark = 2026-11-30T11:15:00.000Z
   horas escritas: [('09:00', 3, 50.75), ('10:00', 1, 41.0)]
```

---

### Pregunta 17 · Escáneres de autopago: duplicados y productos desconocidos

**Contenido:** Deduplicación con watermark y joins flujo-estático (Clase 28)

#### Enunciado

Los escáneres de autopago reenvían a veces el mismo escaneo (mismo `escaneo`, pocos segundos después). Lee la carpeta como flujo, **un fichero por micro-batch**, y:

1. Quita los escaneos repetidos con un watermark de **5 minutos** sobre `momento` (los reenvíos llegan con diferentes `momento`).
2. Une los escaneos únicos con `productos` (broadcast) y calcula `importe` = `unidades × precio`, redondeado a 2 decimales. Escríbelo en el sink `memory` `q17_autopago`.
3. Con otra consulta sobre los mismos escaneos únicos, detecta los que tienen un `sku` que no está en `productos` y escríbelos en el sink `memory` `q17_desconocidos`.

Cada consulta con su checkpoint (`f"{base}/checkpoint_ok"` y `f"{base}/checkpoint_ko"`) y trigger `availableNow`. Al final, imprime cuántos escaneos se recibieron (lectura batch de la carpeta) y muestra las dos tablas: `escaneo`, `producto`, `unidades` e `importe` (ordenada por escaneo, sin truncar) y `escaneo`, `sku` y `unidades`.

**Datos de la pregunta** (cópialos tal cual al principio de la celda):

```python
base = preparar_carpeta("q17_autopago")
entrada = f"{base}/entrada"
llega_lote(entrada, {
    "autopago_1.json": [
        {"escaneo": "AU-1", "sku": "P-05", "unidades": 2, "momento": "2026-11-30 18:00:10"},
        {"escaneo": "AU-2", "sku": "P-03", "unidades": 1, "momento": "2026-11-30 18:00:40"},
        {"escaneo": "AU-1", "sku": "P-05", "unidades": 2, "momento": "2026-11-30 18:00:12"},
        {"escaneo": "AU-3", "sku": "P-77", "unidades": 1, "momento": "2026-11-30 18:01:05"},
    ],
    "autopago_2.json": [
        {"escaneo": "AU-4", "sku": "P-01", "unidades": 3, "momento": "2026-11-30 18:02:30"},
        {"escaneo": "AU-2", "sku": "P-03", "unidades": 1, "momento": "2026-11-30 18:00:45"},
    ],
})
```

#### Salida esperada

```
Escaneos recibidos: 6
+-------+-------------------+--------+-------+
|escaneo|producto           |unidades|importe|
+-------+-------------------+--------+-------+
|AU-1   |Vino tinto crianza |2       |15.8   |
|AU-2   |Yogur natural x4   |1       |1.85   |
|AU-4   |Aceite de oliva 1 L|3       |26.85  |
+-------+-------------------+--------+-------+

+-------+----+--------+
|escaneo| sku|unidades|
+-------+----+--------+
|   AU-3|P-77|       1|
+-------+----+--------+
```

---

## Sección 3. Clase 29 · Structured Streaming con Apache Kafka

> Necesitan el broker de la Clase 29 y `USAR_KAFKA = True`. Las salidas no muestran offsets: dependen de cuántas veces se hayan usado los topics. Cada pregunta lee desde la posición del topic justo antes de publicar sus mensajes.
> 

### Pregunta 18 · Envíos a domicilio repartidos por tienda

**Contenido:** Kafka: claves, particiones y lectura batch (Clase 29)

#### Enunciado

Las tiendas publican en el topic **`envios`** un mensaje por cada envío a domicilio, con la **tienda** como clave. Publica los envíos de los datos (con `enviar_a_kafka()`, guardando antes la posición del topic con `posicion_final()`) y léelos en **batch** desde esa posición. Muestra:

1. Una tabla con `partition`, `posicion` (1, 2, 3… dentro de cada partición, en orden de offset), `clave` y `envio` (el campo `envio` del JSON, extraído con `F.get_json_object()`), ordenada por partición y posición.
2. El número de mensajes de cada partición, ordenado por partición.

No muestres los offsets: dependen de cuántas veces se haya usado el topic.

**Datos de la pregunta** (cópialos tal cual al principio de la celda):

```python
TOPIC = "envios"
ENVIOS = [
    {"envio": "EN-1", "tienda": "T-01", "cliente": "CL-101", "bultos": 2},
    {"envio": "EN-2", "tienda": "T-02", "cliente": "CL-102", "bultos": 1},
    {"envio": "EN-3", "tienda": "T-03", "cliente": "CL-103", "bultos": 4},
    {"envio": "EN-4", "tienda": "T-01", "cliente": "CL-104", "bultos": 1},
    {"envio": "EN-5", "tienda": "T-04", "cliente": "CL-105", "bultos": 3},
    {"envio": "EN-6", "tienda": "T-02", "cliente": "CL-101", "bultos": 2},
]
```

#### Salida esperada

```
+---------+--------+-----+-----+
|partition|posicion|clave|envio|
+---------+--------+-----+-----+
|        0|       1| T-02| EN-2|
|        0|       2| T-02| EN-6|
|        1|       1| T-01| EN-1|
|        1|       2| T-03| EN-3|
|        1|       3| T-01| EN-4|
|        2|       1| T-04| EN-5|
+---------+--------+-----+-----+

+---------+-----+
|partition|count|
+---------+-----+
|        0|    2|
|        1|    3|
|        2|    1|
+---------+-----+
```

---

### Pregunta 19 · Telemetría de los arcones desde Kafka

**Contenido:** Kafka como fuente de streaming y from_json (Clase 29)

#### Enunciado

Los arcones publican sus lecturas en el topic **`telemetria`** (clave: el arcón). Algunas lecturas llegan **sin temperatura**. Crea un flujo desde Kafka que empiece en la posición anterior a publicar y que:

1. Convierta `value` en columnas con el esquema `arcon STRING, tienda STRING, momento TIMESTAMP, temperatura DOUBLE`.
2. Descarte las lecturas sin temperatura.
3. Añada `estado`: `"alerta"` si la temperatura es mayor que −15 °C y `"ok"` en otro caso.

Escríbelo en el sink `memory` (`q19_telemetria`) con trigger `availableNow` y checkpoint en `f"{base}/checkpoint"`. Al terminar, imprime los mensajes leídos de Kafka y las lecturas válidas, y muestra la tabla ordenada por `momento`.

**Datos de la pregunta** (cópialos tal cual al principio de la celda):

```python
TOPIC = "telemetria"
base = preparar_carpeta("q19_telemetria")
LECTURAS = [
    {"arcon": "AR-1", "tienda": "T-01", "momento": "2026-11-30 08:00:00", "temperatura": -19.5},
    {"arcon": "AR-2", "tienda": "T-01", "momento": "2026-11-30 08:00:20", "temperatura": -14.2},
    {"arcon": "AR-3", "tienda": "T-03", "momento": "2026-11-30 08:00:40"},
    {"arcon": "AR-1", "tienda": "T-01", "momento": "2026-11-30 08:01:00", "temperatura": -18.7},
    {"arcon": "AR-4", "tienda": "T-04", "momento": "2026-11-30 08:01:30", "temperatura": -12.9},
]
```

#### Salida esperada

```
Mensajes leídos: 5 | lecturas válidas: 4
+-----+------+-------------------+-----------+------+
|arcon|tienda|            momento|temperatura|estado|
+-----+------+-------------------+-----------+------+
| AR-1|  T-01|2026-11-30 08:00:00|      -19.5|    ok|
| AR-2|  T-01|2026-11-30 08:00:20|      -14.2|alerta|
| AR-1|  T-01|2026-11-30 08:01:00|      -18.7|    ok|
| AR-4|  T-04|2026-11-30 08:01:30|      -12.9|alerta|
+-----+------+-------------------+-----------+------+
```

---

### Pregunta 20 · Job de pagos que retoma donde lo dejó

**Contenido:** Offsets, checkpoint y startingOffsets (Clase 29)

#### Enunciado

Un job programado guarda los pagos del topic **`pagos`** (clave: el cliente) en la tabla `f"{BD}.q20_pagos"`, con las columnas del JSON más `partition`. Escribe una función `ejecutar_job(desde)` que cree la consulta con `startingOffsets = desde`, la escriba con `toTable()` (trigger `availableNow`, checkpoint en `f"{base}/checkpoint"`) e imprima las filas procesadas en la ejecución y las filas de la tabla.

1. Ejecución 1: publica `LOTE_1` y ejecuta el job desde la posición anterior a publicar.
2. Ejecución 2: publica `LOTE_2` y ejecuta el job con `desde = "earliest"`.
3. Ejecución 3: sin mensajes nuevos, otra vez con `"earliest"`.

Al final, muestra de la tabla, por `metodo`, el número de `pagos` y el `importe` total (redondeado a 2 decimales), de mayor a menor importe, y después `id_pago`, `cliente` y `partition` ordenados por `id_pago`.

**Datos de la pregunta** (cópialos tal cual al principio de la celda):

```python
TOPIC = "pagos"
base = preparar_carpeta("q20_pagos")
tabla = f"{BD}.q20_pagos"
spark.sql(f"DROP TABLE IF EXISTS{tabla}")
LOTE_1 = [
    {"id_pago": "PG-1", "cliente": "CL-101", "metodo": "tarjeta", "importe": 54.20},
    {"id_pago": "PG-2", "cliente": "CL-102", "metodo": "bizum", "importe": 18.75},
    {"id_pago": "PG-3", "cliente": "CL-103", "metodo": "tarjeta", "importe": 102.40},
    {"id_pago": "PG-4", "cliente": "CL-104", "metodo": "efectivo", "importe": 9.90},
]
LOTE_2 = [
    {"id_pago": "PG-5", "cliente": "CL-101", "metodo": "bizum", "importe": 23.10},
    {"id_pago": "PG-6", "cliente": "CL-105", "metodo": "tarjeta", "importe": 67.35},
    {"id_pago": "PG-7", "cliente": "CL-102", "metodo": "tarjeta", "importe": 12.00},
]
```

#### Salida esperada

```
Ejecución 1: filas procesadas = 4 | filas en la tabla = 4
Ejecución 2: filas procesadas = 3 | filas en la tabla = 7
Ejecución 3: filas procesadas = 0 | filas en la tabla = 7
+--------+-----+-------+
|  metodo|pagos|importe|
+--------+-----+-------+
| tarjeta|    4| 235.95|
|   bizum|    2|  41.85|
|efectivo|    1|    9.9|
+--------+-----+-------+

+-------+-------+---------+
|id_pago|cliente|partition|
+-------+-------+---------+
|   PG-1| CL-101|        0|
|   PG-2| CL-102|        0|
|   PG-3| CL-103|        1|
|   PG-4| CL-104|        0|
|   PG-5| CL-101|        0|
|   PG-6| CL-105|        2|
|   PG-7| CL-102|        0|
+-------+-------+---------+
```

---

### Pregunta 21 · Alertas de los arcones publicadas en Kafka

**Contenido:** Kafka como destino: to_json y clave (Clase 29)

#### Enunciado

El equipo de mantenimiento lee el topic **`alertas`**. Lee como flujo las lecturas del topic **`maquinas`** (clave: el arcón), con el esquema `arcon STRING, tienda STRING, momento TIMESTAMP, temperatura DOUBLE, puerta_min INT`, y publica en `alertas` un mensaje por cada lectura con:

- `motivo = "temperatura"` si la temperatura es mayor que −15 °C;
- si no, `motivo = "puerta abierta"` si la puerta ha estado abierta más de 5 minutos (`puerta_min > 5`).

Cada mensaje lleva el **arcón como clave** y como valor un JSON con `arcon`, `tienda`, `momento` (texto `yyyy-MM-dd HH:mm:ss`), `motivo`, `temperatura` y `puerta_min`. Usa trigger `availableNow` y checkpoint en `f"{base}/checkpoint"`.

Al terminar, lee en batch el topic `alertas` desde la posición anterior a la consulta y muestra `clave`, `partition` y `valor` (texto), ordenado por clave y offset, sin truncar.

**Datos de la pregunta** (cópialos tal cual al principio de la celda):

```python
ENTRADA, SALIDA = "maquinas", "alertas"
base = preparar_carpeta("q21_alertas_arcones")
LECTURAS = [
    {"arcon": "AR-1", "tienda": "T-01", "momento": "2026-11-30 22:00:00", "temperatura": -18.9, "puerta_min": 1},
    {"arcon": "AR-2", "tienda": "T-01", "momento": "2026-11-30 22:00:30", "temperatura": -13.6, "puerta_min": 0},
    {"arcon": "AR-3", "tienda": "T-03", "momento": "2026-11-30 22:01:00", "temperatura": -19.4, "puerta_min": 7},
    {"arcon": "AR-4", "tienda": "T-04", "momento": "2026-11-30 22:01:30", "temperatura": -20.1, "puerta_min": 2},
    {"arcon": "AR-2", "tienda": "T-01", "momento": "2026-11-30 22:02:00", "temperatura": -12.8, "puerta_min": 0},
]
```

#### Salida esperada

```
+-----+---------+-----------------------------------------------------------------------------------------------------------------------------+
|clave|partition|valor                                                                                                                        |
+-----+---------+-----------------------------------------------------------------------------------------------------------------------------+
|AR-2 |1        |{"arcon":"AR-2","tienda":"T-01","momento":"2026-11-30 22:00:30","motivo":"temperatura","temperatura":-13.6,"puerta_min":0}   |
|AR-2 |1        |{"arcon":"AR-2","tienda":"T-01","momento":"2026-11-30 22:02:00","motivo":"temperatura","temperatura":-12.8,"puerta_min":0}   |
|AR-3 |2        |{"arcon":"AR-3","tienda":"T-03","momento":"2026-11-30 22:01:00","motivo":"puerta abierta","temperatura":-19.4,"puerta_min":7}|
+-----+---------+-----------------------------------------------------------------------------------------------------------------------------+
```

---

## Sección 4. Clase 30 · Optimización de jobs

### Pregunta 22 · ¿Qué operaciones provocan un shuffle?

**Contenido:** Transformaciones estrechas y anchas (Clase 30)

#### Enunciado

Con el DataFrame `tickets_grandes` de los datos, comprueba **sin ejecutar ninguna acción sobre los datos** (solo leyendo el plan con `hay_shuffle()`) qué operaciones provocan un shuffle. Imprime una tabla con dos columnas (`Operación` y `¿Shuffle?`, con `Sí` o `No`) para estas operaciones, en este orden:

1. `filter(importe > 20)`
2. `withColumn(con_iva)` (importe × 1,21)
3. `groupBy(id_tienda).count()`
4. `dropDuplicates([id_tienda])`
5. `coalesce(3)`
6. `repartition(12)`
7. `join broadcast(tiendas)` (por `id_tienda`)
8. `row_number por tienda` (ventana por `id_tienda` ordenada por `id`)

Después, imprime el número de particiones de `tickets_grandes` y el de un DataFrame que encadene `filter`, `withColumn` y `select`.

**Datos de la pregunta** (cópialos tal cual al principio de la celda):

```python
tickets_grandes = (
    spark.range(0, 1_200_000, numPartitions=6)
    .withColumn("id_tienda", F.concat(F.lit("T-0"), ((col("id") % 6) + 1).cast("string")))
    .withColumn("importe", F.round((col("id") % 211) * 0.35, 2))
)
```

#### Salida esperada

```
Operación                     ¿Shuffle?
filter(importe > 20)          No
withColumn(con_iva)           No
groupBy(id_tienda).count()    Sí
dropDuplicates([id_tienda])   Sí
coalesce(3)                   No
repartition(12)               Sí
join broadcast(tiendas)       No
row_number por tienda         Sí
Particiones antes: 6 | después de filter + withColumn + select: 6
```

En **Databricks** el resultado es el mismo: `hay_shuffle()` reconoce los nodos de Photon (`PhotonShuffleExchangeSink`…).

---

### Pregunta 23 · Cuántos ficheros escribe cada estrategia

**Contenido:** Particionado: repartition, coalesce y ficheros pequeños (Clase 30)

#### Enunciado

`lineas_semana` tiene 840 000 líneas de una semana en 12 particiones. Imprime:

1. Cuántas particiones tiene y cuántas filas tiene la mayor.
2. Las filas de cada partición después de `coalesce(4)` y de `repartition(4)` (con `filas_por_particion()`).
3. Cuántas particiones quedan con `coalesce(24)`.

Después escribe `lineas_semana` en Parquet **particionado por `dia`**, en tres carpetas dentro de `base`, preparándolo de tres formas: tal cual (`sin_preparar`), con `coalesce(4)` (`coalesce_4`) y con `repartition("dia")` (`repartition_dia`). Imprime cuántos ficheros de datos tiene cada carpeta y comprueba que `repartition_dia` conserva las 840 000 filas.

**Datos de la pregunta** (cópialos tal cual al principio de la celda):

```python
base = preparar_carpeta("q23_ficheros")
lineas_semana = (
    spark.range(0, 840_000, numPartitions=12)
    .withColumn("dia", F.date_add(F.lit("2026-11-23").cast("date"), (col("id") % 7).cast("int")))
    .withColumn("importe", F.round((col("id") % 97) * 0.45, 2))
)
```

#### Salida esperada

```
Original        -> 12 particiones de 70000 filas
coalesce(4)     -> [210000, 210000, 210000, 210000]
repartition(4)  -> [210000, 210000, 210000, 210000]
coalesce(24)    -> 12 particiones
sin_preparar     ->  84 ficheros
coalesce_4       ->  28 ficheros
repartition_dia  ->   7 ficheros
Filas en repartition_dia: 840000
```

---

### Pregunta 24 · Pedidos de la app: equilibrar una clave sesgada

**Contenido:** Sesgo de datos (skew) y salting (Clase 30)

#### Enunciado

El 85 % de los pedidos de `pedidos_canal` llegan por la `app`. Muestra primero los pedidos por canal (de más a menos, y por canal). Después:

1. Reparte en 8 particiones **por `canal`** e imprime las filas de la partición más grande y el número de particiones con datos.
2. Añade una sal `sal = id % 16`, reparte en 8 particiones por `canal` y `sal` e imprime lo mismo.
3. Calcula por canal los `pedidos` y la `facturacion` (suma de `importe`) con una **agregación en dos fases** (primero por `canal` y `sal`, después por `canal`), muéstrala ordenada por canal y comprueba que coincide con la agregación directa.

**Datos de la pregunta** (cópialos tal cual al principio de la celda):

```python
pedidos_canal = (
    spark.range(0, 800_000, numPartitions=4)
    .withColumn("canal", F.when(col("id") % 20 < 17, "app")
                          .otherwise(F.concat(F.lit("tienda-"), (col("id") % 3).cast("string"))))
    .withColumn("importe", ((col("id") % 50) + 5).cast("int"))
)
```

#### Salida esperada

```
Pedidos por canal:
+--------+------+
|   canal| count|
+--------+------+
|     app|680000|
|tienda-0| 40000|
|tienda-1| 40000|
|tienda-2| 40000|
+--------+------+

Sin sal -> partición más grande: 680000 | particiones con datos: 3
Con sal -> partición más grande: 193335 | particiones con datos: 8
+--------+-------+-----------+
|   canal|pedidos|facturacion|
+--------+-------+-----------+
|     app| 680000|   19640000|
|tienda-0|  40000|    1320000|
|tienda-1|  40000|    1320001|
|tienda-2|  40000|    1319999|
+--------+-------+-----------+

¿Mismo resultado que la agregación directa? True
```

---

### Pregunta 25 · El pipeline de líneas online, antes y después de optimizar

**Contenido:** Serialización (UDF), broadcast, caché y escritura (Clase 30)

#### Enunciado

El pipeline de líneas de venta online (datos en `f"{base}/origen"`) normaliza el canal (minúsculas y sin espacios), añade la categoría y el precio de `productos`, calcula `importe = unidades × precio` (redondeado a 2 decimales), obtiene tres resultados (número de líneas, líneas por canal y facturación por categoría) y escribe el detalle en Parquet particionado por `mes`.

Escribe una función `pipeline(optimizado)` que devuelva un diccionario con los tres resultados, si el plan pasa por Python (`"EvalPython"` en el plan), si hay shuffle, el nivel de caché y el número de ficheros escritos:

- **Original**: la UDF `normalizar_canal` de los datos, join con `productos.hint("merge")`, sin caché y `repartition(20)` antes de escribir.
- **Optimizado**: funciones de Spark, join con `F.broadcast(productos)`, `cachear()` el DataFrame enriquecido (y `unpersist()` al final) y `repartition("mes")` antes de escribir.

Imprime los resultados de la versión optimizada, si coinciden con los de la original y una tabla comparativa de las dos versiones.

**Datos de la pregunta** (cópialos tal cual al principio de la celda):

```python
from pyspark.sql.functions import udf

base = preparar_carpeta("q25_pipeline")
(spark.range(0, 1_500_000, numPartitions=6)
 .withColumn("sku", F.concat(F.lit("P-0"), ((col("id") % 8) + 1).cast("string")))
 .withColumn("mes", F.concat(F.lit("2026-"), F.lpad(((col("id") % 3) + 9).cast("string"), 2, "0")))
 .withColumn("canal", F.when(col("id") % 4 == 0, " WEB ").when(col("id") % 4 == 1, "Web")
                       .when(col("id") % 4 == 2, "tienda ").otherwise("TIENDA"))
 .withColumn("unidades", ((col("id") % 4) + 1).cast("int"))
 .drop("id")
 .write.mode("overwrite").parquet(f"{base}/origen"))

@udf("string")
def normalizar_canal(texto):
    return texto.strip().lower() if texto is not None else None
```

#### Salida esperada

```
Líneas: 1500000 | 1500000
Por canal: [('tienda', 750000), ('web', 750000)]
Por categoría: [('Bebidas', 2643750.0), ('Desayuno', 3225000.0), ('Despensa', 1678125.0), ('Limpieza', 11859375.0), ('Lácteos', 1040625.0)]
¿Mismos resultados? True
            UDF en el plan  shuffle   caché            ficheros
original    True            True      sin caché        60
optimizado  False           False     memoria + disco  3
```

En **Databricks Serverless sin la vista previa de caché de DataFrames**, la fila `optimizado` muestra `sin caché` en la columna `caché`; el resto es igual.

---

## Cerrar la sesión

Al terminar, en local y en Docker se paran las consultas que pudieran quedar en marcha y se cierra la sesión:

```python
for consulta in spark.streams.active:
    consulta.stop()

if ENTORNO != "databricks":
    spark.stop()
```

Si has creado de nuevo el namespace de **Event Hubs**, bórralo al terminar para que deje de cobrarse: `az group delete --name rg-clase29 --yes --no-wait` (Clase 29, «Cerrar la sesión»).