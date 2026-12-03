# Informe Ejecutivo — Arquitectura Medallion Polyglot (PySpark + Scala)

**Empresa:** Iberian Cloud Logistics & E-Commerce S.L.  
**Alumno:** Rubén García  
**Entregables:** `Caso_Practico_Medallion_Polyglot_v3.ipynb` (notebook ejecutado), `Dashboard_Iberian_Logistics.pbix` (cuadro de mando) y este informe

---

## 1. Resumen ejecutivo

Se ha construido un pipeline de datos extremo a extremo sobre **Delta Lake** que transforma dos ficheros JSON con graves problemas de calidad (167 clientes y 853 pedidos brutos) en tres datamarts listos para análisis. El proceso combina **PySpark** (ingesta y capa de consumo) y **Scala con `Dataset[T]` tipados** (limpieza), y se ejecuta de forma distribuida en un clúster Spark de 3 workers.

Hallazgos principales para dirección:

- **Calidad de datos:** el **28,6 %** de los pedidos de origen (244 de 853) no es utilizable: duplicados, claves nulas, cantidades o precios no positivos y pedidos de clientes inexistentes.
- **Ventas:** Bilbao concentra tres de las cinco combinaciones ciudad + categoría con más facturación; la mayor es **Bilbao – Moda (33 259 €)**.
- **Logística:** **TransNorte** es el peor operador, con solo un **57,3 %** de entregas a tiempo y 0,93 días de retraso medio.
- **Clientes:** 26 clientes *Champion* generan el **37 %** del valor acumulado, mientras que 35 clientes *At Risk / Churn* acumulan **107 495 €** (16,9 %) y están en riesgo de fuga.

## 2. Entorno de ejecución y paralelismo

| Elemento | Valor |
|---|---|
| Spark | 4.1.4 (Scala 2.13.17, Java 17, Python 3.10) |
| Delta Lake | 4.1.0 |
| Topología | 1 master + **3 workers** (2 núcleos y 2 GB cada uno) + 1 driver (JupyterLab) |
| Metastore | Hive; base de datos `iberian_logistics_db` |
| Almacenamiento compartido | volumen `/opt/datos`, visible desde todos los nodos |

El notebook se ha ejecutado en un clúster Spark desplegado con Docker. En comparación con la plantilla de Azure Databricks, se han sustituido `dbutils` y `display` por equivalentes y las rutas `dbfs:/` por `/opt/datos/`; la lógica de las transformaciones es la misma. El clúster dispone de 3 workers en lugar de los 2 que indica el enunciado.

### Evidencia 1 — Spark UI

![Spark UI, pestaña Executors: driver y 3 executors activos](evidencias/evidencia1_spark_ui_executors.jpg)

La pestaña *Executors* muestra el **driver** (`jupyter`) y los **3 executors activos**, uno por worker, con 1 núcleo cada uno. `sc.defaultParallelism` devolvió **3**, igual al total de núcleos de los executors de la aplicación.

![Spark Master: 3 workers vivos y 6 núcleos](evidencias/evidencia1b_spark_master_workers.jpg)

Reparto de las 8 particiones de un RDD de prueba (10 000 registros) entre los workers:

| Partición | Worker | Registros |
|---|---|---|
| 0, 3, 6 | spark-worker-1 | 1250 cada una |
| 1, 4, 7 | spark-worker-2 | 1250 cada una |
| 2, 5 | spark-worker-3 | 1250 cada una |

Spark reparte las particiones de forma equilibrada entre los tres nodos, lo que confirma un procesamiento realmente distribuido.

## 3. Arquitectura Medallion

```
JSON en landing  →  BRONZE (PySpark)  →  SILVER (Scala Dataset[T])  →  GOLD (PySpark)  →  Power BI
167 + 853 filas     copia fiel + auditoría   limpieza tipada + integridad   3 datamarts Delta
```

| Capa | Lenguaje | Qué hace |
|---|---|---|
| Bronze | PySpark | Lee los JSON, añade `_ingestion_timestamp` y `_source_file`, aplica `repartition(4)` y guarda en Delta |
| Silver | Scala | Objeto serializable `SilverRules`; encadena `filter` → `dropDuplicates` → `map` y valida la integridad referencial con `joinWith` |
| Gold | PySpark | Crea 3 datamarts y los compacta con `OPTIMIZE … ZORDER BY` |

