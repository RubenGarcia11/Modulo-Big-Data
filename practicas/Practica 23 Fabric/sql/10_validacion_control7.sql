SELECT SUM(NetAmount) AS VentasNetas, SUM(Quantity) AS Unidades,
       COUNT(DISTINCT OrderNumber) AS NumPedidos,
       SUM(DiscountAmount) / SUM(GrossAmount) AS PctDescuento
FROM gold.Fact_Sales;