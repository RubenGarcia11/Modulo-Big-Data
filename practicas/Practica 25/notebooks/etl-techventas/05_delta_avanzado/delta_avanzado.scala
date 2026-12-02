// Databricks notebook source
// MAGIC %md
// MAGIC # 05 · Funcionalidades avanzadas de Delta Lake
// MAGIC Time Travel, MERGE (upsert), OPTIMIZE e inventario de todas las tablas del Medallion.

// COMMAND ----------

// Celda 1 — Time Travel: historial de la tabla
val catalog = spark.sql("SELECT current_catalog()").first.getString(0)
import org.apache.spark.sql.functions._
import spark.implicits._

spark.sql(s"DESCRIBE HISTORY $catalog.silver.ventas")
  .select("version","timestamp","operation")
  .show(10, truncate = false)

// COMMAND ----------

// Celda 2 — Leer la versión 0 (inicial) frente a la actual
val dfV0     = spark.read.format("delta").option("versionAsOf",0)
                 .table(s"$catalog.silver.ventas")
val dfActual = spark.table(s"$catalog.silver.ventas")

println(s"Versión 0:      ${dfV0.count()} registros")
println(s"Versión actual: ${dfActual.count()} registros")

// COMMAND ----------

// Celda 3 — MERGE (upsert de estados)
import io.delta.tables._

val actualizaciones = Seq(
  ("V5",  "Completado"),
  ("V12", "Completado"),
  ("V23", "Devuelto")
).toDF("venta_id","nuevo_estado")

val deltaTabla = DeltaTable.forName(spark, s"$catalog.silver.ventas")

deltaTabla.alias("origen")
  .merge(actualizaciones.alias("upd"), "origen.venta_id = upd.venta_id")
  .whenMatched()
  .updateExpr(Map("estado" -> "upd.nuevo_estado"))
  .execute()

println("MERGE ejecutado")
spark.table(s"$catalog.silver.ventas")
  .filter(col("venta_id").isin("V5","V12","V23"))
  .select("venta_id","estado").show()

// COMMAND ----------

// Celda 4 — OPTIMIZE: compactar ficheros pequeños
spark.sql(s"OPTIMIZE $catalog.silver.ventas")
println("OPTIMIZE ejecutado")
spark.sql(s"DESCRIBE DETAIL $catalog.silver.ventas")
  .select("format","numFiles","sizeInBytes")
  .show(truncate = false)

// COMMAND ----------

// Celda 5 — Inventario completo del Delta Lake
println("=" * 65)
println("INVENTARIO COMPLETO DEL DELTA LAKE — TechVentas S.L.")
println("=" * 65)

val tablas = Seq(
  ("Bronze", "ventas",               s"$catalog.bronze.ventas"),
  ("Bronze", "clientes",             s"$catalog.bronze.clientes"),
  ("Bronze", "productos",            s"$catalog.bronze.productos"),
  ("Silver", "ventas",               s"$catalog.silver.ventas"),
  ("Silver", "clientes",             s"$catalog.silver.clientes"),
  ("Silver", "productos",            s"$catalog.silver.productos"),
  ("Gold",   "ventas_mensual_cat",   s"$catalog.gold.ventas_mensual_categoria"),
  ("Gold",   "kpi_segmento",         s"$catalog.gold.kpi_segmento"),
  ("Gold",   "ranking_productos",    s"$catalog.gold.ranking_productos"),
  ("Gold",   "ventas_canal",         s"$catalog.gold.ventas_canal")
)

tablas.foreach { case (capa, nombre, tabla) =>
  val n = spark.table(tabla).count()
  println(f"  [$capa%-6s] $nombre%-24s  → $n%6d registros")
}
println("=" * 65)