## 4. Auditoría de calidad en Bronze

**`bronze_customers` — 167 filas**

| Problema | Filas |
|---|---|
| `customer_id` nulo | 5 |
| Edad fuera de [18, 100] | 18 |
| Email sin `@` | 12 |
| Segmento nulo | 19 |
| Duplicados (clave no nula) | 12 |

**`bronze_orders_shipments` — 853 filas**

| Problema | Filas |
|---|---|
| `order_id` nulo | 0 |
| `customer_id` nulo | 52 |
| `quantity <= 0` | 53 |
| `unit_price <= 0` | 42 |
| `actual_delivery_days` nulo (se imputa) | 26 |
| Duplicados (clave no nula) | 53 |

## 5. Limpieza: de Bronze a Silver

| Tabla | Bronze | Silver | Descartadas |
|---|---|---|---|
| Clientes | 167 | **134** | 33 |
| Pedidos | 853 | **609** | 244 (**28,6 %**) |

Reglas aplicadas:

- **Cliente válido:** `customer_id` no nulo ni vacío y edad entre 18 y 100.
- **Segmento:** se normaliza (sin tildes, en mayúsculas) a `VIP`, `BASICO` o `ESTANDAR`; un valor nulo o desconocido pasa a `ESTANDAR`.
- **Email sin `@`:** el cliente se conserva y el email se guarda como `null`, para no perder sus pedidos por un dato de contacto.
- **Pedido válido:** `order_id` y `customer_id` no nulos, `quantity > 0` y `unit_price > 0`.
- **Estado de entrega:** se normaliza (`"delivered "` → `DELIVERED`).
- **Imputación:** si `actual_delivery_days` es nulo, se asume el valor de `promised_delivery_days`.
- **Métricas calculadas:** `gross_amount = quantity × unit_price`; `total_order_value = gross_amount + shipping_cost`; `delay_days = actual − promised`; `is_on_time = delay_days ≤ 0`.
- **Integridad referencial:** `joinWith` interno contra `silver_customers`; se eliminan los pedidos huérfanos.

## 6. Capa Gold: los tres datamarts

| Datamart | Filas | Granularidad |
|---|---|---|
| `gold_dm_sales_performance` | 361 | mes × ciudad × segmento × categoría (sin pedidos `CANCELLED`) |
| `gold_dm_logistics_sla` | 110 | operador × ciudad × estado de entrega |
| `gold_dm_customer_360_rfm` | 129 | un cliente por fila (sin pedidos `CANCELLED`) |

**Segmentación RFM** (`rfm_tier`; se aplica la primera regla que se cumple):

| Nivel | Regla |
|---|---|
| Champion | ≥ 5 pedidos, LTV ≥ 6000 € y recencia ≤ 60 días |
| At Risk / Churn | más de 90 días sin comprar |
| Loyal High-Value | ≥ 3 pedidos y LTV ≥ 4000 € |
| Regular | resto |

La recencia se calcula respecto a la fecha del último pedido del conjunto de datos (**2026-10-08**) en lugar de `current_date()`, para que el resultado sea reproducible. Los umbrales de cada nivel son un criterio propio, ya que el enunciado no los fija.

## 7. Respuestas a las preguntas de dirección

### P1. ¿Qué 5 combinaciones ciudad + categoría facturan más y con qué ticket medio?

| Ciudad | Categoría | Pedidos | Facturación (€) | Ticket medio (€) |
|---|---|---|---|---|
| Bilbao | Moda | 22 | 33 259,08 | 1 511,78 |
| Zaragoza | Electrónica | 18 | 33 002,19 | 1 833,46 |
| Barcelona | Electrónica | 17 | 32 312,99 | 1 900,76 |
| Bilbao | Alimentación | 19 | 31 508,37 | 1 658,34 |
| Bilbao | Deportes | 20 | 27 769,53 | 1 388,48 |

