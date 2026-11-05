"""Punto de entrada CLI del simulador IoT de AgroSmart Solutions."""
import argparse
import signal
import threading
from datetime import datetime, timezone

from config import Config
from data_writer import JsonlWriter
from simulator import Simulator


def parse_args(argv=None) -> Config:
    d = Config()
    p = argparse.ArgumentParser(description="Simulador de sensores IoT para agricultura inteligente")
    p.add_argument("--plots", type=int, default=d.num_plots, choices=range(1, 6), help="nº de parcelas (1-5)")
    p.add_argument("--interval", type=float, default=d.generation_interval, help="segundos entre ciclos")
    p.add_argument("--duration", type=float, default=d.simulation_duration,
                   help="modo limitado: segundos de generación (ciclos = duration/interval)")
    p.add_argument("--max-events", type=int, default=None, help="modo limitado: parar tras N eventos")
    p.add_argument("--continuous", action="store_true", help="modo continuo (Ctrl+C para detener)")
    p.add_argument("--realtime", action="store_true", help="dormir `interval` s reales entre ciclos")
    p.add_argument("--seed", type=int, default=d.random_seed, help="semilla aleatoria")
    p.add_argument("--no-anomalies", action="store_true", help="desactiva anomalías y alertas")
    p.add_argument("--output-dir", default=d.output_dir, help="carpeta de salida")
    p.add_argument("--time-step", type=float, default=d.time_step_s,
                   help="segundos SIMULADOS que avanza el reloj virtual por ciclo")
    p.add_argument("--start", help="inicio del reloj virtual, ISO 8601 UTC (ej. 2026-10-30T06:00:00Z)")
    a = p.parse_args(argv)
    start = None
    if a.start:
        start = datetime.fromisoformat(a.start.replace("Z", "+00:00")).astimezone(timezone.utc)
    return Config(num_plots=a.plots, generation_interval=a.interval, simulation_duration=a.duration,
                  max_events=a.max_events, continuous=a.continuous, realtime=a.realtime,
                  random_seed=a.seed, enable_anomalies=not a.no_anomalies, output_dir=a.output_dir,
                  time_step_s=a.time_step, start_time=start)


def main(argv=None) -> int:
    cfg = parse_args(argv)
    stop = threading.Event()
    for sig in (signal.SIGINT, signal.SIGTERM):
        signal.signal(sig, lambda *_: stop.set())   # parada controlada: termina el ciclo en curso

    writer = JsonlWriter(cfg.output_dir)
    try:
        Simulator(cfg, writer, stop).run()
    finally:
        writer.close()
    print(f"Eventos generados: {writer.total} -> {cfg.output_dir}/")
    for kind, n in writer.counts.items():
        print(f"  {kind:<18}{n}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
