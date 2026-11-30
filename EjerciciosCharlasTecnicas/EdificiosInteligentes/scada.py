"""
Mini-SCADA local: simula el edificio en tiempo (acelerado), guarda en SQLite,
supervisa alarmas y sirve un panel web en http://localhost:8000

Solo biblioteca estándar. Sin internet. Uso:
  python scada.py              # velocidad 1 muestra/s (= 5 min simulados)
  python scada.py --velocidad 4
"""
import argparse
import json
import sqlite3
import threading
import time
from datetime import datetime, timedelta
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from edificio.modelo import DT_MIN, controlar, crear_edificio, evaluar_alarmas, temp_exterior

BASE = Path(__file__).parent
ESTADO = {"alarmas": [], "log": [], "energia_kwh": 0.0, "t_ext": 0.0, "ts": "", "potencia_total": 0.0}
LOCK = threading.Lock()
EDIFICIO = crear_edificio(seed=3)
CTRL = {"velocidad": 1.0}


def iniciar_db():
    (BASE / "datos").mkdir(exist_ok=True)
    ruta = BASE / "datos" / "scada.db"
    con = sqlite3.connect(ruta)
    con.execute("DROP TABLE IF EXISTS lecturas")
    con.execute("""CREATE TABLE lecturas(ts TEXT, zona TEXT, t_ext REAL, temp REAL, co2 REAL,
                   ocupacion INT, hvac INT, vent INT, potencia_kw REAL)""")
    con.execute("DROP TABLE IF EXISTS alarmas")
    con.execute("CREATE TABLE alarmas(ts TEXT, severidad TEXT, mensaje TEXT)")
    return con


def bucle_simulacion():
    con = iniciar_db()
    ts = datetime(2026, 3, 2, 7, 0)  # lunes por la mañana: se ve la rampa de ocupación
    activas, paso = {}, 0
    while True:
        t0 = time.time()
        t_ext = temp_exterior(ts)
        with LOCK:
            lecturas, alarmas_ahora = [], []
            for z in EDIFICIO.values():
                z.avanzar(ts, t_ext)
                controlar(z)
                lec = z.leer(ts, t_ext)
                for k, clave in (("temp", "temp"), ("co2", "co2"), ("potencia", "potencia_kw")):
                    z.hist[k].append(lec[clave])
                lecturas.append(lec)
                for sev, msg in evaluar_alarmas(z, lec):
                    alarmas_ahora.append((sev, msg))
            ESTADO.update(ts=ts.isoformat(timespec="minutes"), t_ext=round(t_ext, 1),
                          potencia_total=round(sum(l["potencia_kw"] for l in lecturas), 2))
            ESTADO["energia_kwh"] += ESTADO["potencia_total"] * DT_MIN / 60
            # alarmas con memoria: clave = mensaje sin cifras; se mantienen 6 muestras tras la última vez
            paso += 1
            for s_, m in alarmas_ahora:
                clave = m.split(" (")[0]
                if clave not in activas:
                    ESTADO["log"].insert(0, {"ts": ESTADO["ts"], "severidad": s_, "mensaje": m})
                    con.execute("INSERT INTO alarmas VALUES (?,?,?)", (ESTADO["ts"], s_, m))
                activas[clave] = (s_, m, paso)
            activas = {k: v for k, v in activas.items() if paso - v[2] <= 6}
            ESTADO["alarmas"] = [{"severidad": v[0], "mensaje": v[1]} for v in activas.values()]
            ESTADO["log"] = ESTADO["log"][:30]
        con.executemany("INSERT INTO lecturas VALUES (:ts,:zona,:t_ext,:temp,:co2,:ocupacion,:hvac,:vent,:potencia_kw)", lecturas)
        con.commit()
        ts += timedelta(minutes=DT_MIN)
        time.sleep(max(0.0, 1.0 / CTRL["velocidad"] - (time.time() - t0)))


def snapshot():
    with LOCK:
        zonas = {}
        for n, z in EDIFICIO.items():
            zonas[n] = {
                "temp": round(z.temp, 1), "co2": round(z.co2), "ocupacion": z.ocupacion,
                "hvac": bool(z.hvac or z.fallo_hvac_on), "vent": z.vent, "modo": z.modo,
                "potencia": round(z.potencia, 2),
                "fallo_co2": z.fallo_co2 is not None, "fallo_hvac": z.fallo_hvac_on,
                "hist": {k: list(v) for k, v in z.hist.items()},
            }
        return {**{k: ESTADO[k] for k in ("ts", "t_ext", "potencia_total", "alarmas", "log")},
                "energia_kwh": round(ESTADO["energia_kwh"], 1), "velocidad": CTRL["velocidad"], "zonas": zonas}


def comando(c):
    with LOCK:
        a = c.get("accion")
        z = EDIFICIO.get(c.get("zona"))
        if a == "modo" and z:
            z.modo = c["valor"]
            z.hvac_manual, z.vent_manual = z.hvac, z.vent
        elif a == "hvac" and z:
            z.modo, z.hvac_manual = "manual", bool(c["valor"])
        elif a == "vent" and z:
            z.modo, z.vent_manual = "manual", bool(c["valor"])
        elif a == "fallo" and z:
            if c["tipo"] == "co2_atascado":
                z.fallo_co2 = z.co2
            elif c["tipo"] == "hvac_atascado":
                z.fallo_hvac_on = True
        elif a == "reparar":
            for zz in EDIFICIO.values():
                zz.fallo_co2, zz.fallo_hvac_on = None, False
        elif a == "velocidad":
            CTRL["velocidad"] = max(0.25, min(20.0, float(c["valor"])))


class Handler(BaseHTTPRequestHandler):
    def _enviar(self, cuerpo, tipo="application/json"):
        data = cuerpo if isinstance(cuerpo, bytes) else cuerpo.encode()
        self.send_response(200)
        self.send_header("Content-Type", tipo + "; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        if self.path == "/api/estado":
            self._enviar(json.dumps(snapshot()))
        elif self.path in ("/", "/index.html"):
            self._enviar((BASE / "web" / "index.html").read_bytes(), "text/html")
        else:
            self.send_error(404)

    def do_POST(self):
        if self.path == "/api/cmd":
            n = int(self.headers.get("Content-Length", 0))
            comando(json.loads(self.rfile.read(n) or b"{}"))
            self._enviar('{"ok":true}')
        else:
            self.send_error(404)

    def log_message(self, *a):
        pass


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--velocidad", type=float, default=1.0)
    ap.add_argument("--puerto", type=int, default=8000)
    a = ap.parse_args()
    CTRL["velocidad"] = a.velocidad
    threading.Thread(target=bucle_simulacion, daemon=True).start()
    print(f"SCADA en marcha -> http://localhost:{a.puerto}   (Ctrl+C para salir)")
    try:
        ThreadingHTTPServer(("127.0.0.1", a.puerto), Handler).serve_forever()
    except KeyboardInterrupt:
        print("\nSCADA detenido. Datos guardados en datos/scada.db")
