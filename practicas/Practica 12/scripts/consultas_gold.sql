USE DataWarehouse;
GO

-- 11.1 Indicadores principales
SELECT
    SUM(sales_amount)            AS ventas_totales,
    SUM(quantity)                AS unidades_vendidas,
    COUNT(DISTINCT order_number) AS pedidos,
    COUNT(DISTINCT customer_key) AS clientes_con_compras
FROM gold.fact_sales;

-- 11.2 Ventas por categoría
SELECT
    p.category,
    SUM(f.sales_amount) AS ventas,
    CAST(100.0 * SUM(f.sales_amount) / SUM(SUM(f.sales_amount)) OVER () AS DECIMAL(5,2)) AS pct_total
FROM gold.fact_sales f
JOIN gold.dim_products p ON f.product_key = p.product_key
GROUP BY p.category
ORDER BY ventas DESC;

-- 11.3 Ventas por país
SELECT
    c.country,
    COUNT(DISTINCT c.customer_key) AS clientes,
    SUM(f.sales_amount)            AS ventas
FROM gold.fact_sales f
JOIN gold.dim_customers c ON f.customer_key = c.customer_key
GROUP BY c.country
ORDER BY ventas DESC;

-- 11.4 Ventas por año
SELECT
    YEAR(order_date)  AS anio,
    SUM(sales_amount) AS ventas,
    COUNT(DISTINCT customer_key) AS clientes
FROM gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY YEAR(order_date)
ORDER BY anio;

-- 11.5 Top 5 productos
SELECT TOP 5
    p.product_name,
    p.subcategory,
    SUM(f.sales_amount) AS ventas
FROM gold.fact_sales f
JOIN gold.dim_products p ON f.product_key = p.product_key
GROUP BY p.product_name, p.subcategory
ORDER BY ventas DESC;

-- 11.6 Perfil de clientes
SELECT
    gender,
    marital_status,
    COUNT(*) AS clientes
FROM gold.dim_customers
GROUP BY gender, marital_status
ORDER BY gender, marital_status;

-- 11.7 Coherencia de importes (Finanzas)
SELECT COUNT(*) AS lineas_incoherentes
FROM gold.fact_sales
WHERE sales_amount IS NULL
   OR sales_amount <= 0
   OR sales_amount != quantity * price;
