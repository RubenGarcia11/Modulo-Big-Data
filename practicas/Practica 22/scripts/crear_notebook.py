import sys, os
import nbformat as nbf

which = sys.argv[1]
d = os.path.expanduser("~/SparkLocal/workspace/notebooks")
os.makedirs(d, exist_ok=True)

if which == "pyspark":
    nb = nbf.v4.new_notebook()
    nb.metadata["kernelspec"] = {"name": "pyspark-414", "display_name": "PySpark 4.1.4 (Python 3.12)", "language": "python"}
    nb.cells = [nbf.v4.new_code_cell('''import sys, os
from pyspark.sql import SparkSession
from pyspark.sql.functions import udf, col
from pyspark.sql.types import StringType

root = os.path.expanduser("~/SparkLocal")
print("Version de Python:", sys.version.split()[0])

spark = (SparkSession.builder.appName("VerificacionPySpark").master("local[*]")
         .config("spark.jars.ivy", f"{root}/tools/cache/ivy2").getOrCreate())
print("Version de Spark:", spark.version)

rdd = spark.sparkContext.parallelize([1, 2, 3, 4, 5])
print("RDD map + lambda:", rdd.map(lambda x: x * 2).filter(lambda x: x > 4).collect())

df = spark.createDataFrame([("Ana", 9.5), ("Luis", 6.2), ("Sofia", 9.8)], ["estudiante", "nota"])

@udf(returnType=StringType())
def clasificar_nota(nota):
    return "Sobresaliente" if nota >= 9.0 else "Aprobado"

df_resultado = df.withColumn("estado", clasificar_nota(col("nota")))
df_resultado.show()

ruta = f"{root}/workspace/notebooks/tmp_test_pyspark.parquet"
df_resultado.write.mode("overwrite").parquet(ruta)
spark.read.parquet(ruta).show()
spark.stop()
''')]
    nbf.write(nb, f"{d}/prueba_pyspark.ipynb")
else:
    nb = nbf.v4.new_notebook()
    nb.metadata["kernelspec"] = {"name": "scala-213-spark", "display_name": "Scala 2.13.18 (Spark Aislado)", "language": "scala"}
    nb.cells = [
        nbf.v4.new_code_cell('import $ivy.`org.apache.spark::spark-sql:4.1.4`'),
        nbf.v4.new_code_cell('''org.apache.spark.sql.catalyst.encoders.OuterScopes.addOuterScope(this)
case class Estudiante(estudiante: String, nota: Double, estado: String)'''),
        nbf.v4.new_code_cell('''import org.apache.spark.sql.SparkSession
import org.apache.spark.sql.functions._

val root = System.getProperty("user.home") + "/SparkLocal"
val spark = SparkSession.builder()
  .appName("VerificacionScala")
  .master("local[*]")
  .config("spark.jars.ivy", root + "/tools/cache/ivy2")
  .getOrCreate()

import spark.implicits._
println(s"Version de Spark en Scala: ${spark.version}")

def sc = spark.sparkContext
val rddRes = sc.parallelize(Seq(1, 2, 3, 4, 5)).map(x => x * 2).filter(_ > 4).collect()
println("RDD map + lambda: " + rddRes.mkString(", "))

val df = Seq(("Ana", 9.5), ("Luis", 6.2), ("Sofia", 9.8)).toDF("estudiante", "nota")
val clasificarUdf = udf((nota: Double) => if (nota >= 9.0) "Sobresaliente" else "Aprobado")
val dfResultado = df.withColumn("estado", clasificarUdf($"nota"))
dfResultado.show()

val ds = dfResultado.as[Estudiante]
ds.filter(_.nota >= 9.0).show()

val rutaParquet = root + "/workspace/notebooks/tmp_test_scala.parquet"
ds.write.mode("overwrite").parquet(rutaParquet)
spark.read.parquet(rutaParquet).show()

spark.stop()''')]
    nbf.write(nb, f"{d}/prueba_scala.ipynb")
print("Notebook creado:", which)
