/*
====================================================================
02a_add_constraints.sql
Purpose: Add foreign keys, unique constraints, and performance indexes to Warehouse layer
Version: Idempotent – drops existing objects before recreating
====================================================================
*/

USE AdventureWorks2022;
GO

-- ============================================================
-- Drop foreign keys (if they exist) – must happen before dropping referenced constraints
-- ============================================================
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_SupplierPerformance_Supplier')
    ALTER TABLE Warehouse.SupplierPerformance DROP CONSTRAINT FK_SupplierPerformance_Supplier;

IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_SupplierPerformance_OrderDate')
    ALTER TABLE Warehouse.SupplierPerformance DROP CONSTRAINT FK_SupplierPerformance_OrderDate;

IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_SupplierPerformance_ExpectedDate')
    ALTER TABLE Warehouse.SupplierPerformance DROP CONSTRAINT FK_SupplierPerformance_ExpectedDate;

IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_SupplierPerformance_ActualDate')
    ALTER TABLE Warehouse.SupplierPerformance DROP CONSTRAINT FK_SupplierPerformance_ActualDate;

IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_FactSales_DimCustomer')
    ALTER TABLE Warehouse.FactSales DROP CONSTRAINT FK_FactSales_DimCustomer;

IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_FactSales_DimProduct')
    ALTER TABLE Warehouse.FactSales DROP CONSTRAINT FK_FactSales_DimProduct;

IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_FactSales_DimDate')
    ALTER TABLE Warehouse.FactSales DROP CONSTRAINT FK_FactSales_DimDate;

IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_FactPurchases_DimSupplier')
    ALTER TABLE Warehouse.FactPurchases DROP CONSTRAINT FK_FactPurchases_DimSupplier;

IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_FactPurchases_DimProduct')
    ALTER TABLE Warehouse.FactPurchases DROP CONSTRAINT FK_FactPurchases_DimProduct;

IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_FactPurchases_DimDate')
    ALTER TABLE Warehouse.FactPurchases DROP CONSTRAINT FK_FactPurchases_DimDate;

IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Inventory_DimProduct')
    ALTER TABLE Warehouse.InventorySnapshot DROP CONSTRAINT FK_Inventory_DimProduct;

-- ============================================================
-- Drop unique constraints / indexes (if they exist)
-- ============================================================
DROP INDEX IF EXISTS UQ_DimCustomer_Current ON Warehouse.DimCustomer;
DROP INDEX IF EXISTS UQ_DimProduct_Current ON Warehouse.DimProduct;

IF EXISTS (SELECT 1 FROM sys.key_constraints WHERE name = 'UQ_DimSupplier_SupplierId')
    ALTER TABLE Warehouse.DimSupplier DROP CONSTRAINT UQ_DimSupplier_SupplierId;

-- ============================================================
-- Drop covering indexes (if they exist)
-- ============================================================
DROP INDEX IF EXISTS IX_DimCustomer_Id_Current ON Warehouse.DimCustomer;
DROP INDEX IF EXISTS IX_DimProduct_Id_Current ON Warehouse.DimProduct;
DROP INDEX IF EXISTS IX_DimSupplier_Id ON Warehouse.DimSupplier;

-- ============================================================
-- Create SCD2 unique indexes (filtered for current rows only)
-- ============================================================
CREATE UNIQUE NONCLUSTERED INDEX UQ_DimCustomer_Current ON Warehouse.DimCustomer(CustomerId, IsCurrent) WHERE IsCurrent = 1;
CREATE UNIQUE NONCLUSTERED INDEX UQ_DimProduct_Current ON Warehouse.DimProduct(ProductId, IsCurrent) WHERE IsCurrent = 1;

-- ============================================================
-- Create unique constraint on DimSupplier.SupplierId (required for FK)
-- ============================================================
ALTER TABLE Warehouse.DimSupplier ADD CONSTRAINT UQ_DimSupplier_SupplierId UNIQUE (SupplierId);

-- ============================================================
-- Create foreign keys
-- ============================================================
-- FactSales
ALTER TABLE Warehouse.FactSales ADD CONSTRAINT FK_FactSales_DimCustomer FOREIGN KEY (CustomerSk) REFERENCES Warehouse.DimCustomer(CustomerSk);
ALTER TABLE Warehouse.FactSales ADD CONSTRAINT FK_FactSales_DimProduct FOREIGN KEY (ProductSk) REFERENCES Warehouse.DimProduct(ProductSk);
ALTER TABLE Warehouse.FactSales ADD CONSTRAINT FK_FactSales_DimDate FOREIGN KEY (DateKey) REFERENCES Warehouse.DimDate(DateKey);

-- FactPurchases
ALTER TABLE Warehouse.FactPurchases ADD CONSTRAINT FK_FactPurchases_DimSupplier FOREIGN KEY (SupplierSk) REFERENCES Warehouse.DimSupplier(SupplierSk);
ALTER TABLE Warehouse.FactPurchases ADD CONSTRAINT FK_FactPurchases_DimProduct FOREIGN KEY (ProductSk) REFERENCES Warehouse.DimProduct(ProductSk);
ALTER TABLE Warehouse.FactPurchases ADD CONSTRAINT FK_FactPurchases_DimDate FOREIGN KEY (DateKey) REFERENCES Warehouse.DimDate(DateKey);

-- InventorySnapshot
ALTER TABLE Warehouse.InventorySnapshot ADD CONSTRAINT FK_Inventory_DimProduct FOREIGN KEY (ProductSk) REFERENCES Warehouse.DimProduct(ProductSk);

-- SupplierPerformance (all DateKey FKs)
ALTER TABLE Warehouse.SupplierPerformance ADD CONSTRAINT FK_SupplierPerformance_Supplier FOREIGN KEY (SupplierId) REFERENCES Warehouse.DimSupplier(SupplierId);
ALTER TABLE Warehouse.SupplierPerformance ADD CONSTRAINT FK_SupplierPerformance_OrderDate FOREIGN KEY (OrderDateKey) REFERENCES Warehouse.DimDate(DateKey);
ALTER TABLE Warehouse.SupplierPerformance ADD CONSTRAINT FK_SupplierPerformance_ExpectedDate FOREIGN KEY (ExpectedDateKey) REFERENCES Warehouse.DimDate(DateKey);
ALTER TABLE Warehouse.SupplierPerformance ADD CONSTRAINT FK_SupplierPerformance_ActualDate FOREIGN KEY (ActualDateKey) REFERENCES Warehouse.DimDate(DateKey);

-- ============================================================
-- Create covering indexes for ETL performance
-- ============================================================
CREATE INDEX IX_DimCustomer_Id_Current ON Warehouse.DimCustomer(CustomerId, IsCurrent) INCLUDE (CustomerSk);
CREATE INDEX IX_DimProduct_Id_Current ON Warehouse.DimProduct(ProductId, IsCurrent) INCLUDE (ProductSk);
CREATE INDEX IX_DimSupplier_Id ON Warehouse.DimSupplier(SupplierId) INCLUDE (SupplierSk);

PRINT 'Constraints and indexes added to Warehouse layer (idempotent).';