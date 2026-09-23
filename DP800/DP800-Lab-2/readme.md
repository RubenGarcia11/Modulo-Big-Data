# Laboratorio: Implementación de Objetos de Programabilidad con SQL

**Objetivo:** Crear y utilizar objetos de programabilidad centrales de SQL Server para centralizar la lógica y mejorar la mantenibilidad de la base de datos `AdventureWorksLT`.

---

## 1. Verificación de Requisitos Previos

Se verificó la conectividad a la base de datos y la disponibilidad de las tablas clave (`Customer`, `SalesOrderHeader`, `Product`).

![Restauración de la base de datos](img/01-RESTORE-BACKUP_DB.png)

```sql
SELECT TOP (5) CustomerID, FirstName, LastName FROM SalesLT.Customer;
SELECT TOP (5) SalesOrderID, OrderDate, CustomerID FROM SalesLT.SalesOrderHeader;
SELECT TOP (5) ProductID, Name, ListPrice FROM SalesLT.Product;
```
![Resultados de las tablas clave](img/02-VERIF-DB.png)

---

## 2. Creación de una Vista (View)

Se creó la vista `SalesLT.vCustomerOrders` para simplificar consultas complejas, ocultando los `JOIN` entre los clientes y sus respectivas órdenes.

**Código SQL implementado:**
```sql
CREATE OR ALTER VIEW SalesLT.vCustomerOrders AS 
SELECT c.CustomerID, CONCAT(c.FirstName, ' ', c.LastName) AS CustomerName, h.SalesOrderID, h.OrderDate 
FROM SalesLT.Customer c 
INNER JOIN SalesLT.SalesOrderHeader h ON c.CustomerID = h.CustomerID;
```
![Creación de la vista](img/03-CREACION-VIEW.png)

**Validación:**
```sql
SELECT TOP (5) * FROM SalesLT.vCustomerOrders ORDER BY OrderDate DESC;
```
![Resultados de la vista](img/04-VERIF-VIEW.png)

---

## 3. Procedimiento Almacenado (Stored Procedure)

Se implementó el procedimiento `dbo.AddOrderLineItem` para encapsular la operación de negocio de añadir un ítem a una orden y actualizar el subtotal de manera atómica, controlando posibles errores con transacciones (`ROLLBACK` / `COMMIT`).

**Código SQL implementado:**
```sql
CREATE OR ALTER PROCEDURE dbo.AddOrderLineItem 
    @SalesOrderID INT, @ProductID INT, @Quantity INT 
AS BEGIN 
    SET NOCOUNT ON; 
    BEGIN TRANSACTION; 
    
    DECLARE @UnitPrice DECIMAL(18,2); 
    SELECT @UnitPrice = CAST(ListPrice AS DECIMAL(18,2)) FROM SalesLT.Product WHERE ProductID = @ProductID; 
    
    IF @UnitPrice IS NULL BEGIN ROLLBACK TRANSACTION; THROW 50010, 'Invalid ProductID specified.', 1; END 
    IF NOT EXISTS (SELECT 1 FROM SalesLT.SalesOrderHeader WHERE SalesOrderID = @SalesOrderID) BEGIN ROLLBACK TRANSACTION; THROW 50011, 'Invalid SalesOrderID specified.', 1; END 
    
    INSERT INTO SalesLT.SalesOrderDetail (SalesOrderID, OrderQty, ProductID, UnitPrice, UnitPriceDiscount) 
    VALUES (@SalesOrderID, @Quantity, @ProductID, @UnitPrice, 0); 
    
    UPDATE h SET SubTotal = d.SumLineTotal, ModifiedDate = SYSUTCDATETIME() 
    FROM SalesLT.SalesOrderHeader h 
    INNER JOIN ( SELECT SalesOrderID, SUM(LineTotal) AS SumLineTotal FROM SalesLT.SalesOrderDetail WHERE SalesOrderID = @SalesOrderID GROUP BY SalesOrderID ) d 
    ON d.SalesOrderID = h.SalesOrderID; 
    
    COMMIT TRANSACTION; 
END;
```
![Creación del procedimiento almacenado](img/05-CREACION-PROCEDURE.png)

![Ejecución y resultados del procedimiento almacenado](img/06-TEST-PROCEDURE.png)

---

## 4. Función Escalar (Scalar Function)

