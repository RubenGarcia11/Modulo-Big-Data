"""
Capa de analítica (Big Data / IA ligera) sobre los datos del SCADA.
Solo biblioteca estándar. Uso:
  python analitica.py                                   # datos/historico.csv
  python analitica.py --csv ejercicio/datos_ejercicio.csv
  python analitica.py --db datos/scada.db               # datos del SCADA en vivo
Genera un informe en consola y informe.html
"""
import argparse
import csv
import sqlite3
import statistics as st
from collections import defaultdict
from datetime import datetime
from pathlib import Path

PASO_MIN = 5


# ---------- 1. Ingesta ----------------------------------------------------
def cargar(csv_path=None, db_path=None):
    if db_path:
        con = sqlite3.connect(db_path)
        con.row_factory = sqlite3.Row
        filas = [dict(r) for r in con.execute("SELECT * FROM lecturas ORDER BY ts")]
    else:
        with open(csv_path, encoding="utf-8") as fh:
            filas = list(csv.DictReader(fh))
    for r in filas:
        r["dt"] = datetime.fromisoformat(r["ts"])
        for k in ("t_ext", "temp", "co2", "potencia_kw"):
            r[k] = float(r[k])
        for k in ("ocupacion", "hvac", "vent"):
            r[k] = int(r[k])
    filas.sort(key=lambda r: (r["zona"], r["dt"]))
    return filas


def por_zona(filas):
    d = defaultdict(list)
    for r in filas:
        d[r["zona"]].append(r)
    return d


# ---------- 2. Calidad del dato --------------------------------------------
def calidad(filas):
    """Huecos (>15 min sin dato), sensores atascados (CO2 constante >=1 h con gente) y picos de temperatura."""
    huecos, atascos, picos = [], [], []
    for zona, rs in por_zona(filas).items():
        for a, b in zip(rs, rs[1:]):
            m = (b["dt"] - a["dt"]).total_seconds() / 60
            if m > 3 * PASO_MIN:
                huecos.append((zona, a["dt"], b["dt"], round(m / 60, 1)))
        i = 0
        while i < len(rs):
            j = i
            while j + 1 < len(rs) and rs[j + 1]["co2"] == rs[i]["co2"]:
                j += 1
            if j - i + 1 >= 12 and any(r["ocupacion"] > 0 for r in rs[i:j + 1]):
                atascos.append((zona, rs[i]["dt"], rs[j]["dt"], rs[i]["co2"]))
            i = j + 1
        temps = [r["temp"] for r in rs]
        for k in range(2, len(rs) - 2):
            med = st.median(temps[k - 2:k + 3])
            if abs(temps[k] - med) > 5:
                picos.append((zona, rs[k]["dt"], temps[k], med))
    return huecos, atascos, picos


# ---------- 3. Detección de anomalías de consumo ---------------------------
def anomalias_consumo(filas, umbral=3.5):
    """z-score robusto (mediana/MAD) respecto al perfil normal (zona, hora, laborable/finde)."""
    perfil = defaultdict(list)
    clave = lambda r: (r["zona"], r["dt"].hour, r["dt"].weekday() >= 5)
    for r in filas:
        perfil[clave(r)].append(r["potencia_kw"])
    stats = {}
    for k, v in perfil.items():
        med = st.median(v)
        mad = max(st.median([abs(x - med) for x in v]), 0.05)
        stats[k] = (med, mad)
    eventos = {}
    for zona, rs in por_zona(filas).items():
        actual = None
        for r in rs:
            med, mad = stats[clave(r)]
            z = 0.6745 * (r["potencia_kw"] - med) / mad
            if z > umbral:
                exceso = (r["potencia_kw"] - med) * PASO_MIN / 60
                if actual and (r["dt"] - actual["fin"]).total_seconds() <= 30 * 60:
                    actual["fin"], actual["kwh"] = r["dt"], actual["kwh"] + exceso
                    actual["ocup"] += r["ocupacion"]; actual["n"] += 1
                else:
                    actual = {"zona": zona, "ini": r["dt"], "fin": r["dt"], "kwh": exceso, "ocup": r["ocupacion"], "n": 1}
                    eventos.setdefault(zona, []).append(actual)
    lista = [e for v in eventos.values() for e in v if (e["fin"] - e["ini"]).total_seconds() >= 3 * 3600]
    for e in lista:  # derroche = exceso de consumo con el edificio vacío; si hay gente, puede ser carga real
        e["tipo"] = "DERROCHE" if e["ocup"] == 0 else "revisar"
    return sorted(lista, key=lambda e: -e["kwh"])


# ---------- 4. Modelo simple: consumo diario vs temperatura exterior -------
def modelo_consumo(filas):
    dias = defaultdict(lambda: {"kwh": 0.0, "t": []})
    for r in filas:
        d = dias[r["dt"].date()]
        d["kwh"] += r["potencia_kw"] * PASO_MIN / 60
        d["t"].append(r["t_ext"])
    lab = [(st.mean(d["t"]), d["kwh"]) for dia, d in dias.items() if dia.weekday() < 5]
    x, y = zip(*lab)
    reg = st.linear_regression(x, y)
    r2 = st.correlation(x, y) ** 2
    return reg, r2, {d: v["kwh"] for d, v in sorted(dias.items())}


