/*
====================================================================
vw_inventory.sql
Purpose: Product-level inventory turnover (using Mart snapshot)
====================================================================
*/

USE AdventureWorks2022;
GO

IF OBJECT_ID('Mart.vw_InventoryTurnover', 'V') IS NOT NULL DROP VIEW Mart.vw_InventoryTurnover;
GO

CREATE VIEW Mart.vw_InventoryTurnover AS
WITH ProductCOGS AS (
    SELECT 
        dp.ProductSk,
        SUM(fs.CostTotal) AS TotalCOGS
    FROM Mart.FactSales fs
    INNER JOIN Mart.DimProduct dp ON fs.ProductSk = dp.ProductSk
    GROUP BY dp.ProductSk
),
ProductAvgInventory AS (
    SELECT 
        dp.ProductSk,
        AVG(CAST(ins.OnHandQuantity AS DECIMAL(18,2))) AS AvgInventoryQty
    FROM Mart.FactInventorySnapshot ins
    INNER JOIN Mart.DimProduct dp ON ins.ProductSk = dp.ProductSk
    GROUP BY dp.ProductSk
)
SELECT 
    dp.ProductSk,
    dp.ProductName,
    dp.ProductCategory,
    ISNULL(c.TotalCOGS, 0) AS TotalAnnualCOGS,
    ISNULL(i.AvgInventoryQty, 0) AS AvgInventoryQty,
    CASE 
        WHEN ISNULL(i.AvgInventoryQty, 0) > 0 
        THEN ISNULL(c.TotalCOGS, 0) / i.AvgInventoryQty
        ELSE 0 
    END AS InventoryTurnover
FROM Mart.DimProduct dp
LEFT JOIN ProductCOGS c ON dp.ProductSk = c.ProductSk
LEFT JOIN ProductAvgInventory i ON dp.ProductSk = i.ProductSk;
GO