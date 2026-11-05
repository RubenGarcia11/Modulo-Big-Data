# 🚜 Smart Agriculture IoT Simulator

Simulador de dispositivos IoT para **AgroSmart Solutions** (Práctica 14). Genera eventos sintéticos y coherentes de cinco parcelas (sensores de suelo, estación meteorológica y riego) y los guarda en archivos JSON Lines locales.

📖 Tutorial paso a paso: [docs/tutorial.md](docs/tutorial.md)

## Requisitos e instalación

- Python ≥ 3.10. Solo biblioteca estándar (ver `requirements.txt`); no hay dependencias que instalar.

```bash
git clone <tu-repo> && cd smart-agriculture-iot-simulator
python3 -m venv .venv && source .venv/bin/activate   # opcional
```

## Ejecución

```bash
python3 main.py                                  # modo limitado por defecto (~1300 eventos, acelerado)
python3 main.py --seed 2 --start 2026-10-30T06:00:00Z   # escenario reproducible (el de la muestra de data/)
python3 main.py --max-events 2000 --output-dir out
python3 main.py --continuous --interval 5        # modo continuo, Ctrl+C para detener
python3 main.py --duration 300 --interval 5 --realtime   # tiempo real: 5 s reales entre ciclos
python3 main.py --no-anomalies                   # sin anomalías ni alertas
```

| Opción | Por defecto | Descripción |
|---|---|---|
| `--plots` | 5 | Nº de parcelas (1-5) |
| `--interval` | 5 | Segundos entre ciclos (reales, si `--realtime`/`--continuous`) |
| `--duration` | 400 | Modo limitado: ciclos = `duration/interval + 1` |
| `--max-events` | – | Modo limitado: parar tras N eventos (al terminar el ciclo en curso) |
| `--continuous` | no | Genera hasta SIGINT/SIGTERM; termina el ciclo en curso y cierra los archivos |
| `--realtime` | no | Duerme `interval` s entre ciclos. Sin él, el reloj es virtual y va a toda velocidad |
| `--seed` | 42 | Semilla (misma semilla ⇒ mismas lecturas; los `event_id` siempre cambian) |
| `--time-step` | 600 | Segundos **simulados** que avanza el reloj virtual en cada ciclo |
| `--start` | hora actual UTC | Inicio del reloj virtual (ISO 8601 UTC) |
| `--output-dir` | `data` | Carpeta de salida (los archivos se **amplían**, nunca se sobrescriben) |

> Con 600 s por ciclo, 81 ciclos cubren ~13 h simuladas: se ven el ciclo día/noche, los riegos y las alertas en una ejecución de segundos. Todos los parámetros de reglas y umbrales están en [config.py](config.py).

### Validación y pruebas

```bash
python3 validator.py data          # valida los JSONL de una carpeta
python3 -m unittest discover -s tests -v
```

## Estructura

```
├── main.py          # CLI, señales y parada controlada
├── config.py        # parcelas, umbrales, probabilidades, parámetros de ejecución
├── simulator.py     # reloj virtual, bucle de ciclos y construcción de eventos
├── weather.py       # estación meteorológica (ciclo diario, lluvia, viento)
├── sensors.py       # estado de parcela (humedad, T, pH, EC) y sensores de suelo
├── irrigation.py    # controlador de riego (umbrales, caudal, volumen, fugas, fallos)
├── anomalies.py     # alertas con enfriamiento y fallos de sensor
├── data_writer.py   # escritura JSONL en modo append
├── validator.py     # comprobaciones sobre los archivos generados
├── tests/           # pruebas unittest
├── data/            # muestra (seed 2): 1314 eventos
└── docs/            # tutorial.md y salida real de la ejecución
```

## Dispositivos

Por parcela: `SOIL-Pxxx-01` (20 cm), `SOIL-Pxxx-02` (40 cm), `IRR-Pxxx-01`; compartido: `WEATHER-001`. Parcelas: P001 tomates 2 ha, P002 lechugas 1,5 ha, P003 maíz 5 ha, P004 fresas 1 ha, P005 pimientos 2 ha.

## Esquemas de eventos

Todos incluyen `event_id` (UUID v5 derivado de un `run_id` aleatorio por ejecución ⇒ único entre ejecuciones), `timestamp` (UTC ISO 8601), `device_id`, `event_type`, `farm_id`.

