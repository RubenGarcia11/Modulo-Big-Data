ALTER VIEW mart_clientes.Cliente_360 AS
SELECT c.CustomerCode,
MAX(cur.FullName) AS Cliente,
MAX(cur.City) AS CiudadActual,
SUM(f.NetAmount) AS VentasTotales,
COUNT(DISTINCT f.OrderNumber) AS Pedidos
FROM gold.Fact_Sales f
JOIN gold.Dim_Customer c ON c.Customer_SK = f.Customer_SK
LEFT JOIN gold.Dim_Customer cur ON cur.CustomerCode = c.CustomerCode AND cur.RecIsCurrent = 1
GROUP BY c.CustomerCode;
GO
SELECT * FROM mart_clientes.Cliente_360 ORDER BY CustomerCode;