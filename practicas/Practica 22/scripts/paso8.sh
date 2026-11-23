#!/bin/bash
# Paso 8: crea y ejecuta el notebook de prueba. Uso: bash paso8.sh pyspark | scala
DIR="$(cd "$(dirname "$0")" && pwd)"
case "$1" in
  pyspark) NB=prueba_pyspark.ipynb; T=600;;
  scala)   NB=prueba_scala.ipynb;   T=900;;
  *) echo "Uso: bash paso8.sh pyspark | scala"; exit 1;;
esac
cd ~/SparkLocal/workspace && source activar_entorno.sh >/dev/null 2>&1
python "$DIR/crear_notebook.py" "$1"
cd notebooks
echo "== Ejecutando $NB (puede tardar) =="
jupyter nbconvert --to notebook --execute --inplace "$NB" --ExecutePreprocessor.timeout=$T 2>&1 | tail -2
python - "$NB" <<'PY'
import sys, nbformat
nb = nbformat.read(sys.argv[1], 4)
for c in nb.cells:
    for o in c.get("outputs", []):
        if o.output_type == "stream" and o.name == "stdout":
            print(o.text)
        elif o.output_type == "error":
            print("ERROR:", o.ename, o.evalue)
PY
