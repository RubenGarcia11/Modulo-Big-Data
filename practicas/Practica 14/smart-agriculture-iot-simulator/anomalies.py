"""Anomalías: alertas con enfriamiento y fallos aleatorios de sensores."""
import random

from config import Config

# (código, gravedad por defecto)
SEVERITY = {
    "LOW_SOIL_MOISTURE": "WARNING",
    "HIGH_TEMPERATURE": "WARNING",
    "IRRIGATION_FAILURE": "CRITICAL",
    "WATER_LEAK": "CRITICAL",
    "SENSOR_FAILURE": "WARNING",
}


class AnomalyEngine:
    def __init__(self, cfg: Config, rng: random.Random):
        self.cfg, self.rng = cfg, rng
        self._last: dict[tuple[str, str], int] = {}

    @property
    def enabled(self) -> bool:
        return self.cfg.enable_anomalies

    def ready(self, code: str, device_id: str, tick: int) -> bool:
        """True si se puede emitir la alerta (no se repite dentro del enfriamiento)."""
        if not self.enabled:
            return False
        last = self._last.get((code, device_id))
        if last is not None and tick - last < self.cfg.alert_cooldown_ticks:
            return False
        self._last[(code, device_id)] = tick
        return True

    def maybe_fail_sensor(self, sensor) -> bool:
        """Puede iniciar un fallo en el sensor; devuelve True si comienza en este ciclo."""
        if sensor.fail_ticks > 0:
            sensor.fail_ticks -= 1
            if sensor.fail_ticks == 0:
                sensor.fail_mode = ""
            return False
        if self.enabled and self.rng.random() < self.cfg.p_sensor_failure:
            sensor.fail_ticks = self.rng.randint(2, 5)
            sensor.fail_mode = self.rng.choice(["faulty", "absent"])
            return True
        return False
