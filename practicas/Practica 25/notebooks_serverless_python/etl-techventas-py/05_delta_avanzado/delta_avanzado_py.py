# Databricks notebook source
# MAGIC %md
# MAGIC # 05 · Funcionalidades avanzadas de Delta Lake (PySpark · Serverless)

# COMMAND ----------

# Celda 1 — Time Travel: historial
from pyspark.sql.functions import *
catalog = spark.sql("SELECT current_catalog()").first()[0]
spark.sql(f"DESCRIBE HISTORY {catalog}.silver.ventas").select("version","timestamp","operation").show(10, truncate=False)

# COMMAND ----------

# Celda 2 — Leer la versión 0 frente a la actual
dfV0     = spark.read.option("versionAsOf", 0).table(f"{catalog}.silver.ventas")
dfActual = spark.table(f"{catalog}.silver.ventas")
print(f"Versión 0:      {dfV0.count()} registros")
print(f"Versión actual: {dfActual.count()} registros")

# COMMAND ----------

# Celda 3 — MERGE (upsert de estados)
from delta.tables import DeltaTable
actualizaciones = spark.createDataFrame([("V5","Completado"), ("V12","Completado"), ("V23","Devuelto")],
                                        "venta_id STRING, nuevo_estado STRING")
deltaTabla = DeltaTable.forName(spark, f"{catalog}.silver.ventas")
(deltaTabla.alias("origen")
  .merge(actualizaciones.alias("upd"), "origen.venta_id = upd.venta_id")
  .whenMatchedUpdate(set={"estado": "upd.nuevo_estado"})
  .execute())
print("MERGE ejecutado")
spark.table(f"{catalog}.silver.ventas").filter(col("venta_id").isin("V5","V12","V23")).select("venta_id","estado").show()

# COMMAND ----------

# Celda 4 — OPTIMIZE
spark.sql(f"OPTIMIZE {catalog}.silver.ventas")
print("OPTIMIZE ejecutado")
spark.sql(f"DESCRIBE DETAIL {catalog}.silver.ventas").select("format","numFiles","sizeInBytes").show(truncate=False)

# COMMAND ----------

# Celda 5 — Inventario completo del Delta Lake
print("=" * 65); print("INVENTARIO COMPLETO DEL DELTA LAKE — TechVentas S.L."); print("=" * 65)
tablas = [("Bronze","ventas","bronze.ventas"), ("Bronze","clientes","bronze.clientes"), ("Bronze","productos","bronze.productos"),
          ("Silver","ventas","silver.ventas"), ("Silver","clientes","silver.clientes"), ("Silver","productos","silver.productos"),
          ("Gold","ventas_mensual_cat","gold.ventas_mensual_categoria"), ("Gold","kpi_segmento","gold.kpi_segmento"),
          ("Gold","ranking_productos","gold.ranking_productos"), ("Gold","ventas_canal","gold.ventas_canal")]
for capa, nombre, tabla in tablas:
    n = spark.table(f"{catalog}.{tabla}").count()
    print(f"  [{capa:<6}] {nombre:<24}  → {n:6d} registros")
print("=" * 65)
