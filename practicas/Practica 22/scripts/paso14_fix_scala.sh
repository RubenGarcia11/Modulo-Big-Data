#!/bin/bash
# Reconstruye la imagen con el fix de permisos del kernel de Scala, recrea el cluster y repite la prueba
DIR="$(cd "$(dirname "$0")" && pwd)"
bash "$DIR/paso9_proyecto.sh" >/dev/null
cd ~/cursos/spark-cluster || exit 1
clear
echo "== Reconstruyendo imagen (usa cache, rapido) =="
docker compose build 2>&1 | tail -8
echo "== Recreando contenedores =="
docker compose up -d
sleep 15
docker exec jupyter ls -la /usr/local/share/jupyter/kernels/scala
echo "== Prueba de Scala en el cluster =="
sleep 3
bash "$DIR/paso13_scala_cluster.sh"
