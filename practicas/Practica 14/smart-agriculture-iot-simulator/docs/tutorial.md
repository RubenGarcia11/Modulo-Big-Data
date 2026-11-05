# Tutorial: cómo desarrollé el simulador IoT paso a paso

## 1. Entorno

```bash
mkdir smart-agriculture-iot-simulator && cd smart-agriculture-iot-simulator
git init
python3 --version        # Python 3.13.5
python3 -m venv .venv && source .venv/bin/activate
```

Solo uso la biblioteca estándar (`random`, `json`, `uuid`, `argparse`, `datetime`, `threading`, `unittest`), así que `requirements.txt` solo lo documenta. Añadí un `.gitignore` con `.venv/`, `__pycache__/` y logs.

## 2. Diseño

Con números aleatorios independientes la humedad saltaría de 12 % a 40 % sin sentido. El diseño separa:

- **Estado latente** por parcela (`PlotState`): humedad, temperatura, pH, EC.
- **Sensores**: observan ese estado con ruido y pueden fallar.
- **Controlador de riego** por parcela: lee la humedad y decide.
- **Estación meteorológica** compartida: lluvia, radiación, temperatura.
- **Reloj virtual**: cada ciclo avanza `time_step` segundos simulados, así en segundos reales se simulan horas.

Orden de cada ciclo (`Simulator.step`): clima → avanzar estado físico con el caudal anterior → decidir riego → emitir eventos → lecturas de sensores y alertas.

## 3. Configuración (`config.py`)

Una `dataclass Config` con parámetros de ejecución, reglas y probabilidades, y `PlotConfig` con umbrales por parcela:

```python
PlotConfig("P003", "maíz", 5.0, irrigation_on_below=20.0, irrigation_off_above=30.0)
```

## 4. Generación de datos coherente

**Clima (`weather.py`)**: temperatura sinusoidal con ruido AR(1), radiación nula de noche:

```python
sun = math.sin(math.pi * (hour - 6) / 12)
radiation = max(0.0, 1050 * sun * cloud) if 6 <= hour <= 18 else 0.0
temp = 24 + self.heat_offset + 9 * math.sin(2 * math.pi * (hour - 9) / 24)
```

**Suelo (`sensors.py`)**: balance de agua por ciclo:

```python
loss_per_h = base + evaporation * sun + 0.02 * wind
self.moisture = clamp(self.moisture - loss_per_h * dt_min / 60 + irrigated + rain, 10, 45)
```

**Riego (`irrigation.py`)**: arranque si `humedad < umbral` y no llueve; paradas por objetivo, lluvia o seguridad de 120 min; el volumen acumulado usa el caudal del ciclo anterior para que `Δvolumen = caudal·Δt` sea exacto.

## 5. Anomalías (`anomalies.py`)

Cada anomalía tiene probabilidad configurable. Las alertas llevan un *enfriamiento* para no repetirse cada ciclo. Para `SENSOR_FAILURE` un sensor puede quedar en modo `faulty` (valores nulos, `device_status: ERROR`) o `absent` (no emite lectura).

## 6. Escritura JSONL (`data_writer.py`)

```python
open(path, "a", encoding="utf-8", buffering=1)          # append: no sobrescribe
fh.write(json.dumps(event, ensure_ascii=False, separators=(",", ":")) + "\n")
```

Cada evento es una única escritura completa de línea con `flush`, por lo que una parada brusca no deja líneas partidas. `event_id = uuid5(run_id, secuencia)`: el `run_id` es aleatorio por ejecución (únicos entre ejecuciones) mientras que todo lo demás depende de la semilla (reproducible).

## 7. CLI y parada controlada (`main.py`)

`argparse` para intervalo, duración, `--max-events`, `--continuous`, semilla, salida, etc. Las señales SIGINT/SIGTERM activan un `threading.Event`; el bucle termina el ciclo en curso, y el `finally` cierra los archivos.

## 8. Ejecución y comprobación

```console
$ python3 main.py --seed 2 --start 2026-10-30T06:00:00Z
Eventos generados: 1314 -> data/
  sensor_reading    805
  weather_reading   81
  irrigation_event  405
  alert             23
$ python3 validator.py data
OK: 1314 eventos, 0 problemas
```

Evolución real de la humedad de `SOIL-P003-01` (maíz, umbral de riego 20 %): baja hasta 19,9 % → salta el riego → 30,3 % → vuelve a descender durante la tarde:

```
06:00 24.3 | 07:40 22.7 | 09:20 19.9 | 11:00 30.3 | 12:40 28.0 | 14:20 26.1 | 16:00 24.0
```

Alerta real de riego fallido:

```json
{"timestamp":"2026-10-30T09:50:00Z","device_id":"IRR-P001-01","event_type":"alert","alert_code":"IRRIGATION_FAILURE","severity":"CRITICAL","measured_value":0.0,"threshold_value":5.0}
```

## 9. Pruebas

`python3 -m unittest discover -s tests -v` → **11 tests OK**. Incluyen forzar probabilidades al 100 % para comprobar que aparecen los cinco códigos de alerta, lanzar `main.py --continuous` y enviarle SIGINT para verificar que los archivos quedan válidos, y comprobar coherencia de volumen, válvula y caudal.

| Prueba solicitada | Test |
|---|---|
| Validación JSONL, campos, unicidad, tiempos, dispositivos | `test_volume_and_validation` |
| Comportamiento temporal | `test_daily_cycle`, `test_dry_soil_without_inputs_declines` |
| Riego y lluvia | `test_irrigation_and_rain_raise_moisture`, `test_irrigation_coherence` |
| Anomalías | `test_all_alert_types_when_forced` |
| Modo limitado / continuo | `test_limited_mode_max_events`, `test_graceful_stop_leaves_valid_files` |
| ≥ 1000 eventos | `test_volume_and_validation` |

## 10. Problemas que encontré

- Con `duration=300` y `interval=5` salían 982 eventos (< 1000): subí la duración por defecto a 400.
- Con la evaporación inicial (1,5 %/h) apenas se activaba el riego en 13 h simuladas: la subí a 2,5 %/h.
- Cambiar la probabilidad de fuga alteró la secuencia aleatoria (todo comparte un único `Random`), por lo que la semilla de la muestra dejó de ser la 42; usé la semilla 2, que genera los 5 tipos de alerta.

## 11. Git

Commits sugeridos: (1) estructura + config, (2) clima y suelo, (3) riego, (4) anomalías y writer, (5) CLI, (6) validador y tests, (7) README, tutorial y muestra de datos.
