INSERT INTO gold.Dim_Product VALUES (-1,'N/A','Desconocido','Desconocido','Desconocido','Desconocido',NULL,SYSDATETIME());
INSERT INTO gold.Dim_Product
SELECT ROW_NUMBER() OVER (ORDER BY ProductCode), ProductCode, ProductName, Subcategory, Category, Brand,
       CAST(ListPrice AS decimal(10,2)), SYSDATETIME()
FROM LH_Silver.dbo.dim_producto_src;

INSERT INTO gold.Dim_Store VALUES (-1,'N/A','Desconocido','Desconocido','Desconocido','Desconocido',SYSDATETIME());
INSERT INTO gold.Dim_Store
SELECT ROW_NUMBER() OVER (ORDER BY StoreCode), StoreCode, StoreName, City, Region, Channel, SYSDATETIME()
FROM LH_Silver.dbo.dim_tienda_src;

INSERT INTO gold.Dim_Customer VALUES (-1,'N/A','Desconocido','Desconocido','Desconocido','Desconocido',
       'n/a','1900-01-01','9999-12-31',1,SYSDATETIME());
INSERT INTO gold.Dim_Customer
SELECT ROW_NUMBER() OVER (ORDER BY CustomerCode), CustomerCode, FullName, City, Country, Segment, Email,
       CAST('2024-01-01' AS date), CAST('9999-12-31' AS date), 1, SYSDATETIME()
FROM LH_Silver.dbo.dim_cliente_src;

SELECT 'Product' AS Dim, COUNT(*) AS Filas FROM gold.Dim_Product
UNION ALL SELECT 'Store', COUNT(*) FROM gold.Dim_Store
UNION ALL SELECT 'Customer', COUNT(*) FROM gold.Dim_Customer;