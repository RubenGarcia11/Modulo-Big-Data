-- Respuestas a las 4 preguntas de dirección (Ejercicio 5)

-- TODO 5.1 (PREGUNTA 1): ¿Cuáles son las 5 combinaciones de Ciudad + Categoría de Producto con mayor facturación total y cuál es su ticket medio?
-- Ticket medio ponderado = facturación total / nº de pedidos (no la media de medias)
SELECT
  city,
  product_category,
  SUM(total_orders)                                        AS total_orders,
  ROUND(SUM(total_billed_amount), 2)                       AS facturacion_total,
  ROUND(SUM(total_billed_amount) / SUM(total_orders), 2)   AS ticket_medio
FROM iberian_logistics_db.gold_dm_sales_performance
GROUP BY city, product_category
ORDER BY facturacion_total DESC
LIMIT 5;

-- TODO 5.2 (PREGUNTA 2): ¿Qué operador logístico (carrier) tiene el peor % de SLA On-Time en envíos DELIVERED y cuál es su retraso medio?
-- Las métricas se ponderan por nº de envíos; la primera fila es el peor operador.
SELECT
  carrier,
  SUM(total_shipments)                                                         AS envios_delivered,
  ROUND(SUM(sla_on_time_pct * total_shipments) / SUM(total_shipments), 2)      AS sla_on_time_pct,
  ROUND(SUM(avg_delay_days  * total_shipments) / SUM(total_shipments), 2)      AS retraso_medio_dias
FROM iberian_logistics_db.gold_dm_logistics_sla
WHERE delivery_status = 'DELIVERED'
GROUP BY carrier
ORDER BY sla_on_time_pct ASC, retraso_medio_dias DESC;

-- TODO 5.3 (PREGUNTA 3): ¿Cuántos clientes hay en cada segmento rfm_tier (especialmente At Risk / Churn y Champion) y qué LTV acumulado representan?
SELECT
  rfm_tier,
  COUNT(*)                                                                  AS num_clientes,
  ROUND(SUM(monetary_ltv), 2)                                               AS ltv_acumulado,
  ROUND(100 * SUM(monetary_ltv) / SUM(SUM(monetary_ltv)) OVER (), 2)        AS pct_del_ltv_total
FROM iberian_logistics_db.gold_dm_customer_360_rfm
GROUP BY rfm_tier
ORDER BY ltv_acumulado DESC;

-- TODO 5.4 (PREGUNTA 4): ¿Qué porcentaje de pedidos de Bronze fueron descartados al pasar a Silver?
SELECT
  b.filas_bronze,
  s.filas_silver,
  b.filas_bronze - s.filas_silver                                          AS filas_descartadas,
  ROUND(100 * (b.filas_bronze - s.filas_silver) / b.filas_bronze, 2)       AS pct_descartado
FROM (SELECT COUNT(*) AS filas_bronze FROM iberian_logistics_db.bronze_orders_shipments) b
CROSS JOIN (SELECT COUNT(*) AS filas_silver FROM iberian_logistics_db.silver_orders_shipments) s;
