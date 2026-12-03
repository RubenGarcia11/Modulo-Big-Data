# Informe Ejecutivo — Arquitectura Medallion Polyglot (PySpark + Scala)

**Empresa:** Iberian Cloud Logistics & E-Commerce S.L.  
**Alumno:** Rubén García  
**Entregables:** `Caso_Practico_Medallion_Polyglot_v3.ipynb`, `Dashboard_Iberian_Logistics.pbix` y este informe

## 1. Resumen

Pipeline sobre **Delta Lake** que convierte dos JSON con problemas de calidad en tres datamarts para Power BI.

- **Calidad:** se descarta el **28,6 %** de los pedidos de origen.
- **Ventas:** la combinación que más factura es **Bilbao – Moda (33 259 €)**.
- **Logística:** **TransNorte** es el peor operador (**57,3 %** de entregas a tiempo).
- **Clientes:** los *Champion* generan el **37 %** del valor; los clientes en riesgo acumulan **107 495 €**.

## 2. Entorno y paralelismo

Spark 4.1.4 (Scala 2.13.17, Java 17, Python 3.10), Delta Lake 4.1.0 y metastore Hive, desplegado con Docker: 1 master, **3 workers** (2 núcleos y 2 GB cada uno; el enunciado pide 2) y 1 driver (JupyterLab).

Respecto a la plantilla de Azure Databricks, se sustituyen `dbutils`, `display` y las rutas `dbfs:/` (por `/opt/datos/`); las transformaciones no cambian.

### Evidencia 1 — Spark UI

![Spark UI, pestaña Executors: driver y 3 executors activos](evidencias/evidencia1_spark_ui_executors.jpg)

![Spark Master: 3 workers vivos y 6 núcleos](evidencias/evidencia1b_spark_master_workers.jpg)

Hay un driver y **3 executors activos** (1 núcleo cada uno), por lo que `sc.defaultParallelism` devolvió **3**. Las 8 particiones de prueba (1250 registros cada una) se reparten entre los tres nodos: 3, 3 y 2.

## 3. Arquitectura Medallion

| Capa | Lenguaje | Qué hace |
|---|---|---|
| Bronze | PySpark | Ingesta de los JSON con columnas de auditoría, `repartition(4)` y escritura en Delta |
| Silver | Scala `Dataset[T]` | Limpieza tipada (`SilverRules`) e integridad referencial con `joinWith` |
| Gold | PySpark | Tres datamarts, compactados con `OPTIMIZE … ZORDER BY` |

## 4. Calidad de datos: de Bronze a Silver

| Problema en Bronze | Clientes | Pedidos |
|---|---|---|
| `customer_id` nulo | 5 | 52 |
| `order_id` nulo | — | 0 |
| Edad fuera de [18, 100] | 18 | — |
| Email sin `@` | 12 | — |
| Segmento nulo | 19 | — |
| `quantity <= 0` | — | 53 |
| `unit_price <= 0` | — | 42 |
| `actual_delivery_days` nulo | — | 26 |
| Duplicados (clave no nula) | 12 | 53 |

| Tabla | Bronze | Silver | Descartadas |
|---|---|---|---|
| Clientes | 167 | **134** | 33 |
| Pedidos | 853 | **609** | 244 (**28,6 %**) |

Reglas aplicadas:

- **Se descartan:** duplicados, claves nulas o vacías, edades fuera de rango, cantidades o precios no positivos y pedidos de clientes sin registro válido.
- **Se corrigen:** segmento a `VIP`, `BASICO` o `ESTANDAR` (nulo o desconocido: `ESTANDAR`); email sin `@` a `null`; estado de entrega normalizado; días reales nulos igualados a los prometidos.
- **Se calculan:** `gross_amount`, `total_order_value` (con envío), `delay_days` e `is_on_time` (`delay_days ≤ 0`).

## 5. Capa Gold

| Datamart (`gold_dm_…`) | Filas | Granularidad | `ZORDER BY` |
|---|---|---|---|
| `sales_performance` | 361 | mes × ciudad × segmento × categoría (sin cancelados) | `city, product_category` |
| `logistics_sla` | 110 | operador × ciudad × estado | `carrier, city` |
| `customer_360_rfm` | 129 | cliente (sin cancelados) | `customer_id, rfm_tier` |

**Niveles RFM** (criterio propio; se aplica la primera regla que se cumple):

1. **Champion:** ≥ 5 pedidos, LTV ≥ 6000 € y recencia ≤ 60 días.
2. **At Risk / Churn:** más de 90 días sin comprar.
3. **Loyal High-Value:** ≥ 3 pedidos y LTV ≥ 4000 €.
4. **Regular:** resto.

La recencia se mide desde el último pedido del conjunto (**2026-10-08**) para que el resultado sea reproducible.

## 6. Preguntas de dirección

### P1. Top 5 ciudad + categoría por facturación

| Ciudad | Categoría | Pedidos | Facturación (€) | Ticket medio (€) |
|---|---|---|---|---|
| Bilbao | Moda | 22 | 33 259,08 | 1 511,78 |
| Zaragoza | Electrónica | 18 | 33 002,19 | 1 833,46 |
| Barcelona | Electrónica | 17 | 32 312,99 | 1 900,76 |
| Bilbao | Alimentación | 19 | 31 508,37 | 1 658,34 |
| Bilbao | Deportes | 20 | 27 769,53 | 1 388,48 |

### P2. Operador con peor SLA en envíos entregados

| Operador | Envíos | A tiempo (%) | Retraso medio (días) |
|---|---|---|---|
| **TransNorte** | 82 | **57,32** | 0,93 |
| RápidoSur | 62 | 62,90 | 0,39 |
| EcoLogix | 56 | 64,29 | 0,84 |
| ExpressIberia | 59 | 66,10 | 0,68 |

**TransNorte** es el peor y el que más envíos gestiona. Las métricas se ponderan por número de envíos.

### P3. Clientes y LTV por nivel RFM

| Nivel | Clientes | LTV acumulado (€) | % del LTV |
|---|---|---|---|
| Champion | 26 | 235 835,41 | 37,00 |
| Loyal High-Value | 27 | 183 771,88 | 28,83 |
| Regular | 41 | 110 284,84 | 17,30 |
| At Risk / Churn | 35 | 107 494,77 | 16,86 |

### P4. Pedidos descartados entre Bronze y Silver

**244 de 853**, el **28,6 %**.

## 7. Cuadro de mando en Power BI

| Página | Contenido principal |
|---|---|
| Comercial / Ventas | Facturación, pedidos y ticket medio por ciudad, categoría y mes |
| Operaciones / SLA | Entregas a tiempo y retraso por operador y ciudad |
| Fidelización / RFM | Clientes y LTV por nivel; frecuencia frente a LTV |

Las medidas DAX de SLA y retraso se ponderan por número de envíos, por lo que coinciden con P2.

## 8. Recomendaciones

1. **Calidad en origen:** validar claves, cantidades y precios al capturar los datos.
2. **TransNorte:** renegociar el SLA o derivar envíos a ExpressIberia y EcoLogix.
3. **Retención:** campaña para los 35 clientes *At Risk / Churn*.
4. **Ventas:** potenciar Electrónica en Barcelona y Zaragoza (tickets más altos) y la oferta en Bilbao.
5. **Fidelización:** cuidar a los *Champion* (20 % de los clientes, 37 % del valor).
