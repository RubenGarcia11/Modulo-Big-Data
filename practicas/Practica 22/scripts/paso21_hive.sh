#!/bin/bash
# Seccion 12: tabla persistente con Hive metastore (Derby) y comprobacion tras down/up
clear
D="$(cd "$(dirname "$0")" && pwd)"
cd ~/cursos/spark-cluster || exit 1
docker exec -i jupyter sh -c 'cat > /tmp/run_nb.py' < "$D/run_nb.py"
echo "== 12.1 Crear la tabla tienda.resumen_ventas =="
docker exec -i jupyter python3 - <<'PY'
import nbformat as nbf
nb = nbf.v4.new_notebook()
nb.metadata["kernelspec"] = {"name": "python3", "display_name": "Python 3", "language": "python"}
nb.cells = [
nbf.v4.new_code_cell('''from pyspark.sql import SparkSession
spark = (SparkSession.builder.appName("tablas_persistentes").enableHiveSupport().getOrCreate())
resumen = spark.read.parquet("/opt/datos/resumen_ventas")
spark.sql("CREATE DATABASE IF NOT EXISTS tienda")
resumen.write.mode("overwrite").saveAsTable("tienda.resumen_ventas")
spark.sql("SHOW TABLES IN tienda").show()'''),
nbf.v4.new_code_cell('spark.stop()'),
]
nbf.write(nb, "/home/spark/notebooks/03_tablas_persistentes.ipynb")
nb.cells = [nbf.v4.new_code_cell('''from pyspark.sql import SparkSession
spark = SparkSession.builder.appName("leer_tabla").enableHiveSupport().getOrCreate()
spark.table("tienda.resumen_ventas").orderBy("tienda").show()
spark.stop()''')]
nbf.write(nb, "/tmp/leer_tabla.ipynb")
PY
docker exec jupyter python3 /tmp/run_nb.py /home/spark/notebooks/03_tablas_persistentes.ipynb
echo; echo "== 12.2 down + up y leer la tabla por su nombre =="
docker compose down >/dev/null 2>&1; docker compose up -d >/dev/null 2>&1
for i in $(seq 1 30); do
  n=$(curl -s http://localhost:8080/json/ 2>/dev/null | python3 -c "import sys,json; print(len([w for w in json.load(sys.stdin)['workers'] if w['state']=='ALIVE']))" 2>/dev/null)
  [ "$n" = "3" ] && break; sleep 3
done
docker exec -i jupyter sh -c 'cat > /tmp/run_nb.py' < "$D/run_nb.py"
docker exec -i jupyter python3 - <<'PY'
import nbformat as nbf
nb = nbf.v4.new_notebook()
nb.metadata["kernelspec"] = {"name": "python3", "display_name": "Python 3", "language": "python"}
nb.cells = [nbf.v4.new_code_cell('''from pyspark.sql import SparkSession
spark = SparkSession.builder.appName("leer_tabla").enableHiveSupport().getOrCreate()
spark.table("tienda.resumen_ventas").orderBy("tienda").show()
spark.stop()''')]
nbf.write(nb, "/tmp/leer_tabla.ipynb")
PY
docker exec jupyter python3 /tmp/run_nb.py /tmp/leer_tabla.ipynb
echo; echo "Tabla en el Mac:"; ls datos/warehouse/tienda.db/resumen_ventas
