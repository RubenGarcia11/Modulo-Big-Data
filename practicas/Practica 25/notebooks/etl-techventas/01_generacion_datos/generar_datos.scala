// Databricks notebook source
// MAGIC %md
// MAGIC # 01 · Generación de datos sintéticos — TechVentas S.L.
// MAGIC Genera los CSV de **clientes**, **productos** y **ventas** (con ~10 % de datos sucios intencionados) en el Volume de Unity Catalog.

// COMMAND ----------

// Celda 1 — Verificar entorno: Scala 2.13 y Spark 3.5.2
println(s"Spark version:  ${spark.version}")
println(s"Scala version:  ${scala.util.Properties.versionString}")
println(s"Delta Lake:     disponible de forma nativa en Runtime 16.4 LTS")

// COMMAND ----------

// Celda 2 — Definir rutas base (catálogo dinámico = catálogo del workspace)
val catalog = spark.sql("SELECT current_catalog()").first.getString(0)
println(s"Catálogo de trabajo: $catalog")   // debe parecerse a databricks_techventas_<tu-nombre>
require(catalog != "hive_metastore" && catalog != "spark_catalog",
  "Tu workspace no tiene Unity Catalog activado. Avisa al profesor antes de continuar.")
val schema  = "default"
val volumen = "techventas"

spark.sql(s"CREATE SCHEMA IF NOT EXISTS $catalog.$schema")
spark.sql(s"CREATE VOLUME IF NOT EXISTS $catalog.$schema.$volumen")

val rutaBase = s"/Volumes/$catalog/$schema/$volumen"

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
