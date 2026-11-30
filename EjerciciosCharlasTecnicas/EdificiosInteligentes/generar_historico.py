"""
Genera un histórico simulado del edificio (CSV) con fallos inyectados.

Uso:
  python generar_historico.py                      # datos/historico.csv (demo)
  python generar_historico.py --ejercicio          # ejercicio/datos_ejercicio.csv
"""
import argparse
import csv
import random
from datetime import datetime, timedelta

from edificio.modelo import DT_MIN, controlar, crear_edificio, temp_exterior

CAMPOS = ["ts", "zona", "t_ext", "temp", "co2", "ocupacion", "hvac", "vent", "potencia_kw"]

FALLOS_DEMO = [
    {"tipo": "co2_atascado", "zona": "Aula", "dia": 9, "hora": 9, "horas": 10, "valor": 612.0},
    {"tipo": "hvac_atascado", "zona": "Oficinas", "dia": 12, "hora": 0, "horas": 48},
    {"tipo": "hvac_atascado", "zona": "Recepción", "dia": 20, "hora": 20, "horas": 9},
    {"tipo": "hueco", "zona": "Aula", "dia": 15, "hora": 10, "horas": 3},
    {"tipo": "picos_temp", "n": 8},
]

FALLOS_EJERCICIO = [
    {"tipo": "hvac_atascado", "zona": "Recepción", "dia": 5, "hora": 19, "horas": 12},
    {"tipo": "hvac_atascado", "zona": "Aula", "dia": 12, "hora": 0, "horas": 48},
    {"tipo": "co2_atascado", "zona": "Oficinas", "dia": 8, "hora": 8, "horas": 9, "valor": 455.0},
    {"tipo": "hueco", "zona": "Recepción", "dia": 10, "hora": 12, "horas": 4},
    {"tipo": "picos_temp", "n": 6},
]


def simular(dias=30, seed=7, inicio=datetime(2026, 3, 2), fallos=()):
    edificio = crear_edificio(seed)
    rng = random.Random(seed + 1)
    filas = []
    huecos = []
    pasos_dia = 24 * 60 // DT_MIN
    for paso in range(dias * pasos_dia):
        ts = inicio + timedelta(minutes=paso * DT_MIN)
        t_ext = temp_exterior(ts)
        dia, hora = divmod(paso, pasos_dia)[0], ts.hour + ts.minute / 60
        for f in fallos:
            if "zona" not in f:
                continue
            z = edificio[f["zona"]]
            ini = f["dia"] * 24 + f["hora"]
            fin = ini + f["horas"]
            ahora = dia * 24 + hora
            activo = ini <= ahora < fin
            if f["tipo"] == "co2_atascado":
                z.fallo_co2 = f["valor"] if activo else None
            elif f["tipo"] == "hvac_atascado":
                z.fallo_hvac_on = activo
            elif f["tipo"] == "hueco" and activo:
                huecos.append((ts.isoformat(timespec="minutes"), f["zona"]))
        for z in edificio.values():
            z.avanzar(ts, t_ext)
            controlar(z)
            lec = z.leer(ts, t_ext)
            z.hist["co2"].append(lec["co2"])
            filas.append(lec)

    # huecos de comunicación: se pierde la fila
    perdidas = set(huecos)
    filas = [r for r in filas if (r["ts"], r["zona"]) not in perdidas]
    # pérdidas aleatorias (~0,3 %)
    filas = [r for r in filas if rng.random() > 0.003]
    # picos de temperatura (sensor defectuoso)
    for f in fallos:
        if f["tipo"] == "picos_temp":
            for i in rng.sample(range(len(filas)), f["n"]):
                filas[i]["temp"] = round(filas[i]["temp"] + rng.choice([-1, 1]) * rng.uniform(12, 18), 2)
    return filas


def guardar(filas, ruta):
    with open(ruta, "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=CAMPOS)
        w.writeheader()
        w.writerows(filas)
    print(f"{len(filas):,} filas -> {ruta}")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--ejercicio", action="store_true")
    a = ap.parse_args()
    if a.ejercicio:
        guardar(simular(21, 99, datetime(2026, 4, 6), FALLOS_EJERCICIO), "ejercicio/datos_ejercicio.csv")
    else:
        guardar(simular(30, 7, datetime(2026, 3, 2), FALLOS_DEMO), "datos/historico.csv")
