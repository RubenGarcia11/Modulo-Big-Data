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
