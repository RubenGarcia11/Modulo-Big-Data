# Databricks notebook source
# MAGIC %md
# MAGIC # 01 · Generación de datos sintéticos — TechVentas S.L. (versión PySpark · Serverless)
# MAGIC Traducción 1:1 del notebook Scala `generar_datos`. Se usa porque la suscripción Azure for Students
# MAGIC no tiene cuota para clusters clásicos y **Serverless no admite Scala**.

# COMMAND ----------

# Celda 1 — Verificar entorno
import sys
print(f"Spark version:  {spark.version}")
print(f"Python version: {sys.version.split()[0]}")
print("Delta Lake:     disponible de forma nativa")

# COMMAND ----------

# Celda 2 — Rutas base (catálogo dinámico = catálogo del workspace)
catalog = spark.sql("SELECT current_catalog()").first()[0]
print(f"Catálogo de trabajo: {catalog}")
assert catalog not in ("hive_metastore", "spark_catalog"), "Tu workspace no tiene Unity Catalog activado."
schema, volumen = "default", "techventas"

spark.sql(f"CREATE SCHEMA IF NOT EXISTS {catalog}.{schema}")
spark.sql(f"CREATE VOLUME IF NOT EXISTS {catalog}.{schema}.{volumen}")

rutaBase = f"/Volumes/{catalog}/{schema}/{volumen}"
for d in ["raw/ventas", "raw/clientes", "raw/productos", "bronze", "silver", "gold"]:
    dbutils.fs.mkdirs(f"{rutaBase}/{d}")

print(f"rutaBase = {rutaBase}")
display(dbutils.fs.ls(rutaBase))

# COMMAND ----------

# Celda 3 — Generar CLIENTES
import random
rnd = random.Random(42)  # semilla fija → resultados reproducibles

nombresLista = ["Ana García","Carlos López","María Martínez","José Rodríguez",
  "Laura Sánchez","Miguel González","Carmen Pérez","Antonio Fernández",
  "Isabel Jiménez","Francisco Álvarez","Elena Díaz","Manuel Moreno",
  "Pilar Ruiz","David Herrera","Rosa Romero","Javier Navarro",
  "Lucia Torres","Pablo Domínguez","Marta Vázquez","Sergio Ramos"]
ciudadesLista  = ["Madrid","Barcelona","Valencia","Sevilla","Bilbao",
                  "Zaragoza","Málaga","Murcia","Alicante","Valladolid"]
segmentosLista = ["Premium","Estándar","Básico"]

clientes = []
for i in range(1, 101):
    mes = f"{1 + rnd.randrange(12):02d}"
    dia = f"{1 + rnd.randrange(28):02d}"
    clientes.append((i, rnd.choice(nombresLista), rnd.choice(ciudadesLista),
                     rnd.choice(segmentosLista), 20 + rnd.randrange(50),
                     f"2023-{mes}-{dia}", rnd.random() > 0.1))

dfClientes = spark.createDataFrame(clientes,
    "cliente_id INT, nombre STRING, ciudad STRING, segmento STRING, edad INT, fecha_registro STRING, activo BOOLEAN")
dfClientes.coalesce(1).write.mode("overwrite").option("header","true").csv(f"{rutaBase}/raw/clientes")
print(f"✅ {len(clientes)} clientes generados")
display(dfClientes)

# COMMAND ----------

# Celda 4/5 — Generar PRODUCTOS
catalogo = {
  "Electrónica": [("Smartphone Samsung Galaxy A54", 349.99), ("Auriculares Sony WH-1000XM5", 279.99),
                  ("Tablet iPad Air", 699.99), ("Smartwatch Garmin Venu 2", 299.99), ("Portátil Lenovo IdeaPad", 549.99)],
  "Hogar":       [("Robot aspirador iRobot Roomba", 299.99), ("Cafetera DeLonghi Magnifica", 449.99),
                  ("Freidora de Aire Philips", 89.99), ("Purificador de Aire Dyson", 499.99), ("Robot de Cocina Thermomix TM6", 1299.99)],
  "Deportes":    [("Bicicleta Estática Domyos", 299.99), ("Mancuernas Ajustables 20kg", 79.99),
                  ("Esterilla de Yoga Premium", 39.99), ("Zapatillas Running Nike", 119.99), ("Casco Ciclismo Scott Supra", 89.99)],
  "Moda":        [("Chaqueta The North Face", 179.99), ("Mochila Samsonite Guardit", 89.99),
                  ("Gafas Ray-Ban Aviator", 149.99), ("Reloj Casio G-Shock", 109.99), ("Bolso Loewe Puzzle Mini", 1450.00)],
}
productos, idProd = [], 1
for cat in sorted(catalogo):
    for nombre, precio in catalogo[cat]:
        productos.append((idProd, nombre, cat, precio, 10 + rnd.randrange(490), f"Proveedor_{rnd.randrange(10)+1}"))
        idProd += 1

dfProductos = spark.createDataFrame(productos,
    "producto_id INT, nombre STRING, categoria STRING, precio_base DOUBLE, stock INT, proveedor STRING")
dfProductos.coalesce(1).write.mode("overwrite").option("header","true").csv(f"{rutaBase}/raw/productos")
print(f"✅ {len(productos)} productos generados")
display(dfProductos)

# COMMAND ----------

# Celda 6/7 — Generar VENTAS con datos sucios (todo String)
# ~5% fechas dd/MM/yyyy · ~3% cliente_id "NULL" · ~2% cantidad -1 · ~2% precio -99.99 · ~2% IDs duplicados
canales = ["Web","App Móvil","Tienda Física","Teléfono"]
estados = ["Completado","Completado","Completado","Devuelto","Pendiente"]

ventas = []
for i in range(1, 2001):
    mes, dia = 1 + rnd.randrange(12), 1 + rnd.randrange(28)
    fecha = f"{dia:02d}/{mes:02d}/2024" if rnd.random() < 0.05 else f"2024-{mes:02d}-{dia:02d}"
    clienteId = "NULL"   if rnd.random() < 0.03 else str(1 + rnd.randrange(100))
    cantidad  = "-1"     if rnd.random() < 0.02 else str(1 + rnd.randrange(5))
    precio    = "-99.99" if rnd.random() < 0.02 else f"{10.0 + rnd.random() * 1290.0:.2f}"
    ventaId   = f"V{i-1}" if rnd.random() < 0.02 else f"V{i}"
    ventas.append((ventaId, fecha, clienteId, str(1 + rnd.randrange(20)), cantidad, precio,
                   f"{float(rnd.randrange(31)):.2f}", rnd.choice(canales), rnd.choice(estados)))

cols = "venta_id STRING, fecha STRING, cliente_id STRING, producto_id STRING, cantidad STRING, precio_unitario STRING, descuento STRING, canal STRING, estado STRING"
dfVentas = spark.createDataFrame(ventas, cols)
dfVentas.coalesce(1).write.mode("overwrite").option("header","true").csv(f"{rutaBase}/raw/ventas")
print(f"✅ {len(ventas)} ventas generadas (con ~10% datos sucios)")
print("\n📊 Distribución de estados:")
dfVentas.groupBy("estado").count().orderBy("estado").show()
