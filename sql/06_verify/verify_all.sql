/*
====================================================================
verify_all.sql
Purpose: Complete verification of all layers
====================================================================
*/

USE AdventureWorks2022;
GO

PRINT '=== SCHEMAS ===';
SELECT name FROM sys.schemas WHERE name IN ('Staging','Warehouse','Mart');

PRINT '=== STAGING ROW COUNTS ===';
SELECT 'Staging' AS Layer, 'SalesOrderHeader' AS TableName, COUNT(*) AS Rows FROM Staging.SalesOrderHeader
UNION ALL SELECT 'Staging', 'SalesOrderDetail', COUNT(*) FROM Staging.SalesOrderDetail
UNION ALL SELECT 'Staging', 'Product', COUNT(*) FROM Staging.Product
UNION ALL SELECT 'Staging', 'Customer', COUNT(*) FROM Staging.Customer
UNION ALL SELECT 'Staging', 'PurchaseOrderHeader', COUNT(*) FROM Staging.PurchaseOrderHeader
UNION ALL SELECT 'Staging', 'PurchaseOrderDetail', COUNT(*) FROM Staging.PurchaseOrderDetail
UNION ALL SELECT 'Staging', 'Vendor', COUNT(*) FROM Staging.Vendor
ORDER BY TableName;

PRINT '=== WAREHOUSE ROW COUNTS ===';
SELECT 'Warehouse' AS Layer, 'DimDate' AS TableName, COUNT(*) AS Rows FROM Warehouse.DimDate
UNION ALL SELECT 'Warehouse', 'DimCustomer', COUNT(*) FROM Warehouse.DimCustomer
UNION ALL SELECT 'Warehouse', 'DimProduct', COUNT(*) FROM Warehouse.DimProduct
UNION ALL SELECT 'Warehouse', 'DimSupplier', COUNT(*) FROM Warehouse.DimSupplier
UNION ALL SELECT 'Warehouse', 'FactSales', COUNT(*) FROM Warehouse.FactSales
UNION ALL SELECT 'Warehouse', 'FactPurchases', COUNT(*) FROM Warehouse.FactPurchases
UNION ALL SELECT 'Warehouse', 'InventorySnapshot', COUNT(*) FROM Warehouse.InventorySnapshot
UNION ALL SELECT 'Warehouse', 'SupplierPerformance', COUNT(*) FROM Warehouse.SupplierPerformance
ORDER BY TableName;

PRINT '=== MART ROW COUNTS ===';
SELECT 'Mart' AS Layer, 'DimDate' AS TableName, COUNT(*) AS Rows FROM Mart.DimDate
UNION ALL SELECT 'Mart', 'DimCustomer', COUNT(*) FROM Mart.DimCustomer
UNION ALL SELECT 'Mart', 'DimProduct', COUNT(*) FROM Mart.DimProduct
UNION ALL SELECT 'Mart', 'DimSupplier', COUNT(*) FROM Mart.DimSupplier
UNION ALL SELECT 'Mart', 'DimTerritory', COUNT(*) FROM Mart.DimTerritory
UNION ALL SELECT 'Mart', 'DimPromotion', COUNT(*) FROM Mart.DimPromotion
UNION ALL SELECT 'Mart', 'FactSales', COUNT(*) FROM Mart.FactSales
UNION ALL SELECT 'Mart', 'FactPurchases', COUNT(*) FROM Mart.FactPurchases
UNION ALL SELECT 'Mart', 'FactInventorySnapshot', COUNT(*) FROM Mart.FactInventorySnapshot
UNION ALL SELECT 'Mart', 'BridgeProductWarehouse', COUNT(*) FROM Mart.BridgeProductWarehouse
ORDER BY TableName;

PRINT '=== REFERENTIAL INTEGRITY CHECKS ===';
SELECT 'Orphaned FactSales.CustomerSk' AS CheckName, COUNT(*) AS OrphanCount
FROM Mart.FactSales fs LEFT JOIN Mart.DimCustomer dc ON fs.CustomerSk = dc.CustomerSk
WHERE dc.CustomerSk IS NULL
UNION ALL
SELECT 'Orphaned FactSales.ProductSk', COUNT(*)
FROM Mart.FactSales fs LEFT JOIN Mart.DimProduct dp ON fs.ProductSk = dp.ProductSk
WHERE dp.ProductSk IS NULL
UNION ALL
SELECT 'Orphaned FactSales.PromotionId', COUNT(*)
FROM Mart.FactSales fs LEFT JOIN Mart.DimPromotion p ON fs.PromotionId = p.PromotionId
WHERE fs.PromotionId IS NOT NULL AND p.PromotionId IS NULL
UNION ALL
SELECT 'Orphaned FactPurchases.SupplierSk', COUNT(*)
FROM Mart.FactPurchases fp LEFT JOIN Mart.DimSupplier ds ON fp.SupplierSk = ds.SupplierSk
WHERE ds.SupplierSk IS NULL
UNION ALL
SELECT 'Orphaned FactPurchases.ProductSk', COUNT(*)
FROM Mart.FactPurchases fp LEFT JOIN Mart.DimProduct dp ON fp.ProductSk = dp.ProductSk
WHERE dp.ProductSk IS NULL;

PRINT '=== MARGIN VARIANCE BY PRODUCT CATEGORY ===';
SELECT 
    dp.ProductCategory,
    COUNT(*) AS Transactions,
    AVG(CASE WHEN fs.LineTotal > 0 THEN fs.GrossMargin * 100.0 / fs.LineTotal ELSE NULL END) AS AvgMarginPercent,
    MIN(CASE WHEN fs.LineTotal > 0 THEN fs.GrossMargin * 100.0 / fs.LineTotal ELSE NULL END) AS MinMargin,
    MAX(CASE WHEN fs.LineTotal > 0 THEN fs.GrossMargin * 100.0 / fs.LineTotal ELSE NULL END) AS MaxMargin
FROM Mart.FactSales fs
INNER JOIN Mart.DimProduct dp ON fs.ProductSk = dp.ProductSk
WHERE fs.LineTotal > 0
GROUP BY dp.ProductCategory
ORDER BY AvgMarginPercent DESC;

PRINT '=== SAMPLE OF MONTHLY METRICS ===';
IF OBJECT_ID('Mart.FactMonthlyMetrics', 'U') IS NOT NULL
    SELECT TOP 10 * FROM Mart.FactMonthlyMetrics ORDER BY MonthDateKey DESC, MetricName;
ELSE
    PRINT 'FactMonthlyMetrics not yet populated – run sp_CalculateMonthlyMetrics first.';

PRINT '=== VERIFICATION COMPLETE ===';