# ---------- 5. Informe -----------------------------------------------------
def informe(filas):
    huecos, atascos, picos = calidad(filas)
    evs = anomalias_consumo(filas)
    reg, r2, diario = modelo_consumo(filas)
    total = sum(r["potencia_kw"] for r in filas) * PASO_MIN / 60
    perdido = sum(e["kwh"] for e in evs if e["tipo"] == "DERROCHE")

    print(f"\n=== INFORME  ({len(filas):,} lecturas, {len(diario)} días, {total:,.0f} kWh) ===")
    print(f"\n[Calidad del dato]  huecos: {len(huecos)}  sensores atascados: {len(atascos)}  picos de temperatura: {len(picos)}")
    for z, a, b, h in huecos[:5]:
        print(f"  hueco   {z:<10} {a:%d/%m %H:%M} -> {b:%d/%m %H:%M}  ({h} h)")
    for z, a, b, v in atascos:
        print(f"  atasco  {z:<10} CO2 = {v} ppm de {a:%d/%m %H:%M} a {b:%d/%m %H:%M}")
    for z, t, v, m in picos[:5]:
        print(f"  pico    {z:<10} {t:%d/%m %H:%M}  {v:.1f} °C (mediana local {m:.1f})")
    print(f"\n[Anomalías de consumo >=3 h]  {len(evs)} eventos; derroche sin ocupación: {perdido:,.0f} kWh ({perdido / total:.1%} del total)")
    for e in evs:
        h = (e["fin"] - e["ini"]).total_seconds() / 3600
        print(f"  {e['zona']:<10} {e['ini']:%a %d/%m %H:%M} -> {e['fin']:%a %d/%m %H:%M}  {h:4.1f} h  +{e['kwh']:.1f} kWh  [{e['tipo']}]")
    print(f"\n[Modelo]  kWh/día (laborable) = {reg.intercept:.1f} + ({reg.slope:.2f}) × T_ext   R² = {r2:.2f}")
    print(f"  Predicción para un día laborable de 8 °C: {reg.intercept + reg.slope * 8:.0f} kWh")
    escribir_html(filas, evs, diario, (huecos, atascos, picos), total, perdido, (reg, r2))
    return evs


def escribir_html(filas, evs, diario, calidad_, total, perdido, modelo):
    """Informe autocontenido con SVG, sin dependencias."""
    dias = list(diario.items())
    W, H, m = 760, 220, 34
    mx = max(v for _, v in dias) * 1.1
    bw = (W - 2 * m) / len(dias)
    ev_dias = {e["ini"].date() for e in evs}
    barras = "".join(
        f'<rect x="{m + i * bw + 1:.1f}" y="{H - m - v / mx * (H - 2 * m):.1f}" width="{bw - 2:.1f}" '
        f'height="{v / mx * (H - 2 * m):.1f}" fill="{"#ff5c5c" if d in ev_dias else "#4cc2ff"}"><title>{d} · {v:.0f} kWh</title></rect>'
        for i, (d, v) in enumerate(dias))
    filas_ev = "".join(
        f"<tr><td>{e['zona']}</td><td>{e['ini']:%a %d/%m %H:%M}</td><td>{e['fin']:%a %d/%m %H:%M}</td>"
        f"<td>{(e['fin'] - e['ini']).total_seconds() / 3600:.1f} h</td><td>+{e['kwh']:.1f} kWh</td><td>{e['tipo']}</td></tr>" for e in evs)
    huecos, atascos, picos = calidad_
    reg, r2 = modelo
    html = f"""<!DOCTYPE html><html lang="es"><meta charset="utf-8"><title>Informe de edificio</title>
<style>body{{font:15px system-ui;background:#0e1621;color:#e6edf5;max-width:820px;margin:30px auto;padding:0 16px}}
h1,h2{{font-weight:600}} .k{{display:flex;gap:14px}} .k div{{background:#16212f;border:1px solid #243447;border-radius:12px;padding:12px 16px;flex:1}}
.k b{{font-size:24px;display:block}} table{{border-collapse:collapse;width:100%}} td,th{{padding:6px 8px;border-bottom:1px solid #243447;text-align:left}}
svg{{background:#16212f;border-radius:12px}} small{{color:#8aa0b6}}</style>
<h1>Informe de analítica del edificio</h1>
<div class="k"><div><small>Energía total</small><b>{total:,.0f} kWh</b></div>
<div><small>Derroche sin ocupación</small><b>{perdido:,.0f} kWh ({perdido / total:.1%})</b></div>
<div><small>Problemas de dato</small><b>{len(huecos) + len(atascos) + len(picos)}</b></div></div>
<h2>Consumo diario <small>(rojo = día con anomalía)</small></h2>
<svg width="{W}" height="{H}">{barras}<line x1="{m}" x2="{W - m}" y1="{H - m}" y2="{H - m}" stroke="#8aa0b6"/></svg>
<h2>Anomalías de consumo</h2><table><tr><th>Zona</th><th>Inicio</th><th>Fin</th><th>Duración</th><th>Exceso</th><th>Tipo</th></tr>{filas_ev}</table>
<h2>Modelo</h2><p>kWh/día = {reg.intercept:.1f} + ({reg.slope:.2f}) × T<sub>ext</sub> &nbsp; (R² = {r2:.2f})</p></html>"""
    Path("informe.html").write_text(html, encoding="utf-8")
    print("\nInforme HTML -> informe.html")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--csv", default="datos/historico.csv")
    ap.add_argument("--db")
    a = ap.parse_args()
    informe(cargar(None if a.db else a.csv, a.db))
