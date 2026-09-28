/*
    Procedure: usp_GetCustomerOrderSummary
    Purpose: Retrieve customer order summary information.
    Author: Copilot
*/

USE AdventureWorksLT;
GO

CREATE OR ALTER PROCEDURE dbo.usp_GetCustomerOrderSummary
    @CustomerID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        SELECT
            C.CustomerID,
            C.FirstName + N' ' + C.LastName AS CustomerName,
            COUNT(DISTINCT SOH.SalesOrderID) AS TotalNumberOfOrders,
            COALESCE(
                SUM(
                    SOD.OrderQty
                    * SOD.UnitPrice
                    * (1 - SOD.UnitPriceDiscount)
                ),
                0
            ) AS TotalOrderAmount,
            MAX(SOH.OrderDate) AS LastOrderDate
        FROM SalesLT.Customer AS C
        LEFT JOIN SalesLT.SalesOrderHeader AS SOH
            ON SOH.CustomerID = C.CustomerID
        LEFT JOIN SalesLT.SalesOrderDetail AS SOD
            ON SOD.SalesOrderID = SOH.SalesOrderID
        WHERE @CustomerID IS NULL
           OR C.CustomerID = @CustomerID
        GROUP BY
            C.CustomerID,
            C.FirstName,
            C.LastName
        ORDER BY
            C.CustomerID;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH;
END;
GO