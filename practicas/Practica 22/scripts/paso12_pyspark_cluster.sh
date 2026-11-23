#!/bin/bash
# Paso 9 (Instalacion 2): notebook de PySpark contra el cluster, ejecutado dentro del contenedor jupyter
clear
echo "== Paso 9.1: creando 01_prueba_pyspark.ipynb =="
docker exec -i jupyter python3 - <<'PY'
import nbformat as nbf
nb = nbf.v4.new_notebook()
nb.metadata["kernelspec"] = {"name": "python3", "display_name": "Python 3 (ipykernel)", "language": "python"}
nb.cells = [
nbf.v4.new_code_cell('''from pyspark.sql import SparkSession

spark = SparkSession.builder.appName("prueba_cluster_pyspark").getOrCreate()

print("Version de Spark:", spark.version)
print("Master:", spark.sparkContext.master)'''),
nbf.v4.new_code_cell('''import socket

print("Filas:", spark.range(0, 1_000_000, numPartitions=6).count())

nodos = (spark.sparkContext
         .parallelize(range(6), 6)
         .map(lambda _: socket.gethostname())
         .distinct()
         .collect())
print("Nodos que han ejecutado tareas:", sorted(nodos))'''),
nbf.v4.new_code_cell('''from pyspark.sql import functions as F

ventas = spark.createDataFrame(
    [("Madrid", "2026-10", 1250.40), ("Madrid", "2026-11", 980.10),
     ("Valencia", "2026-10", 640.00), ("Valencia", "2026-11", 715.55),
     ("Sevilla", "2026-11", 1120.00)],
    "tienda STRING, mes STRING, importe DOUBLE",
)

resumen = (
    ventas
    .groupBy("tienda")
    .agg(F.count("*").alias("meses"), F.round(F.sum("importe"), 2).alias("total"))
    .orderBy("tienda")
)
resumen.show()

resumen.write.mode("overwrite").parquet("/opt/datos/resumen_ventas")
print("Guardado en /opt/datos/resumen_ventas")'''),
nbf.v4.new_code_cell('spark.stop()'),
]
nbf.write(nb, "/home/spark/notebooks/01_prueba_pyspark.ipynb")
print("Notebook creado")
PY
echo "== Ejecutando en el cluster (puede tardar 1 min) =="
docker exec jupyter jupyter nbconvert --to notebook --execute --inplace /home/spark/notebooks/01_prueba_pyspark.ipynb --ExecutePreprocessor.timeout=600 2>&1 | tail -2
docker exec -i jupyter python3 - <<'PY'
import nbformat
nb = nbformat.read("/home/spark/notebooks/01_prueba_pyspark.ipynb", 4)
for c in nb.cells:
    for o in c.get("outputs", []):
        if o.output_type == "stream" and o.name == "stdout":
            print(o.text)
        elif o.output_type == "error":
            print("ERROR:", o.ename, o.evalue)
PY
echo "== Ficheros escritos en datos/resumen_ventas (carpeta del Mac) =="
ls ~/cursos/spark-cluster/datos/resumen_ventas
