#!/bin/bash
# Seccion 11: borrar contenedores, recrearlos y comprobar que los datos siguen
clear
D="$(cd "$(dirname "$0")" && pwd)"
cd ~/cursos/spark-cluster || exit 1
echo "== docker compose down =="; docker compose down
echo; echo "== Carpeta datos/resumen_ventas en el Mac (sigue ahi) =="; ls datos/resumen_ventas
echo; echo "== docker compose up -d =="; docker compose up -d
echo "Esperando a los 3 workers..."
for i in $(seq 1 30); do
  n=$(curl -s http://localhost:8080/json/ 2>/dev/null | python3 -c "import sys,json; print(len([w for w in json.load(sys.stdin)['workers'] if w['state']=='ALIVE']))" 2>/dev/null)
  [ "$n" = "3" ] && break; sleep 3
done
echo "Workers vivos: $n"
docker exec -i jupyter sh -c 'cat > /tmp/run_nb.py' < "$D/run_nb.py"
docker exec -i jupyter python3 - <<'PY'
import nbformat as nbf
nb = nbf.v4.new_notebook()
nb.metadata["kernelspec"] = {"name": "python3", "display_name": "Python 3", "language": "python"}
nb.cells = [nbf.v4.new_code_cell('''from pyspark.sql import SparkSession
spark = SparkSession.builder.appName("comprobar_persistencia").getOrCreate()
spark.read.parquet("/opt/datos/resumen_ventas").orderBy("tienda").show()
spark.stop()''')]
nbf.write(nb, "/tmp/persistencia.ipynb")
PY
echo; echo "== Leyendo el Parquet con contenedores nuevos =="
docker exec jupyter python3 /tmp/run_nb.py /tmp/persistencia.ipynb
echo; docker compose ps
