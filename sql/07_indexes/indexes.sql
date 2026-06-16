/*
====================================================================
indexes.sql
Purpose: Performance indexes on Mart layer (idempotent, safe for re-runs)
====================================================================
*/

USE AdventureWorks2022;
GO

-- ============================================================
-- Helper: Drop existing clustered index if any
-- ============================================================
DECLARE @clusteredIdx NVARCHAR(200);

-- ============================================================
-- FactSales: clustered on (DateKey, ProductSk)
-- ============================================================
SELECT TOP 1 @clusteredIdx = name FROM sys.indexes 
WHERE object_id = OBJECT_ID('Mart.FactSales') AND type = 1;

IF @clusteredIdx IS NOT NULL
    EXEC('DROP INDEX ' + @clusteredIdx + ' ON Mart.FactSales');

CREATE CLUSTERED INDEX CIX_FactSales_DateKey_Product ON Mart.FactSales(DateKey, ProductSk);

-- Ensure PK is nonclustered
IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('Mart.FactSales') AND is_primary_key = 1 AND type = 1)
BEGIN
    SELECT TOP 1 @clusteredIdx = name FROM sys.indexes 
    WHERE object_id = OBJECT_ID('Mart.FactSales') AND is_primary_key = 1 AND type = 1;
    EXEC('ALTER TABLE Mart.FactSales DROP CONSTRAINT ' + @clusteredIdx);
END

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('Mart.FactSales') AND name = 'PK_FactSales')
    ALTER TABLE Mart.FactSales ADD CONSTRAINT PK_FactSales PRIMARY KEY NONCLUSTERED (SalesOrderDetailId);

-- ============================================================
-- FactPurchases: clustered on (DateKey)
-- ============================================================
SELECT TOP 1 @clusteredIdx = name FROM sys.indexes 
WHERE object_id = OBJECT_ID('Mart.FactPurchases') AND type = 1;

IF @clusteredIdx IS NOT NULL
    EXEC('DROP INDEX ' + @clusteredIdx + ' ON Mart.FactPurchases');

CREATE CLUSTERED INDEX CIX_FactPurchases_DateKey ON Mart.FactPurchases(DateKey);

IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('Mart.FactPurchases') AND is_primary_key = 1 AND type = 1)
BEGIN
    SELECT TOP 1 @clusteredIdx = name FROM sys.indexes 
    WHERE object_id = OBJECT_ID('Mart.FactPurchases') AND is_primary_key = 1 AND type = 1;
    EXEC('ALTER TABLE Mart.FactPurchases DROP CONSTRAINT ' + @clusteredIdx);
END

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('Mart.FactPurchases') AND name = 'PK_FactPurchases')
    ALTER TABLE Mart.FactPurchases ADD CONSTRAINT PK_FactPurchases PRIMARY KEY NONCLUSTERED (PurchaseOrderDetailId);

-- ============================================================
-- Non-clustered indexes for common filters and joins
-- ============================================================
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('Mart.FactSales') AND name = 'IX_FactSales_Customer_Date')
    CREATE INDEX IX_FactSales_Customer_Date ON Mart.FactSales(CustomerSk, DateKey) INCLUDE (LineTotal, GrossMargin);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('Mart.FactSales') AND name = 'IX_FactSales_Product_Date')
    CREATE INDEX IX_FactSales_Product_Date ON Mart.FactSales(ProductSk, DateKey) INCLUDE (OrderQty, LineTotal);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('Mart.FactSales') AND name = 'IX_FactSales_Promotion')
    CREATE INDEX IX_FactSales_Promotion ON Mart.FactSales(PromotionId) WHERE PromotionId IS NOT NULL;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('Mart.FactPurchases') AND name = 'IX_FactPurchases_Supplier_Date')
    CREATE INDEX IX_FactPurchases_Supplier_Date ON Mart.FactPurchases(SupplierSk, DateKey) INCLUDE (LineTotal, ReceivedQty);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('Mart.FactPurchases') AND name = 'IX_FactPurchases_Product_Date')
    CREATE INDEX IX_FactPurchases_Product_Date ON Mart.FactPurchases(ProductSk, DateKey) INCLUDE (OrderQty, ReceivedQty);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('Mart.DimDate') AND name = 'IX_DimDate_Year_Month')
    CREATE INDEX IX_DimDate_Year_Month ON Mart.DimDate(Year, Month) INCLUDE (FullDate, Quarter);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('Mart.BridgeProductWarehouse') AND name = 'IX_Bridge_ProductWarehouse_Warehouse')
    CREATE INDEX IX_Bridge_ProductWarehouse_Warehouse ON Mart.BridgeProductWarehouse(WarehouseId) INCLUDE (AllocationPercent, IsPrimary);

-- ============================================================
-- DimWarehouse (if table exists)
-- ============================================================
IF OBJECT_ID('Mart.DimWarehouse', 'U') IS NOT NULL 
    AND NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('Mart.DimWarehouse') AND name = 'IX_DimWarehouse_Id')
BEGIN
    CREATE INDEX IX_DimWarehouse_Id ON Mart.DimWarehouse(WarehouseId);
    
    IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Bridge_DimWarehouse')
        ALTER TABLE Mart.BridgeProductWarehouse ADD CONSTRAINT FK_Bridge_DimWarehouse FOREIGN KEY (WarehouseId) REFERENCES Mart.DimWarehouse(WarehouseId);
END

PRINT 'All indexes created successfully.';