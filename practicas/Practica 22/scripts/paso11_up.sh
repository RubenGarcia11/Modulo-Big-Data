#!/bin/bash
# Paso 8 (Instalacion 2): arrancar el cluster y comprobarlo
cd ~/cursos/spark-cluster || exit 1
clear
echo "== Paso 8.1: docker compose up -d =="
docker compose up -d
sleep 12
echo "== Paso 8.2: docker compose ps =="
docker compose ps
echo "== Paso 8.3: workers registrados en el master =="
docker compose logs spark-master 2>&1 | grep "Registering worker"
echo "== Paso 8.4: estado del master (http://localhost:8080) =="
curl -s http://localhost:8080/json/ | python3 -c "import sys,json; d=json.load(sys.stdin); print('Alive Workers:', len([w for w in d['workers'] if w['state']=='ALIVE']), '| Cores:', d['cores'], '| Memory MB:', d['memory'])"
