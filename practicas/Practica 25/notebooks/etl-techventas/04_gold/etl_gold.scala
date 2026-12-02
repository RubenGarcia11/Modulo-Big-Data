// Databricks notebook source
// MAGIC %md
// MAGIC # 04 · Capa GOLD — KPIs de negocio
// MAGIC Cuatro tablas agregadas listas para Power BI: mensual por categoría, KPIs por segmento, ranking de productos y ventas por canal.

// COMMAND ----------

// Celda 1 — Configuración
val catalog = spark.sql("SELECT current_catalog()").first.getString(0)
val rutaBase = s"/Volumes/$catalog/default/techventas"
import org.apache.spark.sql.functions._
import org.apache.spark.sql.expressions.Window
spark.sql(s"CREATE SCHEMA IF NOT EXISTS $catalog.gold")
println("=== GOLD: KPIs de negocio ===")

// COMMAND ----------

// Celda 2 — JOIN enriquecido
val dfV = spark.table(s"$catalog.silver.ventas")
val dfC = spark.table(s"$catalog.silver.clientes")
val dfP = spark.table(s"$catalog.silver.productos")

val dfCompleto = dfV
  .join(dfC, "cliente_id")
  .join(dfP, "producto_id")
  .select(
    dfV("venta_id"), dfV("fecha"),
    dfV("anyo"), dfV("mes"), dfV("trimestre"),
    dfC("nombre").alias("cliente"),
    dfC("ciudad"), dfC("segmento"),
    dfP("nombre").alias("producto"),
    dfP("categoria"),
    dfV("cantidad"), dfV("importe_bruto"),
    dfV("importe_neto"), dfV("canal"), dfV("estado")
  )
  .cache()

println(s"Dataset enriquecido: ${dfCompleto.count()} registros")
display(dfCompleto.limit(5))

// COMMAND ----------

// Celda 3 — Gold 1: Ventas por mes y categoría
val goldMensual = dfCompleto
  .filter(col("estado") === "Completado")
  .groupBy("anyo","mes","trimestre","categoria")
  .agg(
    count("venta_id").alias("num_ventas"),
    sum("cantidad").alias("unidades"),
    round(sum("importe_neto"),2).alias("facturacion_neta"),
    round(avg("importe_neto"),2).alias("ticket_medio"),
    round(sum("importe_bruto") - sum("importe_neto"),2).alias("descuentos")
  )
  .orderBy("anyo","mes","categoria")

goldMensual.write.format("delta").mode("overwrite")
  .saveAsTable(s"$catalog.gold.ventas_mensual_categoria")

println("Gold 1: Ventas mensual por categoría")
display(goldMensual)

// COMMAND ----------

// Celda 4 — Gold 2: KPIs por segmento y ciudad
val goldSegmento = dfCompleto
  .filter(col("estado") === "Completado")
  .groupBy("segmento","ciudad")
  .agg(
    countDistinct("venta_id").alias("transacciones"),
    countDistinct("cliente").alias("clientes_activos"),
    round(sum("importe_neto"),2).alias("revenue_total"),
    round(avg("importe_neto"),2).alias("pedido_medio"),
    round(sum("importe_neto") / countDistinct("cliente"),2).alias("clv_medio")
  )
  .orderBy(col("revenue_total").desc)

goldSegmento.write.format("delta").mode("overwrite")
  .saveAsTable(s"$catalog.gold.kpi_segmento")

println("Gold 2: KPIs por segmento")
display(goldSegmento)

// COMMAND ----------

// Celda 5 — Gold 3: Ranking de productos por categoría
val goldRanking = dfCompleto
  .filter(col("estado") === "Completado")
  .groupBy("producto","categoria")
  .agg(
    sum("cantidad").alias("unidades_vendidas"),
    count("venta_id").alias("pedidos"),
    round(sum("importe_neto"),2).alias("revenue"),
    round(avg("importe_neto"),2).alias("precio_medio")
  )
  .withColumn("ranking",
    rank().over(Window.partitionBy("categoria").orderBy(col("revenue").desc)))
  .orderBy("categoria","ranking")

goldRanking.write.format("delta").mode("overwrite")
  .saveAsTable(s"$catalog.gold.ranking_productos")

println("Gold 3: Ranking de productos")
display(goldRanking)

// COMMAND ----------

// Celda 6 — Gold 4: Ventas por canal y mes
val goldCanal = dfCompleto
  .filter(col("estado") === "Completado")
  .groupBy("canal","mes")
  .agg(
    count("venta_id").alias("ventas"),
    round(sum("importe_neto"),2).alias("facturacion"),
    round(avg("importe_neto"),2).alias("ticket_medio")
  )
  .orderBy("canal","mes")

goldCanal.write.format("delta").mode("overwrite")
  .saveAsTable(s"$catalog.gold.ventas_canal")

println("Gold 4: Ventas por canal")
display(goldCanal)

// COMMAND ----------

// Celda 7 — Resumen ejecutivo
val totalFact = spark.sql(
  s"SELECT ROUND(SUM(facturacion_neta),2) FROM $catalog.gold.ventas_mensual_categoria"
).collect()(0).getDouble(0)

val topCat = spark.sql(s"""
  SELECT categoria FROM (
    SELECT categoria, SUM(facturacion_neta) t
    FROM $catalog.gold.ventas_mensual_categoria
    GROUP BY categoria ORDER BY t DESC LIMIT 1)
""").collect()(0).getString(0)

val topCanal = spark.sql(s"""
  SELECT canal FROM (
    SELECT canal, SUM(facturacion) t
    FROM $catalog.gold.ventas_canal
    GROUP BY canal ORDER BY t DESC LIMIT 1)
""").collect()(0).getString(0)

println("=" * 55)
println("RESUMEN EJECUTIVO — TechVentas S.L. 2024")
println("=" * 55)
println(f"  Facturación total:    EUR $totalFact%,.2f")
println(s"  Categoría top:        $topCat")
println(s"  Canal principal:      $topCanal")
println("=" * 55)

spark.sql(s"SHOW TABLES IN $catalog.gold").show()
