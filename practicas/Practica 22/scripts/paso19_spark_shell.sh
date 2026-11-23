#!/bin/bash
# Alternativa de la clase: spark-shell dentro del contenedor jupyter
clear
cd ~/cursos/spark-cluster || exit 1
echo "== spark-shell: sc.parallelize(1 to 100, 6).map(_ * 2).sum() =="
printf 'sc.parallelize(1 to 100, 6).map(_ * 2).sum()\n:quit\n' | docker exec -i jupyter /opt/spark/bin/spark-shell 2>&1 | grep -E "Spark context|Spark session|master =|res0|version" 
