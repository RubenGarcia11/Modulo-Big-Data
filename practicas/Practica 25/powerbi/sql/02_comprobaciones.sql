USE CATALOG databricks_techventas_pbi;

-- Filas por tabla
SELECT 'ventas_mensual_categoria' AS tabla, COUNT(*) AS filas FROM gold.ventas_mensual_categoria
UNION ALL SELECT 'kpi_segmento' AS tabla, COUNT(*) AS filas FROM gold.kpi_segmento
UNION ALL SELECT 'ranking_productos' AS tabla, COUNT(*) AS filas FROM gold.ranking_productos
UNION ALL SELECT 'ventas_canal' AS tabla, COUNT(*) AS filas FROM gold.ventas_canal;

-- Facturacion total
SELECT ROUND(SUM(facturacion_neta), 2) AS facturacion_total FROM gold.ventas_mensual_categoria;
