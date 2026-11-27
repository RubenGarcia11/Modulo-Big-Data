EXEC gold.sp_Load_Dim_Customer;

SELECT Customer_SK, CustomerCode, FullName, City, RecStartDate, RecEndDate, RecIsCurrent
FROM gold.Dim_Customer WHERE CustomerCode = 'C001' ORDER BY RecStartDate;

SELECT c.City, c.RecIsCurrent, COUNT(*) AS Lineas, SUM(f.NetAmount) AS Importe
FROM gold.Fact_Sales f JOIN gold.Dim_Customer c ON c.Customer_SK = f.Customer_SK
WHERE c.CustomerCode = 'C001' GROUP BY c.City, c.RecIsCurrent;