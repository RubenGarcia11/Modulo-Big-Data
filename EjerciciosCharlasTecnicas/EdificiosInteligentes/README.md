# Edificio inteligente: SCADA + IoT + Big Data (demo local)

Simulador de un edificio de 3 zonas (Recepción, Oficinas, Aula) con las tres capas de la charla.
Solo necesita **Python 3.10 o superior**. No usa internet ni instala nada (solo biblioteca estándar).

| Capa | Dónde está en el código |
|---|---|
| IoT / sensores y actuadores | `edificio/modelo.py` (clase `Zona`: temperatura, CO2, ocupación, potencia) |
| Control (PLC) | `edificio/modelo.py` (`controlar`, reglas en `REGLAS`) |
| SCADA (supervisión, alarmas, panel) | `scada.py` + `web/index.html` |
| Almacenamiento | SQLite (`datos/scada.db`) y CSV (`datos/historico.csv`) |
| Big Data / analítica | `analitica.py` (calidad del dato, anomalías, modelo) |

## Comandos

```bash
python scada.py --velocidad 2        # panel en http://localhost:8000  (Ctrl+C para parar)
python analitica.py                  # informe sobre datos/historico.csv  (+ informe.html)
python analitica.py --db datos/scada.db   # lo mismo sobre lo que ha grabado el SCADA en vivo
python experimento.py --consigna 21  # simulación sin interfaz para comparar configuraciones
python generar_historico.py          # regenera datos/historico.csv (30 días con fallos inyectados)
```

En Windows, si `python` no funciona, usa `py`.

## Carpetas

- `datos/`: histórico de 30 días (`historico.csv`), informe de ejemplo ya generado (`informe_demo.html`).
- `ejercicio/`: práctica de 15 min (enunciado con tiempos, datos y solución con guía minuto a minuto para el profesor).

## Fallos que contiene el histórico (para comprobar el análisis)

| Fallo | Zona | Cuándo |
|---|---|---|
| Sensor de CO2 atascado en 612 ppm | Aula | 11/03, 09:00-19:00 |
| HVAC bloqueado en ON todo el fin de semana | Oficinas | 14-15/03 |
| HVAC bloqueado en ON de noche | Recepción | 22/03, 20:00-05:00 |
| Hueco de comunicación de 3 h | Aula | 17/03, 10:00-13:00 |
| 8 picos de temperatura (sensor defectuoso) | varias | aleatorios |
