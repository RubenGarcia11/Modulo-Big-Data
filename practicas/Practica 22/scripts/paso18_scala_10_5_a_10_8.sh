#!/bin/bash
# Secciones 10.5-10.8: DataFrames, lectura de Parquet de PySpark, lambdas/UDF/RDD con enCluster
clear
D="$(cd "$(dirname "$0")" && pwd)"
cd ~/cursos/spark-cluster || exit 1
docker exec -i jupyter sh -c 'cat > /tmp/run_nb.py' < "$D/run_nb.py"
echo "== Creando 02b_scala_dataframes_udf.ipynb =="
docker exec -i jupyter python3 - <<'PY'
import nbformat as nbf
nb = nbf.v4.new_notebook()
nb.metadata["kernelspec"] = {"name": "scala", "display_name": "Scala 2.13.17 (Spark 4.1.4)", "language": "scala"}
C = nbf.v4.new_code_cell
nb.cells = [
C('import $ivy.`org.apache.spark::spark-sql:4.1.4`'),
C('''import java.nio.file.{Files, Path, Paths}
import java.util.Comparator
val dirClases: Path = Paths.get("/tmp/clases_notebook")
if (Files.exists(dirClases))
  Files.walk(dirClases).sorted(Comparator.reverseOrder[Path]()).forEach(p => Files.delete(p))
Files.createDirectories(dirClases)
def exportarClases(): Unit =
  for {
    frame <- repl.sess.frames
    cl = frame.classloader
    (nombre, bytes) <- cl.getClass.getMethod("newFileDict").invoke(cl).asInstanceOf[scala.collection.Map[String, Array[Byte]]]
  } {
    val destino = dirClases.resolve(nombre.replace('.', '/') + ".class")
    Files.createDirectories(destino.getParent)
    Files.write(destino, bytes)
  }
def enCluster[T](accion: => T): T = { exportarClases(); accion }'''),
C('''import org.apache.spark.sql.SparkSession
val spark = SparkSession.builder()
  .appName("prueba_cluster_scala")
  .master("spark://spark-master:7077")
  .config("spark.driver.host", "jupyter")
  .config("spark.executor.cores", "1")
  .config("spark.executor.memory", "1g")
  .config("spark.cores.max", "3")
  .config("spark.repl.class.outputDir", dirClases.toString)
  .getOrCreate()
val sc = spark.sparkContext
println(s"Version de Spark: ${spark.version}")'''),
C('''import spark.implicits._
import org.apache.spark.sql.functions._
val pedidos = Seq(
  ("Madrid", "web", 120.5), ("Madrid", "tienda", 80.0),
  ("Bilbao", "web", 45.9), ("Bilbao", "web", 64.1),
  ("Sevilla", "tienda", 150.0)
).toDF("ciudad", "canal", "importe")
pedidos.groupBy("ciudad").agg(count("*").as("pedidos"), round(sum("importe"), 2).as("total")).orderBy("ciudad").show()'''),
C('spark.read.parquet("/opt/datos/resumen_ventas").orderBy("tienda").show()'),
C('''import org.apache.spark.sql.functions.{col, udf}
enCluster {
  val factor = 3
  println("RDD map: " + sc.parallelize(1 to 100, 6).map(_ * factor).sum())
  val conIva = udf((precio: Double) => math.round(precio * 1.21 * 100) / 100.0)
  Seq(10.0, 20.0).toDF("precio").withColumn("con_iva", conIva(col("precio"))).show()
  println("Dataset map: " + spark.range(5).map(_ * 2).collect().mkString(","))
}'''),
C('spark.stop()'),
]
nbf.write(nb, "/home/spark/notebooks/02b_scala_dataframes_udf.ipynb")
PY
echo "== Ejecutando (1-2 min) =="
docker exec jupyter python3 /tmp/run_nb.py /home/spark/notebooks/02b_scala_dataframes_udf.ipynb
