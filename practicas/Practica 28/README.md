# Práctica 28 · Kafka y optimizaciones

Entrega: dos notebooks con la ejecución de los ejemplos de la clase 29.

| Fichero | Contenido |
| --- | --- |
| `kafka.ipynb` | Sesión 1: Structured Streaming con Apache Kafka (conceptos, fuente, offsets/checkpoint, ventanas y watermarks, sink, Event Hubs/Stream Analytics, pipeline completo) |
| `optimizaciones.ipynb` | Sesión 2: optimización de jobs PySpark (shuffles, particionado, salting, serialización, persistencia, pipeline antes/después) |
| `docker-compose.kafka.yml` | Broker Kafka 4.1.0 (KRaft) unido a la red del clúster Spark (Tutorial 2) |

## Entorno
- Clúster Spark 4.1.4 en Docker (Tutorial 2); notebooks ejecutados en el contenedor `jupyter`.
- Kafka: `docker compose -f docker-compose.kafka.yml up -d` y creación de los 8 topics con 3 particiones (Paso previo C).
- Los notebooks conservan las salidas de la ejecución real, sin errores.

## Notas
- El Paso previo D (Azure Event Hubs) no se ejecutó: se usó Kafka en Docker (`USAR_EVENT_HUBS = False` en entorno `docker`), sin credenciales en el repositorio.
- Dos correcciones sobre el texto de la clase: `IF NOT EXISTS{tabla}` → `IF NOT EXISTS {tabla}` (faltaba el espacio) y las celdas «Sintaxis» (plantillas) se dejan como markdown, no como código ejecutable.
