"""Estación meteorológica compartida: ciclo diario, lluvia por rachas y viento."""
import math
import random
from datetime import datetime

from config import Config


class WeatherStation:
    def __init__(self, cfg: Config, rng: random.Random):
        self.cfg, self.rng = cfg, rng
        self.heat_offset = rng.uniform(0, cfg.heat_offset_max_c)
        self.temp_noise = 0.0
        self.cloud = rng.uniform(0.7, 1.0)   # 1.0 = cielo despejado
        self.wind = rng.uniform(1, 5)
        self.raining = False

    def step(self, t: datetime) -> dict:
        """Estado de la estación en `t`; la lluvia es la caída durante el intervalo previo."""
        rng = self.rng
        hour = t.hour + t.minute / 60 + t.second / 3600

        # Lluvia: cadena de Markov simple (empieza con p=3 %, persiste con p=60 %).
        self.raining = rng.random() < (0.6 if self.raining else 0.03)
        rain = round(min(15.0, rng.uniform(0.5, 12.0)), 1) if self.raining else 0.0

        self.cloud = min(1.0, max(0.3, self.cloud + rng.gauss(0, 0.05)))
        cloud = self.cloud * (0.4 if self.raining else 1.0)

        # Radiación: media sinusoide entre las 6 y las 18 h, cero por la noche.
        sun = math.sin(math.pi * (hour - 6) / 12)
        radiation = max(0.0, 1050 * sun * cloud) if 6 <= hour <= 18 else 0.0
        radiation = min(1100.0, radiation * rng.uniform(0.97, 1.03))

        # Temperatura: mínimo ~03 h, máximo ~15 h, con ruido autocorrelado.
        self.temp_noise = 0.9 * self.temp_noise + rng.gauss(0, 0.4)
        temp = 24 + self.heat_offset + 9 * math.sin(2 * math.pi * (hour - 9) / 24)
        temp += self.temp_noise - (3.0 if self.raining else 0.0)
        temp = min(40.0, max(5.0, temp))

        humidity = 65 - (temp - 22) * 2.2 + (15 if self.raining else 0) + rng.gauss(0, 2)
        humidity = min(95.0, max(20.0, humidity))

        self.wind = min(15.0, max(0.0, self.wind + rng.gauss(0, 0.6)))

        return {
            "air_temperature_c": round(temp, 1),
            "air_humidity_pct": round(humidity, 1),
            "solar_radiation_w_m2": round(radiation, 1),
            "rainfall_mm": rain,
            "wind_speed_ms": round(self.wind, 1),
        }
