WITH d0 AS (SELECT 0 AS n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
            UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9),
nums AS (SELECT a.n + b.n*10 + c.n*100 + e.n*1000 AS i FROM d0 a CROSS JOIN d0 b CROSS JOIN d0 c CROSS JOIN d0 e),
cal  AS (SELECT DATEADD(day, i, CAST('2024-01-01' AS date)) AS FullDate FROM nums WHERE i <= 1460)
INSERT INTO gold.Dim_Date
SELECT CAST(FORMAT(FullDate,'yyyyMMdd') AS int), FullDate, YEAR(FullDate),
       DATEPART(quarter, FullDate), 'Q' + CAST(DATEPART(quarter, FullDate) AS varchar(1)),
       MONTH(FullDate), DATENAME(month, FullDate), FORMAT(FullDate,'yyyy-MM'),
       DAY(FullDate), DATEPART(weekday, FullDate), DATENAME(weekday, FullDate),
       CASE WHEN DATEPART(weekday, FullDate) IN (1,7) THEN 1 ELSE 0 END
FROM cal;

INSERT INTO gold.Dim_Date VALUES
 (-1, '1900-01-01', 1900, 1, 'Q1', 1, 'Desconocido', '1900-01', 1, 1, 'Desconocido', 0);

SELECT COUNT(*) AS FilasDimDate FROM gold.Dim_Date;   -- esperado: 1462