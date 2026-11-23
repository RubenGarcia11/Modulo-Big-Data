#!/bin/bash
# Paso 7 (Instalacion 2): copia el proyecto, construye la imagen y la comprueba
DIR="$(cd "$(dirname "$0")" && pwd)"
bash "$DIR/paso9_proyecto.sh" >/dev/null
cd ~/cursos/spark-cluster || exit 1
clear
echo "== Paso 7.1: docker compose build =="
docker compose build || { echo "BUILD FALLIDO"; exit 1; }
echo "== Paso 7.2: comprobar la imagen =="
docker images spark-curso
docker run --rm spark-curso:4.1.4 /opt/spark/bin/spark-submit --version 2>&1 | tail -6
docker run --rm spark-curso:4.1.4 python3 -c "import pyspark, sys; print('PySpark', pyspark.__version__, '| Python', sys.version.split()[0])"
docker run --rm spark-curso:4.1.4 jupyter kernelspec list
