/*
====================================================================
vw_supplier.sql
Purpose: Supplier performance metrics (on-time %, lead time)
====================================================================
*/

USE AdventureWorks2022;
GO

IF OBJECT_ID('Mart.vw_SupplierPerformance', 'V') IS NOT NULL DROP VIEW Mart.vw_SupplierPerformance;
GO

CREATE VIEW Mart.vw_SupplierPerformance AS
SELECT 
    ds.SupplierSk,
    sp.SupplierId,
    ds.SupplierName,
    ds.CreditRating,
    ds.CreditRatingDesc,
    ds.PreferredStatus,
    ds.IsActive,
    COUNT(*)                                                        AS TotalOrders,
    SUM(CASE WHEN sp.IsOnTime = 1 THEN 1 ELSE 0 END)               AS OnTimeOrders,
    COUNT(*) - SUM(CASE WHEN sp.IsOnTime = 1 THEN 1 ELSE 0 END)    AS LateOrders,
    CAST(
        100.0 * SUM(CASE WHEN sp.IsOnTime = 1 THEN 1 ELSE 0 END) 
        / NULLIF(COUNT(*), 0) 
    AS DECIMAL(5,2))                                                AS OnTimePercent,
    AVG(sp.LeadTimeDays)                                            AS AvgLeadTimeDays,
    MIN(sp.LeadTimeDays)                                            AS MinLeadTimeDays,
    MAX(sp.LeadTimeDays)                                            AS MaxLeadTimeDays,
    MAX(sp.LeadTimeDays) - MIN(sp.LeadTimeDays)                     AS LeadTimeVariance,
    SUM(sp.OrderValue)                                              AS TotalSpend,
    AVG(sp.OrderValue)                                              AS AvgOrderValue,
    CAST(
        CASE 
            WHEN SUM(CASE WHEN sp.IsOnTime = 1 THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0) >= 90 
                THEN 'Excellent'
            WHEN SUM(CASE WHEN sp.IsOnTime = 1 THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0) >= 75 
                THEN 'Good'
            WHEN SUM(CASE WHEN sp.IsOnTime = 1 THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*), 0) >= 50 
                THEN 'Fair'
            ELSE 'Poor'
        END 
    AS VARCHAR(10))                                                 AS PerformanceTier
FROM Warehouse.SupplierPerformance sp
INNER JOIN Mart.DimSupplier ds ON sp.SupplierId = ds.SupplierId
GROUP BY 
    ds.SupplierSk,
    sp.SupplierId,
    ds.SupplierName,
    ds.CreditRating,
    ds.CreditRatingDesc,
    ds.PreferredStatus,
    ds.IsActive;
GO