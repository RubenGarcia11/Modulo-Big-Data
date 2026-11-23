#!/bin/bash
clear
echo "--- carpeta del kernel ---"
docker exec jupyter ls -la /usr/local/share/jupyter/kernels/scala
echo "--- contenido del launcher.jar ---"
docker exec -i jupyter python3 - <<'PY'
import zipfile
z = zipfile.ZipFile("/usr/local/share/jupyter/kernels/scala/launcher.jar")
names = z.namelist()
print("entradas:", len(names))
for n in names[:25]:
    print(" ", n)
print("Launcher:", [n for n in names if "Launcher" in n][:5])
PY
echo "--- java ---"
docker exec jupyter sh -c 'java -version 2>&1 | head -1; uname -m'
