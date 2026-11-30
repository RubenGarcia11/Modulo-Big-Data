"""
Gemelo simulado de un edificio inteligente (solo biblioteca estándar de Python).

Capas que representa este módulo:
  - IoT / campo   -> Zona.leer(): sensores (temperatura, CO2, ocupación, potencia)
  - Control (PLC) -> controlar(): reglas de histéresis sobre actuadores (HVAC, ventilación)
  - SCADA         -> evaluar_alarmas(): supervisión y alarmas
"""
import math
import random
from collections import deque
from datetime import datetime, timedelta

DT_MIN = 5  # minutos simulados por muestra

# Parámetros de las reglas de control: se pueden tocar (ejercicio práctico)
REGLAS = {
    "consigna_c": 22.0,        # temperatura objetivo con gente
    "banda_on_c": 0.8,         # se enciende HVAC si |T - consigna| > banda_on
    "banda_off_c": 0.3,        # se apaga si |T - consigna| < banda_off
    "proteccion_min_c": 12.0,  # sin gente: HVAC solo si T fuera de [min, max]
    "proteccion_max_c": 30.0,
    "co2_vent_on": 900,        # ppm
    "co2_vent_off": 700,
    "co2_aviso": 1000,
    "co2_critico": 1500,
    "temp_conf_min": 17.0,     # rango de confort (alarma si hay gente)
    "temp_conf_max": 26.0,
    "potencia_noche_kw": 1.0,  # alarma de consumo anómalo sin ocupación
}

PERFIL_ZONAS = {
    # nombre: (aforo, horario por tramos [(h_ini, h_fin)], abre_fin_de_semana)
    "Recepción": (6, [(8, 19)], False),
    "Oficinas": (25, [(8, 18)], False),
    "Aula": (30, [(9, 14), (16, 20)], False),
}


def temp_exterior(ts: datetime) -> float:
    """Temperatura exterior: ciclo diario + un poco de variación entre días."""
    hora = ts.hour + ts.minute / 60
    ciclo = math.sin((hora - 9) / 24 * 2 * math.pi)  # mínimo ~03h, máximo ~15h
    dia = ts.toordinal()
    variacion = 3.0 * math.sin(dia * 0.7) + 1.5 * math.sin(dia * 2.3)
    return 9.0 + 5.0 * ciclo + variacion


class Zona:
    def __init__(self, nombre, rng):
        self.nombre = nombre
        self.aforo, self.tramos, self.finde = PERFIL_ZONAS[nombre]
        self.rng = rng
        self.temp = 17.0
        self.co2 = 430.0
        self.ocupacion = 0
        self.hvac = False
        self.vent = False
        self.modo = "auto"          # auto | manual
        self.hvac_manual = False
        self.vent_manual = False
        self.potencia = 0.0
        self.hist = {k: deque(maxlen=90) for k in ("temp", "co2", "potencia")}
        self.fallo_co2 = None       # valor congelado si el sensor está atascado
        self.fallo_hvac_on = False  # HVAC bloqueado en ON (actuador atascado)

    # --- ocupación (el "usuario" del edificio) ---------------------------
    def _ocupacion(self, ts):
        if ts.weekday() >= 5 and not self.finde:
            return 0
        h = ts.hour + ts.minute / 60
        for ini, fin in self.tramos:
            if ini <= h < fin:
                # rampa de llegada/salida y algo de ruido
                factor = min(1.0, (h - ini) / 0.75 + 0.2, (fin - h) / 0.75 + 0.2)
                ruido = 0.75 + 0.25 * self.rng.random()
                return max(0, round(self.aforo * factor * ruido))
        return 0

    # --- física + sensores ------------------------------------------------
    def avanzar(self, ts, t_ext):
        self.ocupacion = self._ocupacion(ts)

        # temperatura: intercambio con el exterior + calor de personas + HVAC
        t0 = self.temp
        self.temp += 0.012 * (t_ext - t0) + 0.004 * self.ocupacion
        potencia_hvac = 0.0
        if self.hvac or self.fallo_hvac_on:
            consigna = REGLAS["consigna_c"]
            self.temp += 0.35 * (consigna - t0)
            potencia_hvac = 0.4 + 4.0 * min(1.0, abs(consigna - t0) / 3.0)

        # CO2: sube con personas, baja con ventilación
        objetivo = 420 + self.ocupacion * 40 * (1 - 0.65 * (1 if self.vent else 0))
        self.co2 += 0.3 * (objetivo - self.co2)

        # potencia eléctrica
        luces = 0.05 * self.aforo / 6 if self.ocupacion > 0 else 0.0
        potencia_vent = 0.5 if self.vent else 0.0
        self.potencia = 0.35 + luces + potencia_hvac + potencia_vent

    def leer(self, ts, t_ext):
        """Lectura de sensores con ruido (esto es lo que 've' el SCADA)."""
        r = self.rng
        co2_medido = self.co2 + r.gauss(0, 8)
        if self.fallo_co2 is not None:
            co2_medido = self.fallo_co2
        return {
            "ts": ts.isoformat(timespec="minutes"),
            "zona": self.nombre,
            "t_ext": round(t_ext + r.gauss(0, 0.2), 2),
            "temp": round(self.temp + r.gauss(0, 0.1), 2),
            "co2": round(co2_medido, 1),
            "ocupacion": self.ocupacion,
            "hvac": int(self.hvac or self.fallo_hvac_on),
            "vent": int(self.vent),
            "potencia_kw": round(self.potencia + r.gauss(0, 0.03), 3),
        }


