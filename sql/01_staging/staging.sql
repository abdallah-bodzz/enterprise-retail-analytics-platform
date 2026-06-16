/*
====================================================================
staging.sql
Purpose: Load all staging tables from AdventureWorks OLTP source (idempotent)
====================================================================
*/

USE AdventureWorks2022;
GO

-- ============================================================
-- SalesOrderHeader
-- ============================================================
IF OBJECT_ID('Staging.SalesOrderHeader', 'U') IS NOT NULL DROP TABLE Staging.SalesOrderHeader;
CREATE TABLE Staging.SalesOrderHeader (
    SalesOrderID INT PRIMARY KEY,
    OrderDate DATETIME,
    DueDate DATETIME,
    ShipDate DATETIME,
    Status TINYINT,
    CustomerID INT,
    SalesPersonID INT,
    TerritoryID INT,
    SubTotal MONEY,
    TaxAmt MONEY,
    Freight MONEY,
    TotalDue MONEY,
    LoadDate DATETIME DEFAULT GETDATE(),
    SourceSystem VARCHAR(50) DEFAULT 'AdventureWorks'
);

INSERT INTO Staging.SalesOrderHeader (
    SalesOrderID, OrderDate, DueDate, ShipDate, Status, 
    CustomerID, SalesPersonID, TerritoryID,
    SubTotal, TaxAmt, Freight, TotalDue,
    LoadDate, SourceSystem
)
SELECT 
    SalesOrderID, OrderDate, DueDate, ShipDate, Status, 
    CustomerID, SalesPersonID, TerritoryID,
    SubTotal, TaxAmt, Freight, TotalDue,
    GETDATE(), 'AdventureWorks'
FROM AdventureWorks2022.Sales.SalesOrderHeader;

-- ============================================================
-- SalesOrderDetail
-- ============================================================
IF OBJECT_ID('Staging.SalesOrderDetail', 'U') IS NOT NULL DROP TABLE Staging.SalesOrderDetail;
CREATE TABLE Staging.SalesOrderDetail (
    SalesOrderID INT,
    SalesOrderDetailID INT PRIMARY KEY,
    OrderQty SMALLINT,
    ProductID INT,
    SpecialOfferID INT,
    UnitPrice MONEY,
    UnitPriceDiscount MONEY,
    LineTotal MONEY,
    LoadDate DATETIME DEFAULT GETDATE(),
    SourceSystem VARCHAR(50) DEFAULT 'AdventureWorks'
);

INSERT INTO Staging.SalesOrderDetail (
    SalesOrderID, SalesOrderDetailID, OrderQty, ProductID, SpecialOfferID,
    UnitPrice, UnitPriceDiscount, LineTotal,
    LoadDate, SourceSystem
)
SELECT 
    SalesOrderID, SalesOrderDetailID, OrderQty, ProductID, SpecialOfferID,
    UnitPrice, UnitPriceDiscount, LineTotal,
    GETDATE(), 'AdventureWorks'
FROM AdventureWorks2022.Sales.SalesOrderDetail;

-- ============================================================
-- Product
-- ============================================================
IF OBJECT_ID('Staging.Product', 'U') IS NOT NULL DROP TABLE Staging.Product;
CREATE TABLE Staging.Product (
    ProductID INT PRIMARY KEY,
    Name NVARCHAR(50),
    ProductNumber NVARCHAR(25),
    Color NVARCHAR(15),
    SafetyStockLevel SMALLINT,
    ReorderPoint SMALLINT,
    StandardCost MONEY,
    ListPrice MONEY,
    ProductSubcategoryID INT,
    ModifiedDate DATETIME,
    LoadDate DATETIME DEFAULT GETDATE(),
    SourceSystem VARCHAR(50) DEFAULT 'AdventureWorks'
);

INSERT INTO Staging.Product (
    ProductID, Name, ProductNumber, Color, SafetyStockLevel, ReorderPoint,
    StandardCost, ListPrice, ProductSubcategoryID, ModifiedDate,
    LoadDate, SourceSystem
)
SELECT 
    ProductID, Name, ProductNumber, Color, SafetyStockLevel, ReorderPoint,
    StandardCost, ListPrice, ProductSubcategoryID, ModifiedDate,
    GETDATE(), 'AdventureWorks'
FROM AdventureWorks2022.Production.Product;

