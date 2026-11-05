"""Configuración del simulador: parcelas, umbrales y parámetros de ejecución."""
from dataclasses import dataclass
from datetime import datetime, timezone


@dataclass(frozen=True)
class PlotConfig:
    plot_id: str
    crop: str
    area_ha: float
    irrigation_on_below: float    # % humedad: por debajo se activa el riego
    irrigation_off_above: float   # % humedad: por encima se detiene el riego


PLOTS = [
    PlotConfig("P001", "tomates", 2.0, 22.0, 32.0),
    PlotConfig("P002", "lechugas", 1.5, 25.0, 35.0),
    PlotConfig("P003", "maíz", 5.0, 20.0, 30.0),
    PlotConfig("P004", "fresas", 1.0, 24.0, 34.0),
    PlotConfig("P005", "pimientos", 2.0, 22.0, 32.0),
]


@dataclass
class Config:
    # --- Ejecución ---
    num_plots: int = 5
    generation_interval: float = 5.0     # segundos REALES entre ciclos (solo con realtime)
    simulation_duration: float = 400.0   # modo limitado: duración => duration/interval ciclos
    max_events: int | None = None        # modo limitado: parar tras N eventos
    continuous: bool = False             # modo continuo (hasta Ctrl+C / SIGTERM)
    realtime: bool = False               # dormir `generation_interval` entre ciclos
    random_seed: int = 42
    enable_anomalies: bool = True
    output_dir: str = "data"
    farm_id: str = "FARM001"
    start_time: datetime | None = None   # reloj virtual; por defecto, ahora (UTC, hora en punto)
    time_step_s: float = 600.0           # segundos SIMULADOS que avanza el reloj virtual por ciclo

    # --- Reglas de simulación ---
    evaporation_pct_per_h: float = 2.5   # pérdida de humedad con radiación máxima
    base_loss_pct_per_h: float = 0.25    # pérdida nocturna (drenaje/evaporación mínima)
    rain_gain_pct_per_mm: float = 0.9    # humedad ganada por mm de lluvia
    irrigation_gain_pct_per_min: float = 0.15  # humedad ganada por minuto a caudal nominal
    rain_stops_irrigation_mm: float = 1.0
    max_irrigation_minutes: float = 120.0
    irrigation_lockout_ticks: int = 3    # ciclos sin reiniciar riego tras un fallo
    min_expected_flow_l_min: float = 5.0

    # --- Umbrales de alerta ---
    high_air_temp_c: float = 33.0
    alert_cooldown_ticks: int = 6        # evita repetir la misma alerta en cada ciclo

    # --- Probabilidades de anomalías simuladas (por dispositivo y ciclo) ---
    p_sensor_failure: float = 0.004
    p_irrigation_failure: float = 0.15   # al arrancar el riego
    p_water_leak: float = 0.01
    heat_offset_max_c: float = 5.0       # sobrecalentamiento aleatorio de la jornada

    def resolved_start(self) -> datetime:
        if self.start_time is not None:
            return self.start_time
        return datetime.now(timezone.utc).replace(minute=0, second=0, microsecond=0)

    def max_ticks(self) -> int | None:
        if self.continuous:
            return None
        return int(self.simulation_duration // self.generation_interval) + 1
