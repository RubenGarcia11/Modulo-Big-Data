-- Quality gate del pipeline PL_Medallion (WH_Gold)
CREATE TABLE gold.Load_Audit (
    RunId         varchar(64)  NOT NULL,
    Step          varchar(50)  NOT NULL,
    TotalRows     bigint       NULL,
    UnknownRows   bigint       NULL,
    DuplicateRows bigint       NULL,
    Status        varchar(10)  NOT NULL,
    LoggedAt      datetime2(6) NOT NULL
);
GO

CREATE PROCEDURE gold.sp_Quality_Gate @RunId varchar(64), @MaxUnknownPct decimal(5,2) = 1.00
AS
BEGIN
    DECLARE @Total bigint, @Unknown bigint, @Dup bigint;

    SELECT @Total = COUNT(*),
           @Unknown = SUM(CASE WHEN Product_SK = -1 OR Customer_SK = -1
                                 OR Store_SK = -1 OR OrderDateKey = -1 THEN 1 ELSE 0 END)
    FROM gold.Fact_Sales;

    SELECT @Dup = COUNT(*)
    FROM (SELECT OrderNumber, OrderLine FROM gold.Fact_Sales
          GROUP BY OrderNumber, OrderLine HAVING COUNT(*) > 1) x;

    DECLARE @Fail bit = CASE WHEN @Dup > 0
                              OR 100.0 * @Unknown / NULLIF(@Total, 0) > @MaxUnknownPct
                             THEN 1 ELSE 0 END;

    INSERT INTO gold.Load_Audit
    VALUES (@RunId, 'QualityGate', @Total, @Unknown, @Dup,
            CASE WHEN @Fail = 1 THEN 'FAIL' ELSE 'OK' END, SYSDATETIME());

    IF @Fail = 1 THROW 50001, 'Quality gate KO: claves desconocidas o duplicados en Fact_Sales', 1;
END;
GO

-- Consulta del historial
SELECT * FROM gold.Load_Audit ORDER BY LoggedAt;

/* PRUEBA DE FALLO (solo para la demostracion; no forma parte de la carga)
   1) Insertar 20 filas temporales con producto desconocido y ejecutar el pipeline:

INSERT INTO gold.Fact_Sales
SELECT TOP 20 OrderDateKey, ShipDateKey, -1, Customer_SK, Store_SK,
       CONCAT('QG-TEST-', ROW_NUMBER() OVER (ORDER BY OrderNumber, OrderLine)),
       OrderLine, Quantity, UnitPrice, GrossAmount, DiscountAmount, NetAmount, RecLoadedDate
FROM gold.Fact_Sales
ORDER BY OrderNumber, OrderLine;

   2) Limpiar despues (el fact vuelve a 1.200 filas):

DELETE FROM gold.Fact_Sales WHERE OrderNumber LIKE 'QG-TEST-%';
*/
