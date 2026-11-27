-- ============================================================
-- 4.3  SP: cargar Fact_Sales (incremental por línea de pedido)
-- ============================================================
CREATE PROCEDURE gold.sp_Load_Fact_Sales AS
BEGIN
    INSERT INTO gold.Fact_Sales
    SELECT
        ISNULL(dOrd.DateKey, -1), ISNULL(dShp.DateKey, -1),
        ISNULL(p.Product_SK, -1), ISNULL(c.Customer_SK, -1), ISNULL(t.Store_SK, -1),
        v.OrderNumber, v.OrderLine,
        CAST(v.Quantity AS int), CAST(v.UnitPrice AS decimal(10,2)),
        CAST(v.GrossAmount AS decimal(12,2)), CAST(v.DiscountAmount AS decimal(10,2)),
        CAST(v.NetAmount AS decimal(12,2)), SYSDATETIME()
    FROM LH_Silver.dbo.ventas AS v
    LEFT JOIN gold.Dim_Date     AS dOrd ON dOrd.FullDate = v.OrderDate
    LEFT JOIN gold.Dim_Date     AS dShp ON dShp.FullDate = v.ShipDate
    LEFT JOIN gold.Dim_Product  AS p    ON p.ProductCode  = v.ProductCode
    LEFT JOIN gold.Dim_Store    AS t    ON t.StoreCode    = v.StoreCode
    LEFT JOIN gold.Dim_Customer AS c    ON c.CustomerCode = v.CustomerCode
                                       AND c.RecIsCurrent = 1
-- Idempotencia: no reinsertar líneas ya cargadas
    WHERE NOT EXISTS (
        SELECT 1 FROM gold.Fact_Sales AS f
         WHERE f.OrderNumber = v.OrderNumber AND f.OrderLine = v.OrderLine
    );
END;
GO