Se elaboró la función escalar `dbo.fnOrderTotal` con el fin de realizar cálculos reutilizables, la cual devuelve el valor total calculado de una orden específica.

**Código SQL implementado:**
```sql
CREATE OR ALTER FUNCTION dbo.fnOrderTotal (@OrderID INT) 
RETURNS DECIMAL(18,2) AS 
BEGIN 
    DECLARE @Total DECIMAL(18,2); 
    SELECT @Total = SUM(LineTotal) FROM SalesLT.SalesOrderDetail WHERE SalesOrderID = @OrderID; 
    RETURN ISNULL(@Total, 0.00); 
END;
```
![Creación de la función escalar](img/07-SCALAR-FUNCTION.png)

![Consulta utilizando la función escalar](img/08-USE-SCALAR-FUNCTION.png)

---

## 5. Función de Tabla en Línea (Table-Valued Function - TVF)

Se desarrolló la función `dbo.GetCustomerOrders` para devolver un conjunto de resultados parametrizado de las órdenes de un cliente. Es especialmente útil para ser incluida en sentencias `SELECT` y `JOIN`.

**Código SQL implementado:**
```sql
CREATE OR ALTER FUNCTION dbo.GetCustomerOrders (@CustomerID INT) 
RETURNS TABLE AS 
RETURN ( 
    SELECT h.SalesOrderID, h.OrderDate 
    FROM SalesLT.SalesOrderHeader h 
    WHERE h.CustomerID = @CustomerID 
);
```
![Creación de la función de tabla en línea](img/09-CREATE-TVF.png)

![Consulta a la función de tabla en línea](img/10-QUERY-TVF.png)

![Uso de CROSS APPLY con la función](img/11-CODEJOIN-FUNCTION.png)

---

## 6. Disparador (Trigger) y Auditoría

Se agregó una tabla de auditoría (`dbo.OrderAudit`) y el disparador `SalesLT.trg_LogOrderTotalChange` en la tabla de detalles de orden. Esto asegura que cualquier modificación en las cantidades y precios genere automáticamente un rastro de auditoría.

**Código SQL implementado:**
```sql
-- Creación de la tabla de auditoría
IF OBJECT_ID('dbo.OrderAudit') IS NULL BEGIN 
    CREATE TABLE dbo.OrderAudit ( 
        AuditID INT IDENTITY(1,1) PRIMARY KEY, 
        OrderID INT NOT NULL, 
        OldTotal DECIMAL(18,2) NULL, 
        NewTotal DECIMAL(18,2) NULL, 
        ChangedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME() 
    ); 
END GO 

-- Creación del Trigger
CREATE OR ALTER TRIGGER SalesLT.trg_LogOrderTotalChange 
ON SalesLT.SalesOrderDetail AFTER INSERT, UPDATE AS 
BEGIN 
    SET NOCOUNT ON; 
    ;WITH AffectedOrders AS ( 
        SELECT SalesOrderID FROM inserted UNION SELECT SalesOrderID FROM deleted 
    ), 
    NewTotals AS ( 
        SELECT d.SalesOrderID, SUM(d.OrderQty * d.UnitPrice) AS Total 
        FROM SalesLT.SalesOrderDetail d 
        INNER JOIN AffectedOrders a ON d.SalesOrderID = a.SalesOrderID 
        GROUP BY d.SalesOrderID 
    ), 
    InsertedTotals AS ( 
        SELECT SalesOrderID, SUM(OrderQty * UnitPrice) AS Total FROM inserted GROUP BY SalesOrderID 
    ), 
    DeletedTotals AS ( 
        SELECT SalesOrderID, SUM(OrderQty * UnitPrice) AS Total FROM deleted GROUP BY SalesOrderID 
    ) 
    INSERT INTO dbo.OrderAudit (OrderID, OldTotal, NewTotal) 
    SELECT n.SalesOrderID, n.Total - ISNULL(i.Total, 0) + ISNULL(d.Total, 0) AS OldTotal, n.Total AS NewTotal 
    FROM NewTotals n 
    LEFT JOIN InsertedTotals i ON n.SalesOrderID = i.SalesOrderID 
    LEFT JOIN DeletedTotals d ON n.SalesOrderID = d.SalesOrderID; 
END;
```
![Creación del trigger y tabla de auditoría](img/12-CREATE-TRIGGER-LOG.png)

![Prueba del trigger y registro de auditoría](img/13-TEST-TRIGGERLOG.png)
