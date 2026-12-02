// Databricks notebook source
// MAGIC %md
// MAGIC # 02 · Capa BRONZE — Ingesta raw
// MAGIC Se conserva **todo** tal cual llega de la fuente (todo `String`) y solo se añaden metadatos de auditoría.

// COMMAND ----------

// Celda 1 — Configuración
val catalog = spark.sql("SELECT current_catalog()").first.getString(0)
val rutaBase = s"/Volumes/$catalog/default/techventas"
import org.apache.spark.sql.functions._
println(s"=== BRONZE: ${java.time.LocalDateTime.now()} ===")
println(s"rutaBase = $rutaBase")

// COMMAND ----------

// Celda 2 — Ingestar VENTAS
val dfVentasBronze = spark.read
  .option("header","true")
  .option("inferSchema","false")   // Todo String — no inferimos tipos en Bronze
  .csv(s"$rutaBase/raw/ventas")
  .withColumn("_ingesta_ts",     current_timestamp())
  .withColumn("_ingesta_fecha",  current_date())
  .withColumn("_fuente",         lit("erp_ventas_v2"))
  .withColumn("_pipeline",       lit("batch_diario"))

dfVentasBronze.write
  .format("delta")
  .mode("overwrite")
  .save(s"$rutaBase/bronze/ventas")

println(s"✅ Bronze/ventas: ${dfVentasBronze.count()} registros")
dfVentasBronze.printSchema()

// COMMAND ----------

// Celda 3 — Ingestar CLIENTES y PRODUCTOS
spark.read.option("header","true").option("inferSchema","false")
  .csv(s"$rutaBase/raw/clientes")
  .withColumn("_ingesta_ts", current_timestamp())
  .withColumn("_fuente", lit("crm_sistema"))
  .write.format("delta").mode("overwrite").save(s"$rutaBase/bronze/clientes")
println(s"✅ Bronze/clientes guardado")

spark.read.option("header","true").option("inferSchema","false")
  .csv(s"$rutaBase/raw/productos")
  .withColumn("_ingesta_ts", current_timestamp())
  .withColumn("_fuente", lit("erp_sistema"))
  .write.format("delta").mode("overwrite").save(s"$rutaBase/bronze/productos")
println(s"✅ Bronze/productos guardado")

// COMMAND ----------

// Celda 4 — Registrar en Unity Catalog como tablas managed
val bronzeSchema = "bronze"

spark.sql(s"CREATE SCHEMA IF NOT EXISTS $catalog.$bronzeSchema")

spark.read.format("delta").load(s"$rutaBase/bronze/ventas")
  .write.format("delta").mode("overwrite")
  .saveAsTable(s"$catalog.$bronzeSchema.ventas")

spark.read.format("delta").load(s"$rutaBase/bronze/clientes")
  .write.format("delta").mode("overwrite")
  .saveAsTable(s"$catalog.$bronzeSchema.clientes")

spark.read.format("delta").load(s"$rutaBase/bronze/productos")
  .write.format("delta").mode("overwrite")
  .saveAsTable(s"$catalog.$bronzeSchema.productos")

println("Tablas Bronze registradas en Unity Catalog:")
spark.sql(s"SHOW TABLES IN $catalog.$bronzeSchema").show()

spark.sql(s"""
  SELECT estado, COUNT(*) as total
  FROM $catalog.$bronzeSchema.ventas
  GROUP BY estado ORDER BY total DESC
""").show()
