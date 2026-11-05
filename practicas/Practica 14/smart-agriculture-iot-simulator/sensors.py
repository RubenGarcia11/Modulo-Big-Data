"""Estado físico de cada parcela y sensores de suelo."""
import random
from dataclasses import dataclass, field

from config import Config, PlotConfig


def clamp(x: float, lo: float, hi: float) -> float:
    return max(lo, min(hi, x))


class PlotState:
    """Estado latente de una parcela; los sensores solo lo observan con ruido."""

    def __init__(self, plot: PlotConfig, rng: random.Random):
        self.plot = plot
        self.moisture = rng.uniform(plot.irrigation_on_below + 3, plot.irrigation_on_below + 10)
        self.soil_temp = rng.uniform(15, 20)
        self.ph = rng.uniform(6.0, 7.2)
        self.ec = rng.uniform(0.6, 1.6)

    def advance(self, weather: dict, flow_l_min: float, nominal_flow: float,
                dt_min: float, cfg: Config, rng: random.Random) -> None:
        """Avanza `dt_min` minutos: evaporación, lluvia y aporte del riego."""
        sun = weather["solar_radiation_w_m2"] / 1100
        loss_per_h = cfg.base_loss_pct_per_h + cfg.evaporation_pct_per_h * sun \
            + 0.02 * weather["wind_speed_ms"]
        irrigated = cfg.irrigation_gain_pct_per_min * dt_min * (flow_l_min / nominal_flow)
        rain = cfg.rain_gain_pct_per_mm * weather["rainfall_mm"]
        self.moisture = clamp(self.moisture - loss_per_h * dt_min / 60 + irrigated + rain, 10.0, 45.0)

        # La temperatura del suelo sigue (con retraso) a la del aire.
        self.soil_temp = clamp(self.soil_temp + 0.12 * (weather["air_temperature_c"] - self.soil_temp)
                               - 0.2 * (rain > 0), 8.0, 35.0)
        self.ph = clamp(self.ph + rng.gauss(0, 0.01), 5.5, 8.0)
        # La conductividad sube al secarse el suelo (sales concentradas) y baja al regar/llover.
        self.ec = clamp(self.ec + 0.004 * dt_min / 10 * (1 if irrigated + rain == 0 else -2.5)
                        + rng.gauss(0, 0.005), 0.2, 3.0)


@dataclass
class SoilSensor:
    device_id: str
    plot_id: str
    depth_cm: int
    moisture_offset: float   # los sensores profundos retienen algo más de humedad
    battery: float
    fail_ticks: int = 0
    fail_mode: str = ""      # "faulty" (valores absurdos) | "absent" (sin lectura)
    status: str = "OK"

    def drain_battery(self, rng: random.Random) -> None:
        self.battery = max(0.0, self.battery - rng.uniform(0.0, 0.05))

    def read(self, state: PlotState, rng: random.Random) -> dict:
        if self.fail_ticks > 0 and self.fail_mode == "faulty":
            return {"soil_moisture_pct": None, "soil_temperature_c": -127.0,
                    "soil_ph": None, "soil_ec_ds_m": None}
        return {
            "soil_moisture_pct": round(clamp(state.moisture + self.moisture_offset + rng.gauss(0, 0.3), 10, 45), 1),
            "soil_temperature_c": round(clamp(state.soil_temp - self.depth_cm / 100 + rng.gauss(0, 0.15), 8, 35), 1),
            "soil_ph": round(clamp(state.ph + rng.gauss(0, 0.03), 5.5, 8.0), 2),
            "soil_ec_ds_m": round(clamp(state.ec + rng.gauss(0, 0.02), 0.2, 3.0), 2),
        }

    def device_status(self) -> str:
        if self.fail_ticks > 0:
            return "ERROR"
        return "LOW_BATTERY" if self.battery < 15 else "OK"


def build_soil_sensors(plot: PlotConfig, rng: random.Random) -> list[SoilSensor]:
    return [
        SoilSensor(f"SOIL-{plot.plot_id}-{i + 1:02d}", plot.plot_id, depth, offset,
                   rng.uniform(80, 100))
        for i, (depth, offset) in enumerate([(20, 0.0), (40, 1.2)])
    ]