def controlar(z: Zona):
    """Lógica de control (lo que correría en el PLC / controlador de zona)."""
    if z.modo == "manual":
        z.hvac, z.vent = z.hvac_manual, z.vent_manual
        return
    R = REGLAS
    dev = abs(z.temp - R["consigna_c"])
    if z.ocupacion > 0:
        if not z.hvac and dev > R["banda_on_c"]:
            z.hvac = True
        elif z.hvac and dev < R["banda_off_c"]:
            z.hvac = False
    else:
        z.hvac = z.temp < R["proteccion_min_c"] or z.temp > R["proteccion_max_c"]
    if not z.vent and z.co2 > R["co2_vent_on"]:
        z.vent = True
    elif z.vent and z.co2 < R["co2_vent_off"]:
        z.vent = False


def evaluar_alarmas(z: Zona, lectura: dict):
    """Lógica de supervisión (SCADA). Devuelve lista de (severidad, mensaje)."""
    R = REGLAS
    out = []
    co2, t, occ, p = lectura["co2"], lectura["temp"], lectura["ocupacion"], lectura["potencia_kw"]
    if co2 > R["co2_critico"]:
        out.append(("crítica", f"{z.nombre}: CO2 crítico ({co2:.0f} ppm)"))
    elif co2 > R["co2_aviso"]:
        out.append(("aviso", f"{z.nombre}: CO2 elevado ({co2:.0f} ppm)"))
    if occ > 0 and not (R["temp_conf_min"] <= t <= R["temp_conf_max"]):
        out.append(("aviso", f"{z.nombre}: temperatura fuera de confort ({t:.1f} °C)"))
    en_banda = R["proteccion_min_c"] + 1 < z.temp < R["proteccion_max_c"] - 1
    h3 = list(z.hist["potencia"])[-3:]  # consumo sostenido 15 min (evita falsas alarmas)
    sostenido = len(h3) == 3 and min(h3) > R["potencia_noche_kw"]
    if occ == 0 and p > R["potencia_noche_kw"] and en_banda and sostenido:  # HVAC sin motivo
        out.append(("crítica", f"{z.nombre}: consumo alto sin ocupación ({p:.1f} kW)"))
    # sensor atascado: valor idéntico durante 12 muestras (1 h) mientras hay gente
    h = list(z.hist["co2"])[-12:]
    if len(h) == 12 and len(set(h)) == 1 and occ > 0:
        out.append(("aviso", f"{z.nombre}: sensor de CO2 posiblemente atascado"))
    return out


def crear_edificio(seed=42):
    rng = random.Random(seed)
    return {n: Zona(n, rng) for n in PERFIL_ZONAS}
