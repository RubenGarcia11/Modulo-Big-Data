"""Orquestador: reloj virtual, estado por parcela y generación de eventos."""
import random
import threading
import uuid
from datetime import datetime, timedelta

from anomalies import SEVERITY, AnomalyEngine
from config import PLOTS, Config
from data_writer import JsonlWriter
from irrigation import IrrigationController
from sensors import PlotState, build_soil_sensors
from weather import WeatherStation

WEATHER_ID = "WEATHER-001"

ALERT_MESSAGES = {
    "LOW_SOIL_MOISTURE": "Humedad del suelo por debajo del umbral",
    "HIGH_TEMPERATURE": "Temperatura del aire por encima del umbral",
    "IRRIGATION_FAILURE": "Riego activado sin caudal suficiente",
    "WATER_LEAK": "Flujo de agua inesperado con la válvula cerrada",
    "SENSOR_FAILURE": "Lecturas defectuosas o ausencia de lectura del sensor",
}


def iso(t: datetime) -> str:
    return t.strftime("%Y-%m-%dT%H:%M:%SZ")


class Simulator:
    def __init__(self, cfg: Config, writer: JsonlWriter, stop: threading.Event | None = None):
        self.cfg, self.writer = cfg, writer
        self.stop = stop or threading.Event()
        self.rng = random.Random(cfg.random_seed)        # reproducible
        # El event_id deriva de un run_id aleatorio (no de la semilla): único entre ejecuciones.
        self.run_id = uuid.uuid4()
        self._seq = 0
        self.time = cfg.resolved_start()
        self.tick = 0

        plots = PLOTS[: cfg.num_plots]
        self.weather = WeatherStation(cfg, self.rng)
        self.anomalies = AnomalyEngine(cfg, self.rng)
        self.states = {p.plot_id: PlotState(p, self.rng) for p in plots}
        self.sensors = {p.plot_id: build_soil_sensors(p, self.rng) for p in plots}
        self.irrigation = {p.plot_id: IrrigationController(p, cfg, self.rng) for p in plots}
        self.weather_battery = self.rng.uniform(90, 100)
        self.last_weather: dict = {}

    # ---- utilidades ----
    def _event(self, event_type: str, device_id: str, t: datetime, **fields) -> dict:
        self._seq += 1
        base = {"event_id": str(uuid.uuid5(self.run_id, str(self._seq))), "timestamp": iso(t),
                "device_id": device_id, "event_type": event_type, "farm_id": self.cfg.farm_id}
        base.update(fields)
        return base

    def _alert(self, code: str, device_id: str, t: datetime, plot_id: str | None,
               measured: float, threshold: float, message: str | None = None) -> None:
        extra = {"plot_id": plot_id} if plot_id else {}
        self.writer.write(self._event(
            "alert", device_id, t, **extra, alert_code=code, severity=SEVERITY[code],
            measured_value=measured, threshold_value=threshold,
            message=message or ALERT_MESSAGES[code]))

    def _ts(self) -> datetime:
        """Pequeño desfase (0-4 s) para que los dispositivos no emitan en el mismo segundo."""
        return self.time + timedelta(seconds=self.rng.randint(0, 4))

    # ---- un ciclo ----
    def step(self) -> None:
        cfg, dt_min = self.cfg, self.cfg.time_step_s / 60
        if self.tick > 0:
            self.time += timedelta(seconds=cfg.time_step_s)
        w = self.weather.step(self.time)
        self.last_weather = w
        t_ev = self._ts()

        # 1) Avanza el estado físico con el caudal del ciclo anterior.
        for pid, st in self.states.items():
            irr = self.irrigation[pid]
            if self.tick > 0:
                st.advance(w, irr.flow, irr.nominal_flow, dt_min, cfg, self.rng)
                irr.accumulate(dt_min)

        # 2) Estación meteorológica.
        self.weather_battery = max(0.0, self.weather_battery - self.rng.uniform(0, 0.03))
        self.writer.write(self._event(
            "weather_reading", WEATHER_ID, t_ev, measurements=w,
            battery_pct=int(self.weather_battery),
            device_status="OK" if self.weather_battery >= 15 else "LOW_BATTERY"))
        if w["air_temperature_c"] > cfg.high_air_temp_c and self.anomalies.ready(
                "HIGH_TEMPERATURE", WEATHER_ID, self.tick):
            self._alert("HIGH_TEMPERATURE", WEATHER_ID, t_ev, None,
                        w["air_temperature_c"], cfg.high_air_temp_c)

        for pid, st in self.states.items():
            plot, irr = st.plot, self.irrigation[pid]

            # 3) Riego: reglas y anomalías propias del controlador.
            for code in irr.decide(st.moisture, w["rainfall_mm"], self.anomalies.enabled):
                if self.anomalies.ready(code, irr.device_id, self.tick):
                    if code == "IRRIGATION_FAILURE":
                        self._alert(code, irr.device_id, self.time, pid,
                                    irr.flow, cfg.min_expected_flow_l_min)
                    else:
                        self._alert(code, irr.device_id, self.time, pid,
                                    irr.flow, 0.0)
            t_irr = self._ts()
            self.writer.write(self._event(
                "irrigation_event", irr.device_id, t_irr, plot_id=pid,
                irrigation_status="ON" if irr.on else "OFF", valve_status=irr.valve,
                water_flow_l_min=irr.flow, water_pressure_bar=irr.pressure,
                water_volume_l=round(irr.volume, 1), reason=irr.reason,
                battery_pct=int(irr.battery),
                device_status="LOW_BATTERY" if irr.battery < 15 else "OK"))

            # 4) Sensores de suelo.
            for s in self.sensors[pid]:
                s.drain_battery(self.rng)
                started = self.anomalies.maybe_fail_sensor(s)
                t_s = self._ts()
                if started:
                    self._alert("SENSOR_FAILURE", s.device_id, t_s, pid, 0.0, 1.0,
                                "Sensor sin lectura" if s.fail_mode == "absent"
                                else "Lecturas defectuosas del sensor")
                if s.fail_ticks > 0 and s.fail_mode == "absent":
                    continue     # ausencia de lectura: no se emite evento
                m = s.read(st, self.rng)
                self.writer.write(self._event(
                    "sensor_reading", s.device_id, t_s, plot_id=pid, crop=plot.crop,
                    sensor_depth_cm=s.depth_cm, measurements=m,
                    battery_pct=int(s.battery), device_status=s.device_status()))
                moisture = m["soil_moisture_pct"]
                if moisture is not None and moisture < plot.irrigation_on_below and \
                        self.anomalies.ready("LOW_SOIL_MOISTURE", s.device_id, self.tick):
                    self._alert("LOW_SOIL_MOISTURE", s.device_id, t_s, pid,
                                moisture, plot.irrigation_on_below)
        self.tick += 1

    # ---- bucle principal ----
    def run(self) -> None:
        max_ticks = self.cfg.max_ticks()
        while not self.stop.is_set():
            if max_ticks is not None and self.tick >= max_ticks:
                break
            if self.cfg.max_events is not None and self.writer.total >= self.cfg.max_events:
                break
            self.step()
            if self.cfg.realtime or self.cfg.continuous:
                self.stop.wait(self.cfg.generation_interval)