Bilbao aparece tres veces en el top 5. Electrónica obtiene los tickets más altos (1 833 € y 1 901 €). El ticket medio es la facturación dividida entre el número de pedidos.

### P2. ¿Qué operador tiene el peor % de SLA a tiempo en envíos entregados?

| Operador | Envíos | A tiempo (%) | Retraso medio (días) |
|---|---|---|---|
| **TransNorte** | 82 | **57,32** | 0,93 |
| RápidoSur | 62 | 62,90 | 0,39 |
| EcoLogix | 56 | 64,29 | 0,84 |
| ExpressIberia | 59 | 66,10 | 0,68 |

**TransNorte** es el peor operador y, además, el que gestiona más envíos. Ninguno supera el 70 % de cumplimiento. Los porcentajes y retrasos se ponderan por número de envíos.

### P3. ¿Cuántos clientes hay en cada nivel RFM y qué LTV acumulan?

| Nivel | Clientes | LTV acumulado (€) | % del LTV |
|---|---|---|---|
| Champion | 26 | 235 835,41 | 37,00 |
| Loyal High-Value | 27 | 183 771,88 | 28,83 |
| Regular | 41 | 110 284,84 | 17,30 |
| At Risk / Churn | 35 | 107 494,77 | 16,86 |

El 20 % de los clientes (Champion) genera el 37 % del valor. Los 35 clientes en riesgo de fuga representan 107 495 € de valor acumulado.

### P4. ¿Qué porcentaje de pedidos de Bronze se descartó al pasar a Silver?

De **853** pedidos en Bronze quedan **609** en Silver: se descartan **244**, es decir, el **28,6 %**.

## 8. Optimización de las tablas Gold

Se ejecutó `OPTIMIZE … ZORDER BY` sobre las tres tablas, que quedaron compactadas en un único fichero:

| Tabla | `ZORDER BY` |
|---|---|
| `gold_dm_sales_performance` | `city, product_category` |
| `gold_dm_logistics_sla` | `carrier, city` |
| `gold_dm_customer_360_rfm` | `customer_id, rfm_tier` |

## 9. Cuadro de mando en Power BI

El cuadro de mando (`Dashboard_Iberian_Logistics.pbix`) importa las tres tablas Gold y se organiza en tres páginas:

| Página | Tabla de origen | Contenido |
|---|---|---|
| Comercial / Ventas | `gold_dm_sales_performance` | Tarjetas de facturación total, pedidos y ticket medio; facturación por ciudad y por categoría; evolución mensual; filtro por segmento |
| Operaciones / SLA logístico | `gold_dm_logistics_sla` | Tarjetas de SLA a tiempo, retraso medio y envíos; % a tiempo por operador; retraso por ciudad; tabla de detalle por operador; filtro por estado de entrega |
| Fidelización / RFM | `gold_dm_customer_360_rfm` | Tarjetas de clientes, LTV total y clientes en riesgo; distribución de clientes y de LTV por nivel RFM; dispersión frecuencia frente a LTV; tabla de clientes; filtro por nivel RFM |

El modelo define medidas DAX propias. En particular, el SLA agregado y el retraso medio se **ponderan por número de envíos** (`SUMX` entre `total_shipments`), de modo que las cifras coinciden con la respuesta a P2 y no son una media de medias.

## 10. Conclusiones y recomendaciones

1. **Mejorar la calidad en origen.** Más de una cuarta parte de los pedidos no es utilizable; conviene validar claves, cantidades y precios en el punto de captura.
2. **Actuar sobre TransNorte.** Es el operador con peor cumplimiento y mayor volumen; procede renegociar el SLA o redistribuir envíos hacia ExpressIberia y EcoLogix.
3. **Campaña de retención.** Los 35 clientes *At Risk / Churn* acumulan casi 107 500 € de valor y llevan más de 90 días sin comprar.
4. **Potenciar los segmentos rentables.** Electrónica en Barcelona y Zaragoza combina facturación alta con los tickets más elevados; Bilbao destaca en Moda, Alimentación y Deportes.
5. **Fidelizar a los *Champion*.** Son el 20 % de la base y generan el 37 % del valor.
