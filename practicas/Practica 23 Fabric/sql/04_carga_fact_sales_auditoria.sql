INSERT INTO gold.Fact_Sales
SELECT ISNULL(dOrd.DateKey,-1), ISNULL(dShp.DateKey,-1),
       ISNULL(p.Product_SK,-1), ISNULL(c.Customer_SK,-1), ISNULL(t.Store_SK,-1),
       v.OrderNumber, v.OrderLine, CAST(v.Quantity AS int), CAST(v.UnitPrice AS decimal(10,2)),
       CAST(v.GrossAmount AS decimal(12,2)), CAST(v.DiscountAmount AS decimal(10,2)),
       CAST(v.NetAmount AS decimal(12,2)), SYSDATETIME()
FROM LH_Silver.dbo.ventas v
LEFT JOIN gold.Dim_Date dOrd ON dOrd.FullDate = v.OrderDate
LEFT JOIN gold.Dim_Date dShp ON dShp.FullDate = v.ShipDate
LEFT JOIN gold.Dim_Product p ON p.ProductCode = v.ProductCode
LEFT JOIN gold.Dim_Store t   ON t.StoreCode   = v.StoreCode
LEFT JOIN gold.Dim_Customer c ON c.CustomerCode = v.CustomerCode AND c.RecIsCurrent = 1;

SELECT SUM(CASE WHEN Product_SK  = -1 THEN 1 ELSE 0 END) AS ProductoDesconocido,
       SUM(CASE WHEN Customer_SK = -1 THEN 1 ELSE 0 END) AS ClienteDesconocido,
       SUM(CASE WHEN Store_SK    = -1 THEN 1 ELSE 0 END) AS TiendaDesconocida,
       SUM(CASE WHEN OrderDateKey = -1 THEN 1 ELSE 0 END) AS FechaDesconocida,
       COUNT(*) AS TotalFilas
FROM gold.Fact_Sales;