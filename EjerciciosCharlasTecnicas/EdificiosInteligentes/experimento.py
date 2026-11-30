"""
Experimento sin interfaz: simula N días laborables y calcula energía y confort
con distintos parámetros de control.

  python experimento.py                         # reglas por defecto
  python experimento.py --consigna 21
  python experimento.py --consigna 21 --co2-on 1000 --dias 10
"""
import argparse
from datetime import datetime, timedelta

from edificio import modelo
from edificio.modelo import DT_MIN, REGLAS, controlar, crear_edificio, evaluar_alarmas, temp_exterior


def ejecutar(dias=5, seed=11, **reglas):
    REGLAS.update(reglas)
    ed = crear_edificio(seed)
    ts = datetime(2026, 3, 2)  # lunes
    kwh, aviso_co2, incomodo = 0.0, 0, 0
    for _ in range(dias * 24 * 60 // DT_MIN):
        t_ext = temp_exterior(ts)
        for z in ed.values():
            z.avanzar(ts, t_ext)
            controlar(z)
            lec = z.leer(ts, t_ext)
            for k, c in (("co2", "co2"), ("potencia", "potencia_kw"), ("temp", "temp")):
                z.hist[k].append(lec[c])
            kwh += lec["potencia_kw"] * DT_MIN / 60
            if lec["co2"] > REGLAS["co2_aviso"]:
                aviso_co2 += 1
            if lec["ocupacion"] > 0 and not (REGLAS["temp_conf_min"] <= lec["temp"] <= REGLAS["temp_conf_max"]):
                incomodo += 1
        ts += timedelta(minutes=DT_MIN)
    return kwh, aviso_co2 * DT_MIN / 60, incomodo * DT_MIN / 60


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--dias", type=int, default=5)
    ap.add_argument("--consigna", type=float)
    ap.add_argument("--co2-on", type=int)
    ap.add_argument("--co2-off", type=int)
    a = ap.parse_args()
    cambios = {}
    if a.consigna is not None:
        cambios["consigna_c"] = a.consigna
    if a.co2_on is not None:
        cambios["co2_vent_on"] = a.co2_on
    if a.co2_off is not None:
        cambios["co2_vent_off"] = a.co2_off
    kwh, h_co2, h_inc = ejecutar(a.dias, **cambios)
    print(f"Reglas: {cambios or 'por defecto'}")
    print(f"Energía: {kwh:7.1f} kWh | Horas con CO2 > {REGLAS['co2_aviso']} ppm: {h_co2:5.1f} h | Horas ocupadas fuera de confort: {h_inc:5.1f} h")
