#!/bin/bash
# Diagnostico: por que muere el kernel de Scala dentro del contenedor jupyter
clear
docker exec -i jupyter python3 - <<'PY'
import json, os, subprocess
k = json.load(open("/usr/local/share/jupyter/kernels/scala/kernel.json"))
print("argv:", " ".join(k["argv"])[:600])
print("env:", k.get("env"))
cf = "/tmp/dummy_conn.json"
json.dump({"transport": "tcp", "ip": "127.0.0.1", "control_port": 50160, "shell_port": 57503,
           "stdin_port": 52597, "hb_port": 42540, "iopub_port": 40885,
           "signature_scheme": "hmac-sha256", "key": "a0436f6c-1916-498b-8eb9-e81ab9368e84"}, open(cf, "w"))
argv = [a.replace("{connection_file}", cf) for a in k["argv"]]
env = dict(os.environ, **k.get("env", {}))
try:
    r = subprocess.run(argv, capture_output=True, text=True, timeout=30, env=env)
    print("RC:", r.returncode)
    print("STDOUT:", r.stdout[-1200:])
    print("STDERR:", r.stderr[-2000:])
except subprocess.TimeoutExpired as e:
    print("El kernel ARRANCA (sigue vivo a los 30 s).")
    print("STDERR:", (e.stderr.decode() if e.stderr else "")[-1500:])
PY
echo "--- memoria del contenedor ---"
docker stats --no-stream --format "{{.Name}}: {{.MemUsage}}"
