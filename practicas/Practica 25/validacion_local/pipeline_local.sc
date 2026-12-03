//> using scala 2.13.14
//> using jvm 17
//> using dep org.apache.spark::spark-sql:3.5.2
//> using dep io.delta::delta-spark:3.2.0
//> using javaOpt --add-opens=java.base/sun.nio.ch=ALL-UNNAMED --add-opens=java.base/java.nio=ALL-UNNAMED --add-opens=java.base/sun.util.calendar=ALL-UNNAMED --add-opens=java.base/java.lang=ALL-UNNAMED --add-opens=java.base/java.util=ALL-UNNAMED
import org.apache.spark.sql.{SparkSession, DataFrame}
object Local { val base = new java.io.File("target/lake").getAbsolutePath }
val spark = SparkSession.builder.master("local[4]").appName("techventas-local")
  .config("spark.sql.extensions","io.delta.sql.DeltaSparkSessionExtension")
  .config("spark.sql.catalog.spark_catalog","org.apache.spark.sql.delta.catalog.DeltaCatalog")
  .config("spark.sql.warehouse.dir", new java.io.File("target/warehouse").getAbsolutePath)
  .config("spark.sql.shuffle.partitions","4").config("spark.ui.enabled","false")
  .getOrCreate()
spark.sparkContext.setLogLevel("ERROR")
def display(df: DataFrame): Unit = df.show(20, truncate = false)
def display(x: Any): Unit = println(x)
object dbutils { object fs {
  def mkdirs(p: String) = new java.io.File(p).mkdirs()
  def ls(p: String) = new java.io.File(p).listFiles.map(_.getName).sorted.mkString(", ")
}}
object nb_generar_datos {

// COMMAND ----------

// Celda 1 — Verificar entorno: Scala 2.13 y Spark 3.5.2
println(s"Spark version:  ${spark.version}")
println(s"Scala version:  ${scala.util.Properties.versionString}")
println(s"Delta Lake:     disponible de forma nativa en Runtime 16.4 LTS")

// COMMAND ----------

// Celda 2 — Definir rutas base (catálogo dinámico = catálogo del workspace)
val catalog = "spark_catalog"
println(s"Catálogo de trabajo: $catalog")   // debe parecerse a databricks_techventas_<tu-nombre>
if (false) require(
  true)
val schema  = "default"
val volumen = "techventas"

spark.sql(s"CREATE SCHEMA IF NOT EXISTS $catalog.$schema")
// (sin volumes en local)

val rutaBase = Local.base

dbutils.fs.mkdirs(s"$rutaBase/raw/ventas")
dbutils.fs.mkdirs(s"$rutaBase/raw/clientes")
dbutils.fs.mkdirs(s"$rutaBase/raw/productos")
dbutils.fs.mkdirs(s"$rutaBase/bronze")
dbutils.fs.mkdirs(s"$rutaBase/silver")
dbutils.fs.mkdirs(s"$rutaBase/gold")

println(s"rutaBase = $rutaBase")
display(dbutils.fs.ls(rutaBase))

// COMMAND ----------

// Celda 3 — Generar CLIENTES
import scala.util.Random
import spark.implicits._

val rnd = new Random(42) // semilla fija → resultados reproducibles

val nombresLista = List(
  "Ana García","Carlos López","María Martínez","José Rodríguez",
  "Laura Sánchez","Miguel González","Carmen Pérez","Antonio Fernández",
  "Isabel Jiménez","Francisco Álvarez","Elena Díaz","Manuel Moreno",
  "Pilar Ruiz","David Herrera","Rosa Romero","Javier Navarro",
  "Lucia Torres","Pablo Domínguez","Marta Vázquez","Sergio Ramos"
)
val ciudadesLista  = List("Madrid","Barcelona","Valencia","Sevilla","Bilbao",
                          "Zaragoza","Málaga","Murcia","Alicante","Valladolid")
val segmentosLista = List("Premium","Estándar","Básico")

val clientes = (1 to 100).map { id =>
  // Nota: el enunciado usa .padLeft(2,'0'), que no existe en String de Scala.
  // Se usa el interpolador f con %02d, que produce el mismo resultado ("03").
  val mes = f"${1 + rnd.nextInt(12)}%02d"
  val dia = f"${1 + rnd.nextInt(28)}%02d"
  (
    id,
    nombresLista(rnd.nextInt(nombresLista.length)),
    ciudadesLista(rnd.nextInt(ciudadesLista.length)),
    segmentosLista(rnd.nextInt(segmentosLista.length)),
    20 + rnd.nextInt(50),
    s"2023-$mes-$dia",
    rnd.nextDouble() > 0.1
  )
}

val dfClientes = clientes.toDF(
  "cliente_id","nombre","ciudad","segmento","edad","fecha_registro","activo"
)
dfClientes.coalesce(1).write.mode("overwrite")
  .option("header","true").csv(s"$rutaBase/raw/clientes")

println(s"✅ ${clientes.length} clientes generados")
display(dfClientes)

// COMMAND ----------

// Celda 4 — Definir case class Producto (en su propia celda, buena práctica)
case class Producto(
  producto_id: Int,
  nombre:      String,
  categoria:   String,
  precio_base: Double,
  stock:       Int,
  proveedor:   String
)

// COMMAND ----------

// Celda 5 — Generar PRODUCTOS
val catalogo = Map(
  "Electrónica" -> List(
    ("Smartphone Samsung Galaxy A54", 349.99),
    ("Auriculares Sony WH-1000XM5",  279.99),
    ("Tablet iPad Air",              699.99),
    ("Smartwatch Garmin Venu 2",     299.99),
    ("Portátil Lenovo IdeaPad",      549.99)
  ),
  "Hogar" -> List(
    ("Robot aspirador iRobot Roomba",  299.99),
    ("Cafetera DeLonghi Magnifica",    449.99),
    ("Freidora de Aire Philips",        89.99),
    ("Purificador de Aire Dyson",      499.99),
    ("Robot de Cocina Thermomix TM6", 1299.99)
  ),
  "Deportes" -> List(
    ("Bicicleta Estática Domyos",   299.99),
    ("Mancuernas Ajustables 20kg",   79.99),
    ("Esterilla de Yoga Premium",    39.99),
    ("Zapatillas Running Nike",     119.99),
    ("Casco Ciclismo Scott Supra",   89.99)
  ),
  "Moda" -> List(
    ("Chaqueta The North Face",     179.99),
    ("Mochila Samsonite Guardit",    89.99),
    ("Gafas Ray-Ban Aviator",       149.99),
    ("Reloj Casio G-Shock",         109.99),
    ("Bolso Loewe Puzzle Mini",    1450.00)
  )
)

var idProd = 1
val productos = for {
  (cat, items) <- catalogo.toSeq.sortBy(_._1)
  (nombre, precio) <- items
} yield {
  val p = Producto(idProd, nombre, cat, precio,
    10 + rnd.nextInt(490), s"Proveedor_${rnd.nextInt(10)+1}")
  idProd += 1
  p
}

val dfProductos = productos.toDF()
dfProductos.coalesce(1).write.mode("overwrite")
  .option("header","true").csv(s"$rutaBase/raw/productos")

println(s"✅ ${productos.length} productos generados")
display(dfProductos)

// COMMAND ----------

// Celda 6 — Definir case class VentaRaw (todo String para admitir datos sucios)
case class VentaRaw(
  venta_id:        String,
  fecha:           String,
  cliente_id:      String,
  producto_id:     String,
  cantidad:        String,
  precio_unitario: String,
  descuento:       String,
  canal:           String,
  estado:          String
)

// COMMAND ----------

// Celda 7 — Generar VENTAS con datos sucios
// ~5%  fechas en formato dd/MM/yyyy en lugar de yyyy-MM-dd
// ~3%  cliente_id "NULL"
// ~2%  cantidades negativas (-1)
// ~2%  precios negativos (-99.99)
// ~2%  IDs de venta duplicados
import java.util.Locale

val canales = List("Web","App Móvil","Tienda Física","Teléfono")
val estados = List("Completado","Completado","Completado","Devuelto","Pendiente")

val ventas = (1 to 2000).map { i =>
  val mes = 1 + rnd.nextInt(12)
  val dia = 1 + rnd.nextInt(28)
  val fecha =
    if (rnd.nextDouble() < 0.05) f"$dia%02d/$mes%02d/2024"  // ← error de formato
    else                          f"2024-$mes%02d-$dia%02d"

  val clienteId  = if (rnd.nextDouble() < 0.03) "NULL"    else s"${1 + rnd.nextInt(100)}"
  val cantidad   = if (rnd.nextDouble() < 0.02) "-1"      else s"${1 + rnd.nextInt(5)}"
  // Locale.ROOT garantiza el punto decimal (con locale es_ES saldría "123,45" y el cast a Double fallaría)
  val precio     = if (rnd.nextDouble() < 0.02) "-99.99"  else "%.2f".formatLocal(Locale.ROOT, 10.0 + rnd.nextDouble() * 1290.0)
  val ventaId    = if (rnd.nextDouble() < 0.02) s"V${i-1}" else s"V$i"  // ← duplicado

  VentaRaw(ventaId, fecha, clienteId, s"${1 + rnd.nextInt(20)}",
           cantidad, precio, "%.2f".formatLocal(Locale.ROOT, rnd.nextInt(31).toDouble),
           canales(rnd.nextInt(canales.length)),
           estados(rnd.nextInt(estados.length)))
}

val dfVentas = ventas.toDF()
dfVentas.coalesce(1).write.mode("overwrite")
  .option("header","true").csv(s"$rutaBase/raw/ventas")

println(s"✅ ${ventas.length} ventas generadas (con ~10% datos sucios)")
println(s"\n📊 Distribución de estados:")
dfVentas.groupBy("estado").count().orderBy("estado").show()
}
object nb_etl_bronze {

// COMMAND ----------

// Celda 1 — Configuración
val catalog = "spark_catalog"
val rutaBase = Local.base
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
}
object nb_etl_silver {

// COMMAND ----------

// Celda 1 — Configuración
val catalog = "spark_catalog"
val rutaBase = Local.base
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
}
object nb_etl_gold {

// COMMAND ----------

// Celda 1 — Configuración
val catalog = "spark_catalog"
val rutaBase = Local.base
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
}
object nb_delta_avanzado {

// COMMAND ----------

// Celda 1 — Time Travel: historial de la tabla
val catalog = "spark_catalog"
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

val deltaTabla = DeltaTable.forName(spark, "silver.ventas")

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
}
nb_generar_datos; nb_etl_bronze; nb_etl_silver; nb_etl_gold; nb_delta_avanzado
spark.stop()
