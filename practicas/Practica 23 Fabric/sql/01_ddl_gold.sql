CREATE SCHEMA gold;
GO
CREATE TABLE gold.Dim_Date (
    DateKey int NOT NULL, FullDate date NOT NULL, Year smallint NOT NULL,
    Quarter smallint NOT NULL, QuarterName varchar(2) NOT NULL,
    Month smallint NOT NULL, MonthName varchar(20) NOT NULL, YearMonth varchar(7) NOT NULL,
    Day smallint NOT NULL, DayOfWeek smallint NOT NULL, DayName varchar(20) NOT NULL,
    IsWeekend bit NOT NULL);

CREATE TABLE gold.Dim_Product (               -- SCD tipo 1
    Product_SK bigint NOT NULL, ProductCode varchar(10) NOT NULL,
    ProductName varchar(100) NOT NULL, Subcategory varchar(50) NOT NULL,
    Category varchar(50) NOT NULL, Brand varchar(50) NOT NULL,
    ListPrice decimal(10,2) NULL, RecUpdatedDate datetime2(6) NOT NULL);

CREATE TABLE gold.Dim_Customer (              -- SCD tipo 2
    Customer_SK bigint NOT NULL, CustomerCode varchar(10) NOT NULL,
    FullName varchar(100) NOT NULL, City varchar(50) NOT NULL,
    Country varchar(50) NOT NULL, Segment varchar(30) NOT NULL, Email varchar(100) NOT NULL,
    RecStartDate date NOT NULL, RecEndDate date NOT NULL, RecIsCurrent bit NOT NULL,
    RecUpdatedDate datetime2(6) NOT NULL);

CREATE TABLE gold.Dim_Store (                 -- SCD tipo 1
    Store_SK bigint NOT NULL, StoreCode varchar(10) NOT NULL, StoreName varchar(100) NOT NULL,
    City varchar(50) NOT NULL, Region varchar(50) NOT NULL, Channel varchar(20) NOT NULL,
    RecUpdatedDate datetime2(6) NOT NULL);

CREATE TABLE gold.Fact_Sales (                -- grain: una fila por línea de pedido
    OrderDateKey int NOT NULL, ShipDateKey int NOT NULL,
    Product_SK bigint NOT NULL, Customer_SK bigint NOT NULL, Store_SK bigint NOT NULL,
    OrderNumber varchar(20) NOT NULL, OrderLine varchar(10) NOT NULL,
    Quantity int NOT NULL, UnitPrice decimal(10,2) NOT NULL,
    GrossAmount decimal(12,2) NOT NULL, DiscountAmount decimal(10,2) NOT NULL,
    NetAmount decimal(12,2) NOT NULL, RecLoadedDate datetime2(6) NOT NULL);
GO

SELECT s.name, t.name FROM sys.tables t JOIN sys.schemas s ON s.schema_id = t.schema_id WHERE s.name = 'gold';