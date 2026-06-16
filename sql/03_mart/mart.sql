/*
====================================================================
mart.sql
Purpose: Build star schema for Power BI (current state only)
Version: 3.0 (removed placeholder, added proper snapshot and metrics)
====================================================================
*/

USE AdventureWorks2022;
GO

-- ============================================================
-- DimDate (copy from warehouse)
-- ============================================================
IF OBJECT_ID('Mart.DimDate', 'U') IS NOT NULL DROP TABLE Mart.DimDate;
SELECT DateKey, FullDate, Year, Quarter, Month, MonthName, Day, DayOfWeek, DayName, WeekNumber, IsWeekend
INTO Mart.DimDate
FROM Warehouse.DimDate;

ALTER TABLE Mart.DimDate ADD PRIMARY KEY (DateKey);

-- ============================================================
-- DimCustomer (current only)
-- ============================================================
IF OBJECT_ID('Mart.DimCustomer', 'U') IS NOT NULL DROP TABLE Mart.DimCustomer;
SELECT CustomerSk, CustomerId, CustomerName, TerritoryId, TerritoryName, CustomerType
INTO Mart.DimCustomer
FROM Warehouse.DimCustomer WHERE IsCurrent = 1;

ALTER TABLE Mart.DimCustomer ADD PRIMARY KEY (CustomerSk);

-- ============================================================
-- DimProduct (current only)
-- ============================================================
IF OBJECT_ID('Mart.DimProduct', 'U') IS NOT NULL DROP TABLE Mart.DimProduct;
SELECT ProductSk, ProductId, ProductNumber, ProductName, Color, StandardCost, ListPrice, ProductCategory, ProductSubcategory
INTO Mart.DimProduct
FROM Warehouse.DimProduct WHERE IsCurrent = 1;

ALTER TABLE Mart.DimProduct ADD PRIMARY KEY (ProductSk);

-- ============================================================
-- DimSupplier (copy)
-- ============================================================
IF OBJECT_ID('Mart.DimSupplier', 'U') IS NOT NULL DROP TABLE Mart.DimSupplier;
SELECT SupplierSk, SupplierId, SupplierName, CreditRating, CreditRatingDesc, PreferredStatus, IsActive
INTO Mart.DimSupplier
FROM Warehouse.DimSupplier;

ALTER TABLE Mart.DimSupplier ADD PRIMARY KEY (SupplierSk);

-- ============================================================
-- DimTerritory (new - quick win)
-- ============================================================
IF OBJECT_ID('Mart.DimTerritory', 'U') IS NOT NULL DROP TABLE Mart.DimTerritory;
SELECT TerritoryID AS TerritoryId, Name AS TerritoryName, CountryRegionCode, [Group] AS GroupName
INTO Mart.DimTerritory
FROM AdventureWorks2022.Sales.SalesTerritory;

ALTER TABLE Mart.DimTerritory ADD PRIMARY KEY (TerritoryId);

-- ============================================================
-- DimPromotion (new)
-- ============================================================
IF OBJECT_ID('Mart.DimPromotion', 'U') IS NOT NULL DROP TABLE Mart.DimPromotion;
SELECT 
    SpecialOfferID AS PromotionId,
    Description AS PromotionName,
    DiscountPct,
    Type AS PromotionType,
    MinQty,
    MaxQty
INTO Mart.DimPromotion
FROM AdventureWorks2022.Sales.SpecialOffer
WHERE SpecialOfferID <> 1;  -- exclude "No Discount"

ALTER TABLE Mart.DimPromotion ADD PRIMARY KEY (PromotionId);

-- ============================================================
-- FactInventorySnapshot (self-contained copy from warehouse)
-- ============================================================
IF OBJECT_ID('Mart.FactInventorySnapshot', 'U') IS NOT NULL DROP TABLE Mart.FactInventorySnapshot;
SELECT 
    CAST(FORMAT(ins.SnapshotDate, 'yyyyMMdd') AS INT) AS SnapshotDateKey,
    ins.ProductSk,   -- changed: now ProductSk, not a join
    ins.OnHandQuantity,
    ins.SafetyStockLevel,
    ins.ReorderPoint
INTO Mart.FactInventorySnapshot
FROM Warehouse.InventorySnapshot ins;

-- ============================================================
-- FactSales (with margin pre-calculated and promotion link)
-- ============================================================
IF OBJECT_ID('Mart.FactSales', 'U') IS NOT NULL DROP TABLE Mart.FactSales;
SELECT 
    SalesOrderId, SalesOrderDetailId, DateKey, CustomerSk, ProductSk, TerritoryId,
    OrderQty, UnitPrice, UnitPriceDiscount, LineTotal, StandardCost, CostTotal, GrossMargin,
    CASE WHEN SpecialOfferID = 1 THEN NULL ELSE SpecialOfferID END AS PromotionId,  -- FIX
    CASE WHEN LineTotal = 0 THEN NULL ELSE (GrossMargin * 100.0 / LineTotal) END AS GrossMarginPercent
