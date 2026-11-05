"""Escritura JSON Lines en modo append, una línea completa por evento."""
import json
import os

FILES = {
    "sensor_reading": "sensor_readings.jsonl",
    "weather_reading": "weather_readings.jsonl",
    "irrigation_event": "irrigation_events.jsonl",
    "alert": "alerts.jsonl",
}


class JsonlWriter:
    def __init__(self, output_dir: str):
        os.makedirs(output_dir, exist_ok=True)
        self.counts = {k: 0 for k in FILES}
        # Modo "a": no se sobrescriben registros previos. buffering=1 => volcado por línea.
        self._fh = {k: open(os.path.join(output_dir, f), "a", encoding="utf-8", buffering=1)
                    for k, f in FILES.items()}

    def write(self, event: dict) -> None:
        line = json.dumps(event, ensure_ascii=False, separators=(",", ":")) + "\n"
        fh = self._fh[event["event_type"]]
        fh.write(line)          # una sola escritura por línea: no quedan líneas a medias
        fh.flush()
        self.counts[event["event_type"]] += 1

    @property
    def total(self) -> int:
        return sum(self.counts.values())

    def close(self) -> None:
        for fh in self._fh.values():
            fh.close()
