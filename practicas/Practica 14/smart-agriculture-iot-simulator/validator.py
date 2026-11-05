"""Validación de los archivos JSONL generados. Uso: python validator.py [data]"""
import json
import os
import re
import sys

from data_writer import FILES

ISO_UTC = re.compile(r"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$")
DEVICE = re.compile(r"^(SOIL-P\d{3}-0[12]|IRR-P\d{3}-01|WEATHER-001)$")
REQUIRED = ("event_id", "timestamp", "device_id")
ALERT_CODES = {"LOW_SOIL_MOISTURE", "HIGH_TEMPERATURE", "IRRIGATION_FAILURE", "WATER_LEAK", "SENSOR_FAILURE"}


def load(output_dir: str) -> dict[str, list[dict]]:
    """Lee línea a línea; lanza ValueError si alguna línea no es un objeto JSON."""
    data = {}
    for kind, fname in FILES.items():
        rows = []
        with open(os.path.join(output_dir, fname), encoding="utf-8") as fh:
            for n, line in enumerate(fh, 1):
                obj = json.loads(line)
                if not isinstance(obj, dict):
                    raise ValueError(f"{fname}:{n} no es un objeto JSON")
                rows.append(obj)
        data[kind] = rows
    return data


def validate(output_dir: str) -> list[str]:
    """Devuelve la lista de problemas encontrados (vacía si todo es correcto)."""
    try:
        data = load(output_dir)
    except (ValueError, OSError) as e:
        return [f"JSONL inválido: {e}"]
    errors, ids = [], set()
    for kind, rows in data.items():
        for r in rows:
            for f in REQUIRED:
                if f not in r:
                    errors.append(f"{kind}: falta {f}")
            if r.get("event_type") != kind:
                errors.append(f"{kind}: event_type incorrecto en {r.get('event_id')}")
            if r["event_id"] in ids:
                errors.append(f"event_id duplicado {r['event_id']}")
            ids.add(r["event_id"])
            if not ISO_UTC.match(r["timestamp"]):
                errors.append(f"timestamp no ISO UTC: {r['timestamp']}")
            if not DEVICE.match(r["device_id"]):
                errors.append(f"device_id desconocido: {r['device_id']}")
            if kind == "alert" and r.get("alert_code") not in ALERT_CODES:
                errors.append(f"alert_code desconocido: {r.get('alert_code')}")
    return errors


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "data"
    total = sum(len(v) for v in load(out).values()) if not validate(out)[:1] else 0
    problems = validate(out)
    for p in problems[:20]:
        print("ERROR:", p)
    print(f"{'OK' if not problems else 'FALLO'}: {total} eventos, {len(problems)} problemas")
    sys.exit(1 if problems else 0)