INTO Mart.FactSales
FROM Warehouse.FactSales;

ALTER TABLE Mart.FactSales ADD PRIMARY KEY (SalesOrderDetailId);
ALTER TABLE Mart.FactSales ADD FOREIGN KEY (DateKey) REFERENCES Mart.DimDate(DateKey);
ALTER TABLE Mart.FactSales ADD FOREIGN KEY (CustomerSk) REFERENCES Mart.DimCustomer(CustomerSk);
ALTER TABLE Mart.FactSales ADD FOREIGN KEY (ProductSk) REFERENCES Mart.DimProduct(ProductSk);
ALTER TABLE Mart.FactSales ADD FOREIGN KEY (PromotionId) REFERENCES Mart.DimPromotion(PromotionId);

-- ============================================================
-- FactPurchases (line-item grain)
-- ============================================================
IF OBJECT_ID('Mart.FactPurchases', 'U') IS NOT NULL DROP TABLE Mart.FactPurchases;
SELECT 
    PurchaseOrderId, PurchaseOrderDetailId, DateKey, SupplierSk, ProductSk,
    OrderQty, UnitPrice, ReceivedQty, RejectedQty, LineTotal, Status,
    ShipDate,
    CASE Status 
        WHEN 1 THEN 'Pending' 
        WHEN 2 THEN 'Approved' 
        WHEN 3 THEN 'Rejected' 
        WHEN 4 THEN 'Completed' 
        ELSE 'Unknown' 
    END AS StatusDesc,
    CAST(ReceivedQty * 1.0 / NULLIF(OrderQty, 0) * 100 AS DECIMAL(5,2)) AS FulfillmentRatePercent
INTO Mart.FactPurchases
FROM Warehouse.FactPurchases;

ALTER TABLE Mart.FactPurchases ADD PRIMARY KEY (PurchaseOrderDetailId);
ALTER TABLE Mart.FactPurchases ADD FOREIGN KEY (DateKey) REFERENCES Mart.DimDate(DateKey);
ALTER TABLE Mart.FactPurchases ADD FOREIGN KEY (SupplierSk) REFERENCES Mart.DimSupplier(SupplierSk);
ALTER TABLE Mart.FactPurchases ADD FOREIGN KEY (ProductSk) REFERENCES Mart.DimProduct(ProductSk);

-- ============================================================
-- FactMonthlyMetrics (replaces MonthlyKPIs)
-- ============================================================
IF OBJECT_ID('Mart.FactMonthlyMetrics', 'U') IS NOT NULL DROP TABLE Mart.FactMonthlyMetrics;
CREATE TABLE Mart.FactMonthlyMetrics (
    MonthDateKey INT NOT NULL,  -- first day of month DateKey
    MetricName VARCHAR(50) NOT NULL,
    MetricValue DECIMAL(18,2) NOT NULL,
    CONSTRAINT FK_MonthlyMetrics_DimDate FOREIGN KEY (MonthDateKey) REFERENCES Mart.DimDate(DateKey)
);

-- ============================================================
-- BridgeProductWarehouse (simulated allocation)
-- ============================================================
IF OBJECT_ID('Mart.BridgeProductWarehouse', 'U') IS NOT NULL DROP TABLE Mart.BridgeProductWarehouse;
CREATE TABLE Mart.BridgeProductWarehouse (
    ProductSk INT NOT NULL,
    WarehouseId INT NOT NULL,
    AllocationPercent DECIMAL(5,2) NOT NULL,
    IsPrimary BIT NOT NULL DEFAULT 0,
    CONSTRAINT PK_BridgeProductWarehouse PRIMARY KEY (ProductSk, WarehouseId),
    CONSTRAINT FK_Bridge_Product FOREIGN KEY (ProductSk) REFERENCES Mart.DimProduct(ProductSk)
);

-- Simulate: assign each product to a primary warehouse based on ProductId modulo 5 (1-5)
-- Hardcoded warehouse IDs: 1=North,2=South,3=East,4=West,5=Central
INSERT INTO Mart.BridgeProductWarehouse (ProductSk, WarehouseId, AllocationPercent, IsPrimary)
SELECT 
    dp.ProductSk,
    (dp.ProductId % 5) + 1 AS WarehouseId,
    100.0 AS AllocationPercent,
    1 AS IsPrimary
FROM Mart.DimProduct dp;

PRINT 'Mart layer built successfully.';