/*
====================================================================
vw_sales.sql
Purpose: Daily sales performance by product category
====================================================================
*/

USE AdventureWorks2022;
GO

IF OBJECT_ID('Mart.vw_SalesPerformance', 'V') IS NOT NULL DROP VIEW Mart.vw_SalesPerformance;
GO

CREATE VIEW Mart.vw_SalesPerformance AS
SELECT 
    dd.Year,
    dd.Quarter,
    dd.Month,
    dd.FullDate,
    dp.ProductCategory,
    COUNT(DISTINCT fs.SalesOrderId) AS Orders,
    SUM(fs.OrderQty) AS UnitsSold,
    SUM(fs.LineTotal) AS Revenue,
    SUM(fs.GrossMargin) AS GrossMargin,
    CASE WHEN SUM(fs.LineTotal) > 0 
         THEN SUM(fs.GrossMargin) * 100.0 / SUM(fs.LineTotal) 
         ELSE 0 
    END AS MarginPercent
FROM Mart.FactSales fs
INNER JOIN Mart.DimDate dd ON fs.DateKey = dd.DateKey
INNER JOIN Mart.DimProduct dp ON fs.ProductSk = dp.ProductSk
GROUP BY dd.Year, dd.Quarter, dd.Month, dd.FullDate, dp.ProductCategory;
GO