CREATE VIEW mart_ventas.Ventas_Mensuales_Categoria AS
SELECT d.YearMonth, p.Category, s.Channel,
SUM(f.NetAmount) AS VentasNetas, SUM(f.Quantity) AS Unidades,
COUNT(DISTINCT f.OrderNumber) AS Pedidos
FROM gold.Fact_Sales f
JOIN gold.Dim_Date d ON d.DateKey = f.OrderDateKey
JOIN gold.Dim_Product p ON p.Product_SK = f.Product_SK
JOIN gold.Dim_Store s ON s.Store_SK = f.Store_SK
GROUP BY d.YearMonth, p.Category, s.Channel;
GO
CREATE VIEW mart_logistica.Tiempos_Envio AS
SELECT s.StoreName, s.Region, d.YearMonth,
AVG(CAST(DATEDIFF(day, d.FullDate, ds.FullDate) AS decimal(6,2))) AS DiasMediosEnvio,
COUNT(*) AS Lineas
FROM gold.Fact_Sales f
JOIN gold.Dim_Date d ON d.DateKey = f.OrderDateKey
JOIN gold.Dim_Date ds ON ds.DateKey = f.ShipDateKey
JOIN gold.Dim_Store s ON s.Store_SK = f.Store_SK
GROUP BY s.StoreName, s.Region, d.YearMonth;
GO
CREATE VIEW mart_clientes.Cliente_360 AS
SELECT c.CustomerCode,
MAX(CASE WHEN c.RecIsCurrent = 1 THEN c.FullName END) AS Cliente,
MAX(CASE WHEN c.RecIsCurrent = 1 THEN c.City END) AS CiudadActual,
SUM(f.NetAmount) AS VentasTotales,
COUNT(DISTINCT f.OrderNumber) AS Pedidos
FROM gold.Fact_Sales f
JOIN gold.Dim_Customer c ON c.Customer_SK = f.Customer_SK
GROUP BY c.CustomerCode;
GO
