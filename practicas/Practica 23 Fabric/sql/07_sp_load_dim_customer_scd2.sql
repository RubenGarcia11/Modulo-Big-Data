-- ============================================================
-- 4.2  SP: cargar Dim_Customer (SCD tipo 2 en City, tipo 1 en Email)
-- ============================================================
CREATE PROCEDURE gold.sp_Load_Dim_Customer AS
BEGIN
    DECLARE @Hoy date = CAST(SYSDATETIME() AS date);

-- ---- Paso 1: SCD tipo 1 en atributos sin seguimiento histórico ----
    UPDATE tgt
       SET tgt.Email          = src.Email,
           tgt.Segment        = src.Segment,
           tgt.RecUpdatedDate = SYSDATETIME()
      FROM gold.Dim_Customer AS tgt
      JOIN LH_Silver.dbo.dim_cliente_src AS src
        ON tgt.CustomerCode = src.CustomerCode
     WHERE tgt.RecIsCurrent = 1
       AND (tgt.Email <> src.Email OR tgt.Segment <> src.Segment);

-- ---- Paso 2: expirar las versiones vigentes cuya City ha cambiado ----
    UPDATE tgt
       SET tgt.RecEndDate     = @Hoy,
           tgt.RecIsCurrent   = 0,
           tgt.RecUpdatedDate = SYSDATETIME()
      FROM gold.Dim_Customer AS tgt
      JOIN LH_Silver.dbo.dim_cliente_src AS src
        ON tgt.CustomerCode = src.CustomerCode
     WHERE tgt.RecIsCurrent = 1
       AND tgt.City <> src.City;

-- ---- Paso 3: insertar la nueva versión vigente ----
    INSERT INTO gold.Dim_Customer
    SELECT
        (SELECT MAX(Customer_SK) FROM gold.Dim_Customer)
            + ROW_NUMBER() OVER (ORDER BY src.CustomerCode),
        src.CustomerCode, src.FullName, src.City, src.Country,
        src.Segment, src.Email,
        @Hoy, CAST('9999-12-31' AS date), 1, SYSDATETIME()
    FROM LH_Silver.dbo.dim_cliente_src AS src
    WHERE NOT EXISTS (
        SELECT 1 FROM gold.Dim_Customer AS d
         WHERE d.CustomerCode = src.CustomerCode AND d.RecIsCurrent = 1
    );
END;
GO