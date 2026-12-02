# Databricks notebook source
# MAGIC %md
# MAGIC # 04 · Capa GOLD — KPIs de negocio (PySpark · Serverless)

# COMMAND ----------

from pyspark.sql.functions import *
from pyspark.sql.window import Window
catalog = spark.sql("SELECT current_catalog()").first()[0]
spark.sql(f"CREATE SCHEMA IF NOT EXISTS {catalog}.gold")
print("=== GOLD: KPIs de negocio ===")

# COMMAND ----------

# Celda 2 — JOIN enriquecido (sin .cache(): no está soportado en Serverless)
dfV = spark.table(f"{catalog}.silver.ventas").alias("v")
dfC = spark.table(f"{catalog}.silver.clientes").alias("c")
dfP = spark.table(f"{catalog}.silver.productos").alias("p")

dfCompleto = (dfV.join(dfC, "cliente_id").join(dfP, "producto_id")
  .select("v.venta_id", "v.fecha", "v.anyo", "v.mes", "v.trimestre",
          col("c.nombre").alias("cliente"), "c.ciudad", "c.segmento",
          col("p.nombre").alias("producto"), "p.categoria",
          "v.cantidad", "v.importe_bruto", "v.importe_neto", "v.canal", "v.estado"))
print(f"Dataset enriquecido: {dfCompleto.count()} registros")
display(dfCompleto.limit(5))

completadas = dfCompleto.filter(col("estado") == "Completado")

# COMMAND ----------

# Celda 3 — Gold 1: Ventas por mes y categoría
goldMensual = (completadas.groupBy("anyo","mes","trimestre","categoria")
  .agg(count("venta_id").alias("num_ventas"),
       sum("cantidad").alias("unidades"),
       round(sum("importe_neto"),2).alias("facturacion_neta"),
       round(avg("importe_neto"),2).alias("ticket_medio"),
       round(sum("importe_bruto") - sum("importe_neto"),2).alias("descuentos"))
  .orderBy("anyo","mes","categoria"))
goldMensual.write.format("delta").mode("overwrite").saveAsTable(f"{catalog}.gold.ventas_mensual_categoria")
print("Gold 1: Ventas mensual por categoría")
display(goldMensual)

# COMMAND ----------

# Celda 4 — Gold 2: KPIs por segmento y ciudad
goldSegmento = (completadas.groupBy("segmento","ciudad")
  .agg(countDistinct("venta_id").alias("transacciones"),
       countDistinct("cliente").alias("clientes_activos"),
       round(sum("importe_neto"),2).alias("revenue_total"),
       round(avg("importe_neto"),2).alias("pedido_medio"),
       round(sum("importe_neto") / countDistinct("cliente"),2).alias("clv_medio"))
  .orderBy(col("revenue_total").desc()))
goldSegmento.write.format("delta").mode("overwrite").saveAsTable(f"{catalog}.gold.kpi_segmento")
print("Gold 2: KPIs por segmento")
display(goldSegmento)

# COMMAND ----------

# Celda 5 — Gold 3: Ranking de productos por categoría
goldRanking = (completadas.groupBy("producto","categoria")
  .agg(sum("cantidad").alias("unidades_vendidas"),
       count("venta_id").alias("pedidos"),
       round(sum("importe_neto"),2).alias("revenue"),
       round(avg("importe_neto"),2).alias("precio_medio"))
  .withColumn("ranking", rank().over(Window.partitionBy("categoria").orderBy(col("revenue").desc())))
  .orderBy("categoria","ranking"))
goldRanking.write.format("delta").mode("overwrite").saveAsTable(f"{catalog}.gold.ranking_productos")
print("Gold 3: Ranking de productos")
display(goldRanking)

# COMMAND ----------

# Celda 6 — Gold 4: Ventas por canal y mes
goldCanal = (completadas.groupBy("canal","mes")
  .agg(count("venta_id").alias("ventas"),
       round(sum("importe_neto"),2).alias("facturacion"),
       round(avg("importe_neto"),2).alias("ticket_medio"))
  .orderBy("canal","mes"))
goldCanal.write.format("delta").mode("overwrite").saveAsTable(f"{catalog}.gold.ventas_canal")
print("Gold 4: Ventas por canal")
display(goldCanal)

# COMMAND ----------

# Celda 7 — Resumen ejecutivo
totalFact = spark.sql(f"SELECT ROUND(SUM(facturacion_neta),2) FROM {catalog}.gold.ventas_mensual_categoria").first()[0]
topCat = spark.sql(f"""SELECT categoria FROM (SELECT categoria, SUM(facturacion_neta) t
  FROM {catalog}.gold.ventas_mensual_categoria GROUP BY categoria ORDER BY t DESC LIMIT 1)""").first()[0]
topCanal = spark.sql(f"""SELECT canal FROM (SELECT canal, SUM(facturacion) t
  FROM {catalog}.gold.ventas_canal GROUP BY canal ORDER BY t DESC LIMIT 1)""").first()[0]

print("=" * 55); print("RESUMEN EJECUTIVO — TechVentas S.L. 2024"); print("=" * 55)
print(f"  Facturación total:    EUR {totalFact:,.2f}")
print(f"  Categoría top:        {topCat}")
print(f"  Canal principal:      {topCanal}")
print("=" * 55)
spark.sql(f"SHOW TABLES IN {catalog}.gold").show()
