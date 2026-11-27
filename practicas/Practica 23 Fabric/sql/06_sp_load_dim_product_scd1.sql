-- ============================================================
-- 4.1  SP: cargar Dim_Product (SCD tipo 1)
-- ============================================================
CREATE PROCEDURE gold.sp_Load_Dim_Product AS
BEGIN
    MERGE gold.Dim_Product AS tgt
    USING (
        SELECT ProductCode, ProductName, Subcategory, Category, Brand,
               CAST(ListPrice AS decimal(10,2)) AS ListPrice
        FROM LH_Silver.dbo.dim_producto_src
    ) AS src
      ON tgt.ProductCode = src.ProductCode
    WHEN MATCHED AND (tgt.ProductName <> src.ProductName
                   OR tgt.Subcategory <> src.Subcategory
                   OR tgt.Brand       <> src.Brand
                   OR ISNULL(tgt.ListPrice,-1) <> ISNULL(src.ListPrice,-1))
      THEN UPDATE SET
            tgt.ProductName    = src.ProductName,
            tgt.Subcategory    = src.Subcategory,
            tgt.Category       = src.Category,
            tgt.Brand          = src.Brand,
            tgt.ListPrice      = src.ListPrice,
            tgt.RecUpdatedDate = SYSDATETIME()
    WHEN NOT MATCHED BY TARGET
      THEN INSERT (Product_SK, ProductCode, ProductName, Subcategory, Category, Brand, ListPrice, RecUpdatedDate)
           VALUES ((SELECT MAX(Product_SK) FROM gold.Dim_Product) + 1,
                   src.ProductCode, src.ProductName, src.Subcategory,
                   src.Category, src.Brand, src.ListPrice, SYSDATETIME());
END;
GO