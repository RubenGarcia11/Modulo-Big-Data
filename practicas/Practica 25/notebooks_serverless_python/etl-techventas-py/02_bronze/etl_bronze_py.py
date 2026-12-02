# Databricks notebook source
# MAGIC %md
# MAGIC # 02 · Capa BRONZE — Ingesta raw (PySpark · Serverless)

# COMMAND ----------

from pyspark.sql.functions import *
import datetime
catalog = spark.sql("SELECT current_catalog()").first()[0]
rutaBase = f"/Volumes/{catalog}/default/techventas"
print(f"=== BRONZE: {datetime.datetime.now()} ===")
print(f"rutaBase = {rutaBase}")

# COMMAND ----------

# Celda 2 — Ingestar VENTAS (todo String + metadatos de auditoría)
dfVentasBronze = (spark.read.option("header","true").option("inferSchema","false")
  .csv(f"{rutaBase}/raw/ventas")
  .withColumn("_ingesta_ts",    current_timestamp())
  .withColumn("_ingesta_fecha", current_date())
  .withColumn("_fuente",        lit("erp_ventas_v2"))
  .withColumn("_pipeline",      lit("batch_diario")))

dfVentasBronze.write.format("delta").mode("overwrite").save(f"{rutaBase}/bronze/ventas")
print(f"✅ Bronze/ventas: {dfVentasBronze.count()} registros")
dfVentasBronze.printSchema()

# COMMAND ----------

# Celda 3 — Ingestar CLIENTES y PRODUCTOS
(spark.read.option("header","true").option("inferSchema","false").csv(f"{rutaBase}/raw/clientes")
  .withColumn("_ingesta_ts", current_timestamp()).withColumn("_fuente", lit("crm_sistema"))
  .write.format("delta").mode("overwrite").save(f"{rutaBase}/bronze/clientes"))
print("✅ Bronze/clientes guardado")

(spark.read.option("header","true").option("inferSchema","false").csv(f"{rutaBase}/raw/productos")
  .withColumn("_ingesta_ts", current_timestamp()).withColumn("_fuente", lit("erp_sistema"))
  .write.format("delta").mode("overwrite").save(f"{rutaBase}/bronze/productos"))
print("✅ Bronze/productos guardado")

# COMMAND ----------

# Celda 4 — Registrar en Unity Catalog como tablas managed
bronzeSchema = "bronze"
spark.sql(f"CREATE SCHEMA IF NOT EXISTS {catalog}.{bronzeSchema}")
for t in ["ventas", "clientes", "productos"]:
    (spark.read.format("delta").load(f"{rutaBase}/bronze/{t}")
       .write.format("delta").mode("overwrite").saveAsTable(f"{catalog}.{bronzeSchema}.{t}"))

print("Tablas Bronze registradas en Unity Catalog:")
spark.sql(f"SHOW TABLES IN {catalog}.{bronzeSchema}").show()
spark.sql(f"""
  SELECT estado, COUNT(*) as total FROM {catalog}.{bronzeSchema}.ventas
  GROUP BY estado ORDER BY total DESC
""").show()
