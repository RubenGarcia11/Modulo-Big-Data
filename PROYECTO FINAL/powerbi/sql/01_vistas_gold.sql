-- Definición en Spark SQL de los 3 datamarts Gold, a partir de las tablas Silver.
-- Equivale a la lógica PySpark del Ejercicio 4 del notebook. Se crean como vistas (v_*)
-- para no sobrescribir las tablas Delta gold_dm_*.

CREATE OR REPLACE VIEW iberian_logistics_db.v_dm_sales_performance AS
SELECT
  date_format(o.order_date, 'yyyy-MM')     AS year_month,
  c.city,
  c.segment,
  o.product_category,
  COUNT(DISTINCT o.order_id)               AS total_orders,
  SUM(o.quantity)                          AS total_units_sold,
  ROUND(SUM(o.gross_amount), 2)            AS total_gross_revenue,
  ROUND(SUM(o.total_order_value), 2)       AS total_billed_amount,
  ROUND(AVG(o.total_order_value), 2)       AS avg_order_ticket
FROM iberian_logistics_db.silver_orders_shipments o
JOIN iberian_logistics_db.silver_customers c ON o.customer_id = c.customer_id
WHERE o.delivery_status <> 'CANCELLED'
GROUP BY date_format(o.order_date, 'yyyy-MM'), c.city, c.segment, o.product_category;

CREATE OR REPLACE VIEW iberian_logistics_db.v_dm_logistics_sla AS
SELECT
  o.carrier,
  c.city,
  o.delivery_status,
  COUNT(o.order_id)                                    AS total_shipments,
  ROUND(AVG(o.promised_delivery_days), 2)              AS avg_promised_days,
  ROUND(AVG(o.actual_delivery_days), 2)                AS avg_actual_days,
  ROUND(AVG(o.delay_days), 2)                          AS avg_delay_days,
  ROUND(AVG(CAST(o.is_on_time AS INT)) * 100, 2)       AS sla_on_time_pct,
  ROUND(AVG(o.shipping_cost), 2)                       AS avg_shipping_cost
FROM iberian_logistics_db.silver_orders_shipments o
JOIN iberian_logistics_db.silver_customers c ON o.customer_id = c.customer_id
GROUP BY o.carrier, c.city, o.delivery_status;

CREATE OR REPLACE VIEW iberian_logistics_db.v_dm_customer_360_rfm AS
WITH pedidos AS (
  SELECT o.*, c.full_name, c.city, c.segment, c.age
  FROM iberian_logistics_db.silver_orders_shipments o
  JOIN iberian_logistics_db.silver_customers c ON o.customer_id = c.customer_id
  WHERE o.delivery_status <> 'CANCELLED'
),
referencia AS (SELECT MAX(order_date) AS fecha_ref FROM pedidos),
cliente AS (
  SELECT
    customer_id, full_name, city, segment, age,
    COUNT(DISTINCT order_id)                        AS frequency_orders,
    ROUND(SUM(total_order_value), 2)                AS monetary_ltv,
    ROUND(AVG(total_order_value), 2)                AS avg_ticket,
    MAX(order_date)                                 AS last_order_date,
    ROUND(AVG(CAST(is_on_time AS INT)) * 100, 2)    AS customer_on_time_experience_pct
  FROM pedidos
  GROUP BY customer_id, full_name, city, segment, age
),
recencia AS (
  SELECT cliente.*, datediff(referencia.fecha_ref, cliente.last_order_date) AS recency_days
  FROM cliente CROSS JOIN referencia
)
SELECT
  customer_id, full_name, city, segment, age, frequency_orders, monetary_ltv, avg_ticket,
  last_order_date, recency_days, customer_on_time_experience_pct,
  CASE
    WHEN frequency_orders >= 5 AND monetary_ltv >= 6000 AND recency_days <= 60 THEN 'Champion'
    WHEN recency_days > 90 THEN 'At Risk / Churn'
    WHEN frequency_orders >= 3 AND monetary_ltv >= 4000 THEN 'Loyal High-Value'
    ELSE 'Regular'
  END AS rfm_tier
FROM recencia;
