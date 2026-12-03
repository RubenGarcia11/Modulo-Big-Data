# Práctica 29 · PySpark: refuerzo clases 27-29

`practica_29.ipynb` resuelve las 25 preguntas y conserva las salidas de la ejecución real, que coinciden con las salidas esperadas del enunciado.

## Entorno
- Clúster Spark 4.1.4 en Docker (Tutorial 2); notebook ejecutado en el contenedor `jupyter`.
- Kafka en Docker (`kafka:9092`) con los topics `envios`, `telemetria`, `pagos`, `maquinas` y `alertas` (3 particiones).
- No se usó Azure Event Hubs.

## Notas
- Corrección sobre el enunciado: `IF EXISTS{...}` → `IF EXISTS {...}` (faltaba el espacio).
