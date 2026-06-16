/*
====================================================================
sp_kpis.sql
Purpose: Calculate and store monthly metrics (one row per metric per month)
====================================================================
*/

USE AdventureWorks2022;
GO

IF OBJECT_ID('Mart.sp_CalculateMonthlyMetrics', 'P') IS NOT NULL DROP PROCEDURE Mart.sp_CalculateMonthlyMetrics;
GO

CREATE PROCEDURE Mart.sp_CalculateMonthlyMetrics
    @Year INT = NULL,
    @Month INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Auto-detect latest month with sales data
    IF @Year IS NULL OR @Month IS NULL
    BEGIN
        SELECT TOP 1 @Year = dd.Year, @Month = dd.Month
        FROM Mart.FactSales fs
        INNER JOIN Mart.DimDate dd ON fs.DateKey = dd.DateKey
        ORDER BY fs.DateKey DESC;
        
        IF @Year IS NULL
        BEGIN
            RAISERROR('No sales data found. Cannot calculate metrics.', 16, 1);
            RETURN -1;
        END
    END
    
    -- Validate that the year/month exists in DimDate
    IF NOT EXISTS (SELECT 1 FROM Mart.DimDate WHERE Year = @Year AND Month = @Month)
    BEGIN
        RAISERROR('Invalid year/month combination.', 16, 1);
        RETURN -1;
    END
    
    -- Get DateKey for first day of month
    DECLARE @MonthDateKey INT;
    SELECT @MonthDateKey = MIN(DateKey) FROM Mart.DimDate WHERE Year = @Year AND Month = @Month;
    
    -- Delete previous metrics for this month (idempotent)
    DELETE FROM Mart.FactMonthlyMetrics WHERE MonthDateKey = @MonthDateKey;
    
    -- Insert metrics
    INSERT INTO Mart.FactMonthlyMetrics (MonthDateKey, MetricName, MetricValue)
    
    -- Revenue
    SELECT @MonthDateKey, 'Revenue', ISNULL(SUM(LineTotal), 0)
    FROM Mart.FactSales fs
    INNER JOIN Mart.DimDate dd ON fs.DateKey = dd.DateKey
    WHERE dd.Year = @Year AND dd.Month = @Month
    
    UNION ALL
    
    -- Gross Margin %
    SELECT @MonthDateKey, 'GrossMarginPercent', 
           ISNULL(100.0 * SUM(GrossMargin) / NULLIF(SUM(LineTotal), 0), 0)
    FROM Mart.FactSales fs
    INNER JOIN Mart.DimDate dd ON fs.DateKey = dd.DateKey
    WHERE dd.Year = @Year AND dd.Month = @Month
    
    UNION ALL
    
    -- Order Count
    SELECT @MonthDateKey, 'OrderCount', ISNULL(COUNT(DISTINCT SalesOrderId), 0)
    FROM Mart.FactSales fs
    INNER JOIN Mart.DimDate dd ON fs.DateKey = dd.DateKey
    WHERE dd.Year = @Year AND dd.Month = @Month
    
    UNION ALL
    
    -- Active Customers
    SELECT @MonthDateKey, 'ActiveCustomers', ISNULL(COUNT(DISTINCT CustomerSk), 0)
    FROM Mart.FactSales fs
    INNER JOIN Mart.DimDate dd ON fs.DateKey = dd.DateKey
    WHERE dd.Year = @Year AND dd.Month = @Month
    
    UNION ALL
    
    -- Supplier On-Time % (from simulated performance)
    SELECT @MonthDateKey, 'SupplierOnTimePercent', 
           ISNULL(AVG(CAST(IsOnTime AS FLOAT)) * 100, 0)
    FROM Warehouse.SupplierPerformance
    WHERE YEAR(OrderDate) = @Year AND MONTH(OrderDate) = @Month
    
    UNION ALL
    
    -- Inventory Turnover (annualized, simplified)
    SELECT @MonthDateKey, 'InventoryTurnover',
           ISNULL(
               (SELECT SUM(CostTotal) FROM Mart.FactSales fs 
                INNER JOIN Mart.DimDate dd ON fs.DateKey = dd.DateKey
                WHERE dd.Year = @Year AND dd.Month = @Month) * 12.0 /
               NULLIF((SELECT AVG(CAST(OnHandQuantity AS DECIMAL(18,2))) 
                       FROM Mart.FactInventorySnapshot), 0),
               0);
    
    -- Return the metrics for verification
    SELECT MonthDateKey, MetricName, MetricValue
    FROM Mart.FactMonthlyMetrics
    WHERE MonthDateKey = @MonthDateKey
    ORDER BY MetricName;
END
GO

-- Execute for the latest month with data
DECLARE @MaxYear INT, @MaxMonth INT;
SELECT TOP 1 @MaxYear = dd.Year, @MaxMonth = dd.Month
FROM Mart.FactSales fs
INNER JOIN Mart.DimDate dd ON fs.DateKey = dd.DateKey
ORDER BY fs.DateKey DESC;

IF @MaxYear IS NOT NULL
    EXEC Mart.sp_CalculateMonthlyMetrics @MaxYear, @MaxMonth;