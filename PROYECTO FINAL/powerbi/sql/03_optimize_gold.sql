-- Compactación y ZORDER de las tablas Gold

-- TODO 5.5: Aplica OPTIMIZE y ZORDER BY sobre las 3 tablas Gold para compactar los ficheros Parquet generados por los 2 Workers
-- (1/3) Ventas: las consultas filtran sobre ciudad y categoría
OPTIMIZE iberian_logistics_db.gold_dm_sales_performance ZORDER BY (city, product_category);

-- (2/3) Logística: las consultas filtran por operador y ciudad
OPTIMIZE iberian_logistics_db.gold_dm_logistics_sla ZORDER BY (carrier, city);

-- (3/3) Cliente 360: se consulta por cliente y por segmento RFM
OPTIMIZE iberian_logistics_db.gold_dm_customer_360_rfm ZORDER BY (customer_id, rfm_tier);
