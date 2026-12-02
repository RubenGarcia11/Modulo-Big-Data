// Databricks notebook source
// MAGIC %md
// MAGIC # 03 · Capa SILVER — Limpieza y transformación
// MAGIC Tipado, eliminación de registros inválidos y duplicados, normalización de fechas y cálculo de importes.

// COMMAND ----------

// Celda 1 — Configuración
val catalog = spark.sql("SELECT current_catalog()").first.getString(0)
val rutaBase = s"/Volumes/$catalog/default/techventas"
import org.apache.spark.sql.functions._
import org.apache.spark.sql.types._
println("=== SILVER: Limpieza y estandarización ===")

// COMMAND ----------

// Celda 2 — Leer Bronze
val bronzeSchema = "bronze"
val dfVentasBronze    = spark.table(s"$catalog.$bronzeSchema.ventas")
val dfClientesBronze  = spark.table(s"$catalog.$bronzeSchema.clientes")
val dfProductosBronze = spark.table(s"$catalog.$bronzeSchema.productos")

println(s"Bronze Ventas:    ${dfVentasBronze.count()}")
println(s"Bronze Clientes:  ${dfClientesBronze.count()}")
println(s"Bronze Productos: ${dfProductosBronze.count()}")

// COMMAND ----------

// Celda 3 — Silver CLIENTES
val dfClientesSilver = dfClientesBronze
  .withColumn("cliente_id",     col("cliente_id").cast(IntegerType))
  .withColumn("edad",           col("edad").cast(IntegerType))
  .withColumn("activo",         col("activo").cast(BooleanType))
  .withColumn("fecha_registro", to_date(col("fecha_registro"), "yyyy-MM-dd"))
  .withColumn("ciudad",         trim(col("ciudad")))
  .withColumn("segmento",       trim(col("segmento")))
  .drop("_ingesta_ts","_fuente")
  .filter(col("cliente_id").isNotNull && col("edad").between(18,100))

println(s"Silver Clientes: ${dfClientesSilver.count()}")
display(dfClientesSilver.limit(5))

// COMMAND ----------

// Celda 4 — Silver PRODUCTOS
val dfProductosSilver = dfProductosBronze
  .withColumn("producto_id",  col("producto_id").cast(IntegerType))
  .withColumn("precio_base",  col("precio_base").cast(DoubleType))
  .withColumn("stock",        col("stock").cast(IntegerType))
  .withColumn("nombre",       trim(col("nombre")))
  .withColumn("categoria",    trim(col("categoria")))
  .drop("_ingesta_ts","_fuente")
  .filter(col("producto_id").isNotNull && col("precio_base") > 0)

println(s"Silver Productos: ${dfProductosSilver.count()}")
display(dfProductosSilver)

// COMMAND ----------

// Celda 5 — Silver VENTAS: filtrar inválidos
val dfFiltradas = dfVentasBronze
  .filter(col("cliente_id")                    =!= "NULL")
  .filter(col("cantidad").cast(IntegerType)      > 0)
  .filter(col("precio_unitario").cast(DoubleType) > 0)
  .dropDuplicates("venta_id")

println(s"Tras filtrar: ${dfFiltradas.count()} (de ${dfVentasBronze.count()})")

// COMMAND ----------

// Celda 6 — Silver VENTAS: normalizar fechas (dd/MM/yyyy → yyyy-MM-dd)
val dfFechas = dfFiltradas
  .withColumn("fecha_ok",
    when(col("fecha").contains("/"),
      to_date(col("fecha"), "dd/MM/yyyy")
    ).otherwise(
      to_date(col("fecha"), "yyyy-MM-dd")
    )
  )
  .filter(col("fecha_ok").isNotNull)

println(s"Con fecha válida: ${dfFechas.count()}")

// COMMAND ----------

// Celda 7 — Silver VENTAS: calcular importes y dimensiones de fecha
val dfVentasSilver = dfFechas
  .withColumn("cliente_id",      col("cliente_id").cast(IntegerType))
  .withColumn("producto_id",     col("producto_id").cast(IntegerType))
  .withColumn("cantidad",        col("cantidad").cast(IntegerType))
  .withColumn("precio_unitario", col("precio_unitario").cast(DoubleType))
  .withColumn("descuento_pct",   col("descuento").cast(DoubleType))
  .withColumn("importe_bruto",
    round(col("cantidad") * col("precio_unitario"), 2))
  .withColumn("importe_descuento",
    round(col("importe_bruto") * col("descuento_pct") / 100.0, 2))
  .withColumn("importe_neto",
    round(col("importe_bruto") - col("importe_descuento"), 2))
  .withColumn("anyo",       year(col("fecha_ok")))
  .withColumn("mes",        month(col("fecha_ok")))
  .withColumn("trimestre",  quarter(col("fecha_ok")))
  .withColumn("dia_semana", dayofweek(col("fecha_ok")))
  .select(
    col("venta_id"),
    col("fecha_ok").alias("fecha"),
    col("anyo"), col("mes"), col("trimestre"), col("dia_semana"),
    col("cliente_id"), col("producto_id"),
    col("cantidad"), col("precio_unitario"), col("descuento_pct"),
    col("importe_bruto"), col("importe_descuento"), col("importe_neto"),
    col("canal"), col("estado"),
    col("_ingesta_fecha")
  )

println(s"Silver Ventas: ${dfVentasSilver.count()} registros")
display(dfVentasSilver.limit(10))

// COMMAND ----------

// Celda 8 — Guardar Silver en Unity Catalog
val silverSchema = "silver"
spark.sql(s"CREATE SCHEMA IF NOT EXISTS $catalog.$silverSchema")

dfVentasSilver.write.format("delta").mode("overwrite")
  .saveAsTable(s"$catalog.$silverSchema.ventas")

dfClientesSilver.write.format("delta").mode("overwrite")
  .saveAsTable(s"$catalog.$silverSchema.clientes")

dfProductosSilver.write.format("delta").mode("overwrite")
  .saveAsTable(s"$catalog.$silverSchema.productos")

println("Tablas Silver en Unity Catalog:")
spark.sql(s"SHOW TABLES IN $catalog.$silverSchema").show()

// COMMAND ----------

// Celda 9 — Informe de calidad de datos
val bronzeTotal = dfVentasBronze.count()
val silverTotal = spark.table(s"$catalog.silver.ventas").count()
val eliminados  = bronzeTotal - silverTotal

println("=" * 55)
println("INFORME DE CALIDAD — VENTAS")
println("=" * 55)
println(f"  Bronze (entrada):  $bronzeTotal%6d  (100.0%%)")
println(f"  Silver (salida):   $silverTotal%6d  (${silverTotal*100.0/bronzeTotal}%.1f%%)")
println(f"  Eliminados:        $eliminados%6d  (${eliminados*100.0/bronzeTotal}%.1f%%)")
println("=" * 55)

spark.sql(s"""
  SELECT mes, COUNT(*) as ventas, ROUND(SUM(importe_neto),2) as facturacion
  FROM $catalog.silver.ventas
  GROUP BY mes ORDER BY mes
""").show()
