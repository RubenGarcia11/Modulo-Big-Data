#!/bin/bash
# Paso 9 (Instalacion 2, Mac): crea el proyecto del cluster en ~/cursos/spark-cluster
DIR="$(cd "$(dirname "$0")" && pwd)"
SRC="$DIR/../spark-cluster-src"
DST="$HOME/cursos/spark-cluster"
mkdir -p "$DST/conf" "$DST/datos" "$DST/notebooks"
cp "$SRC/Dockerfile" "$SRC/docker-compose.yml" "$DST/"
cp "$SRC/conf/spark-defaults.conf" "$DST/conf/"
echo "== Proyecto creado en $DST =="
cd "$DST" && find . -type f -o -type d | sort
echo "== Docker =="
docker info --format 'Docker Desktop: {{.ServerVersion}} | CPUs: {{.NCPU}} | RAM: {{.MemTotal}} bytes' 2>&1 | head -2
docker compose config --quiet && echo "docker-compose.yml valido"
