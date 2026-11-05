"""Controlador de riego por parcela: reglas de activación, caudal y volumen."""
import random

from config import Config, PlotConfig


class IrrigationController:
    def __init__(self, plot: PlotConfig, cfg: Config, rng: random.Random):
        self.plot, self.cfg, self.rng = plot, cfg, rng
        self.device_id = f"IRR-{plot.plot_id}-01"
        self.nominal_flow = 15.0 * plot.area_ha + 5.0   # l/min, proporcional a la superficie
        self.battery = rng.uniform(80, 100)
        self.on = False
        self.flow = 0.0
        self.pressure = 1.0
        self.volume = 0.0
        self.minutes_on = 0.0
        self.failing = False       # riego ON pero sin caudal (anomalía)
        self.leak_ticks = 0        # fuga: caudal con válvula cerrada
        self.lockout = 0
        self.reason = "PERIODIC_TELEMETRY"

    @property
    def valve(self) -> str:
        return "OPEN" if self.on else "CLOSED"

    def accumulate(self, dt_min: float) -> None:
        """Volumen e intervalo transcurridos desde el ciclo anterior (con el caudal anterior)."""
        self.volume += self.flow * dt_min
        if self.on:
            self.minutes_on += dt_min
        self.battery = max(0.0, self.battery - self.rng.uniform(0.0, 0.05))

    def decide(self, moisture: float, rain_mm: float, inject: bool) -> list[str]:
        """Aplica reglas de arranque/parada y actualiza caudal/presión.

        Devuelve alertas generadas por el propio controlador: IRRIGATION_FAILURE, WATER_LEAK.
        """
        cfg, rng, alerts = self.cfg, self.rng, []
        self.reason = "PERIODIC_TELEMETRY"
        self.lockout = max(0, self.lockout - 1)

        if self.on:
            if self.failing and self.flow < cfg.min_expected_flow_l_min and self.minutes_on > 0:
                alerts.append("IRRIGATION_FAILURE")
                self._stop("FAILURE_SHUTDOWN")
                self.failing, self.lockout = False, cfg.irrigation_lockout_ticks
            elif moisture >= self.plot.irrigation_off_above:
                self._stop("TARGET_MOISTURE_REACHED")
            elif rain_mm >= cfg.rain_stops_irrigation_mm:
                self._stop("RAIN_DETECTED")
            elif self.minutes_on >= cfg.max_irrigation_minutes:
                self._stop("MAX_DURATION_SAFETY")
        elif (self.lockout == 0 and self.leak_ticks == 0 and moisture < self.plot.irrigation_on_below
              and rain_mm < cfg.rain_stops_irrigation_mm):
            self.on, self.minutes_on, self.reason = True, 0.0, "LOW_SOIL_MOISTURE"
            self.failing = inject and rng.random() < cfg.p_irrigation_failure

        # Fuga: flujo inesperado con la válvula cerrada.
        if not self.on:
            if self.leak_ticks > 0:
                self.leak_ticks -= 1
            elif inject and rng.random() < cfg.p_water_leak:
                self.leak_ticks = rng.randint(2, 4)
                alerts.append("WATER_LEAK")

        self._update_flow()
        return alerts

    def _stop(self, reason: str) -> None:
        self.on, self.reason = False, reason

    def _update_flow(self) -> None:
        rng = self.rng
        if self.on and self.failing:
            self.flow, self.pressure = round(rng.uniform(0.0, 1.0), 1), round(rng.uniform(0.3, 0.8), 2)
        elif self.on:
            self.flow = round(self.nominal_flow * rng.uniform(0.97, 1.03), 1)
            self.pressure = round(rng.uniform(2.1, 2.5), 2)
        elif self.leak_ticks > 0:
            self.flow, self.pressure = round(rng.uniform(4.0, 12.0), 1), round(rng.uniform(1.4, 1.8), 2)
        else:
            self.flow, self.pressure = 0.0, round(rng.uniform(0.9, 1.2), 2)