-- ============================================================
-- Customer
-- ============================================================
IF OBJECT_ID('Staging.Customer', 'U') IS NOT NULL DROP TABLE Staging.Customer;
CREATE TABLE Staging.Customer (
    CustomerID INT PRIMARY KEY,
    PersonID INT,
    StoreID INT,
    TerritoryID INT,
    ModifiedDate DATETIME,
    LoadDate DATETIME DEFAULT GETDATE(),
    SourceSystem VARCHAR(50) DEFAULT 'AdventureWorks'
);

INSERT INTO Staging.Customer (
    CustomerID, PersonID, StoreID, TerritoryID, ModifiedDate,
    LoadDate, SourceSystem
)
SELECT 
    CustomerID, PersonID, StoreID, TerritoryID, ModifiedDate,
    GETDATE(), 'AdventureWorks'
FROM AdventureWorks2022.Sales.Customer;

-- ============================================================
-- PurchaseOrderHeader
-- ============================================================
IF OBJECT_ID('Staging.PurchaseOrderHeader', 'U') IS NOT NULL DROP TABLE Staging.PurchaseOrderHeader;
CREATE TABLE Staging.PurchaseOrderHeader (
    PurchaseOrderID INT PRIMARY KEY,
    VendorID INT,
    OrderDate DATETIME,
    ShipDate DATETIME,
    Status TINYINT,
    SubTotal MONEY,
    TaxAmt MONEY,
    Freight MONEY,
    TotalDue MONEY,
    LoadDate DATETIME DEFAULT GETDATE(),
    SourceSystem VARCHAR(50) DEFAULT 'AdventureWorks'
);

INSERT INTO Staging.PurchaseOrderHeader (
    PurchaseOrderID, VendorID, OrderDate, ShipDate, Status,
    SubTotal, TaxAmt, Freight, TotalDue,
    LoadDate, SourceSystem
)
SELECT 
    PurchaseOrderID, VendorID, OrderDate, ShipDate, Status,
    SubTotal, TaxAmt, Freight, TotalDue,
    GETDATE(), 'AdventureWorks'
FROM AdventureWorks2022.Purchasing.PurchaseOrderHeader;

-- ============================================================
-- Vendor
-- ============================================================
IF OBJECT_ID('Staging.Vendor', 'U') IS NOT NULL DROP TABLE Staging.Vendor;
CREATE TABLE Staging.Vendor (
    BusinessEntityID INT PRIMARY KEY,
    Name NVARCHAR(50),
    CreditRating TINYINT,
    PreferredVendorStatus BIT,
    ActiveFlag BIT,
    StandardLeadTimeDays INT NULL,
    LoadDate DATETIME DEFAULT GETDATE(),
    SourceSystem VARCHAR(50) DEFAULT 'AdventureWorks'
);

INSERT INTO Staging.Vendor (
    BusinessEntityID, Name, CreditRating, PreferredVendorStatus, ActiveFlag, StandardLeadTimeDays,
    LoadDate, SourceSystem
)
SELECT 
    BusinessEntityID, Name, CreditRating, PreferredVendorStatus, ActiveFlag,
    NULL,
    GETDATE(), 'AdventureWorks'
FROM AdventureWorks2022.Purchasing.Vendor;

-- ============================================================
-- PurchaseOrderDetail (new)
-- ============================================================
IF OBJECT_ID('Staging.PurchaseOrderDetail', 'U') IS NOT NULL DROP TABLE Staging.PurchaseOrderDetail;
CREATE TABLE Staging.PurchaseOrderDetail (
    PurchaseOrderID INT,
    PurchaseOrderDetailID INT PRIMARY KEY,
    DueDate DATETIME,
    OrderQty SMALLINT,
    ProductID INT,
    UnitPrice MONEY,
    ReceivedQty DECIMAL(8,2),
    RejectedQty DECIMAL(8,2),
    StockedQty DECIMAL(8,2),
    ModifiedDate DATETIME,
    LoadDate DATETIME DEFAULT GETDATE(),
    SourceSystem VARCHAR(50) DEFAULT 'AdventureWorks'
);

INSERT INTO Staging.PurchaseOrderDetail (
    PurchaseOrderID, PurchaseOrderDetailID, DueDate, OrderQty, ProductID,
    UnitPrice, ReceivedQty, RejectedQty, StockedQty, ModifiedDate,
    LoadDate, SourceSystem
)
SELECT 
    PurchaseOrderID, PurchaseOrderDetailID, DueDate, OrderQty, ProductID,
    UnitPrice, ReceivedQty, RejectedQty, StockedQty, ModifiedDate,
    GETDATE(), 'AdventureWorks'
FROM AdventureWorks2022.Purchasing.PurchaseOrderDetail;

PRINT 'Staging layer complete.';