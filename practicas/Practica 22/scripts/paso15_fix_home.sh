#!/bin/bash
# Fija user.home=/home/spark (el usuario spark tiene HOME inexistente para Java), recrea jupyter y repite la prueba de Scala
DIR="$(cd "$(dirname "$0")" && pwd)"
bash "$DIR/paso9_proyecto.sh" >/dev/null
cd ~/cursos/spark-cluster || exit 1
docker compose up -d
sleep 15
bash "$DIR/paso13_scala_cluster.sh"