| `event_type` | Archivo | Campos propios |
|---|---|---|
| `sensor_reading` | `sensor_readings.jsonl` | `plot_id`, `crop`, `sensor_depth_cm`, `measurements{soil_moisture_pct, soil_temperature_c, soil_ph, soil_ec_ds_m}`, `battery_pct`, `device_status` |
| `weather_reading` | `weather_readings.jsonl` | `measurements{air_temperature_c, air_humidity_pct, solar_radiation_w_m2, rainfall_mm, wind_speed_ms}`, `battery_pct`, `device_status` (sin `plot_id`) |
| `irrigation_event` | `irrigation_events.jsonl` | `plot_id`, `irrigation_status` ON/OFF, `valve_status` OPEN/CLOSED, `water_flow_l_min`, `water_pressure_bar`, `water_volume_l` (acumulado), `reason`, `battery_pct`, `device_status` |
| `alert` | `alerts.jsonl` | `plot_id` (si aplica), `alert_code`, `severity`, `measured_value`, `threshold_value`, `message` |

`device_status`: `OK`, `LOW_BATTERY` (<15 %) o `ERROR` (sensor averiado). `reason` de riego: `LOW_SOIL_MOISTURE`, `TARGET_MOISTURE_REACHED`, `RAIN_DETECTED`, `MAX_DURATION_SAFETY`, `FAILURE_SHUTDOWN`, `PERIODIC_TELEMETRY`.

```json
{"event_id":"93b1094d-…","timestamp":"2026-10-30T09:50:00Z","device_id":"IRR-P001-01","event_type":"alert","farm_id":"FARM001","plot_id":"P001","alert_code":"IRRIGATION_FAILURE","severity":"CRITICAL","measured_value":0.0,"threshold_value":5.0,"message":"Riego activado sin caudal suficiente"}
```

## Reglas de simulación (todas configurables en `config.py`)

Cada ciclo avanza el reloj virtual `time_step` segundos y se actualiza un **estado por parcela**; los sensores solo lo observan con ruido.

1. **Ciclo diario**: temperatura del aire sinusoidal (mín. ~03 h, máx. ~15 h) con ruido autocorrelado; radiación = 0 de noche y sinusoidal entre las 6 y las 18 h (máx. 1100 W/m²), atenuada por nubosidad y lluvia.
2. **Secado**: `humedad −= (0,25 + 2,5·radiación/1100 + 0,02·viento) %/h`.
3. **Lluvia**: cadena de Markov (inicio 3 %, persistencia 60 %); cada mm suma 0,9 % de humedad.
4. **Riego**: se activa si `humedad < irrigation_on_below` de la parcela (y no llueve); se detiene al superar `irrigation_off_above`, con lluvia ≥ 1 mm o tras 120 min (seguridad). Caudal nominal `15·ha + 5` l/min; aporta 0,15 %/min a caudal nominal ⇒ la humedad sube de forma progresiva.
5. **Coherencia**: `water_volume_l(t+1) = water_volume_l(t) + caudal(t)·Δt`; `ON ⇒ OPEN`; caudal 0 con válvula cerrada salvo fuga simulada.
6. **Suelo**: la temperatura sigue (con retraso) a la del aire; la EC sube al secarse y baja al regar/llover; el pH deriva muy lentamente.

### Anomalías (`--no-anomalies` las desactiva, incluidas las alertas)

| Código | Cómo se produce |
|---|---|
| `LOW_SOIL_MOISTURE` | Lectura < umbral de riego de la parcela |
| `HIGH_TEMPERATURE` | Aire > 33 °C (cada jornada tiene un sobrecalentamiento aleatorio de 0-5 °C) |
| `IRRIGATION_FAILURE` | 15 % de los arranques de riego: ON sin caudal (<5 l/min); se alerta, se cierra el riego y se bloquea 3 ciclos |
| `WATER_LEAK` | Prob. 1 % por ciclo con riego OFF: caudal 4-12 l/min con válvula cerrada durante 2-4 ciclos |
| `SENSOR_FAILURE` | Prob. 0,4 % por sensor y ciclo, durante 2-5 ciclos: lecturas nulas/absurdas (`ERROR`) o ausencia de lectura |

Las alertas repetidas del mismo dispositivo se silencian durante 6 ciclos.

## Pruebas realizadas

Las 11 pruebas de `tests/` cubren: JSONL válido, campos obligatorios, unicidad de `event_id`, timestamps UTC, dispositivos válidos, ciclo diario, secado, efecto de riego y lluvia, coherencia caudal/volumen/válvula, las cinco alertas, modo limitado, parada controlada con SIGINT, ≥ 1000 eventos y no sobrescritura. Resultado de la ejecución de referencia en [docs/salida_ejecucion.txt](docs/salida_ejecucion.txt).
