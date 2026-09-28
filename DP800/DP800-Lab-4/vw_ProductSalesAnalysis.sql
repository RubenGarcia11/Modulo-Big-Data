/*
    View: vw_ProductSalesAnalysis
    Purpose: Provide product sales analysis by product and category.
    Author: Copilot
*/

USE AdventureWorksLT;
GO

CREATE OR ALTER VIEW dbo.vw_ProductSalesAnalysis
AS
    SELECT
        P.ProductID,
        P.Name AS ProductName,
        PC.Name AS CategoryName,
        COALESCE(SUM(SOD.OrderQty), 0) AS TotalQuantitySold,
        COALESCE(
            SUM(
                SOD.OrderQty
                * SOD.UnitPrice
                * (1 - SOD.UnitPriceDiscount)
            ),
            0
        ) AS TotalRevenue,
        COALESCE(
            AVG(
                SOD.UnitPrice
                * (1 - SOD.UnitPriceDiscount)
            ),
            0
        ) AS AverageSalePrice,
        COUNT(DISTINCT SOD.SalesOrderID) AS NumberOfOrders
    FROM SalesLT.Product AS P
    LEFT JOIN SalesLT.ProductCategory AS PC
        ON PC.ProductCategoryID = P.ProductCategoryID
    LEFT JOIN SalesLT.SalesOrderDetail AS SOD
        ON SOD.ProductID = P.ProductID
    GROUP BY
        P.ProductID,
        P.Name,
        PC.Name;
GO

SELECT
    ProductID,
    ProductName,
    CategoryName,
    TotalQuantitySold,
    TotalRevenue,
    AverageSalePrice,
    NumberOfOrders
FROM dbo.vw_ProductSalesAnalysis;