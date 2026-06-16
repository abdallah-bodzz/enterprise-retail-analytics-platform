/*
================================================================================
warehouse.sql
Purpose: Build cleaned, historized dimension and fact tables (Warehouse layer)
Version: 3.0 (with ProductSk in snapshot, 100k numbers table)
================================================================================
*/

USE AdventureWorks2022;
GO

BEGIN TRANSACTION;
BEGIN TRY

-- ============================================================
-- 1. DimDate (2011-2026) using 100k numbers table
-- ============================================================
IF OBJECT_ID('Warehouse.DimDate', 'U') IS NOT NULL DROP TABLE Warehouse.DimDate;
CREATE TABLE Warehouse.DimDate (
    DateKey INT PRIMARY KEY,
    FullDate DATE NOT NULL,
    Year INT NOT NULL,
    Quarter INT NOT NULL,
    Month INT NOT NULL,
    MonthName VARCHAR(10) NOT NULL,
    Day INT NOT NULL,
    DayOfWeek INT NOT NULL,
    DayName VARCHAR(10) NOT NULL,
    WeekNumber INT NOT NULL,
    IsWeekend BIT NOT NULL
);

WITH N AS (
    SELECT 0 AS n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
    UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9
)
SELECT ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS Number
INTO #Numbers
FROM N N1, N N2, N N3, N N4, N N5;  -- 100,000 rows (5 digits)

INSERT INTO Warehouse.DimDate (DateKey, FullDate, Year, Quarter, Month, MonthName, Day, DayOfWeek, DayName, WeekNumber, IsWeekend)
SELECT 
    CAST(FORMAT(DateValue, 'yyyyMMdd') AS INT),
    DateValue,
    YEAR(DateValue),
    DATEPART(QUARTER, DateValue),
    MONTH(DateValue),
    DATENAME(MONTH, DateValue),
    DAY(DateValue),
    DATEPART(WEEKDAY, DateValue),
    DATENAME(WEEKDAY, DateValue),
    DATEPART(WEEK, DateValue),
    CASE WHEN DATEPART(WEEKDAY, DateValue) IN (1, 7) THEN 1 ELSE 0 END
FROM (
    SELECT DATEADD(DAY, Number, '2011-01-01') AS DateValue
    FROM #Numbers
    WHERE DATEADD(DAY, Number, '2011-01-01') <= '2026-12-31'
) d
OPTION (MAXRECURSION 0);

DROP TABLE #Numbers;

-- ============================================================
-- 2. DimCustomer (SCD Type 2)
-- ============================================================
IF OBJECT_ID('Warehouse.DimCustomer', 'U') IS NOT NULL DROP TABLE Warehouse.DimCustomer;
CREATE TABLE Warehouse.DimCustomer (
    CustomerSk INT IDENTITY(1,1) PRIMARY KEY,
    CustomerId INT NOT NULL,
    CustomerName VARCHAR(100),
    TerritoryId INT,
    TerritoryName VARCHAR(50),
    CustomerType VARCHAR(20),
    ValidFrom DATETIME NOT NULL,
    ValidTo DATETIME NOT NULL,
    IsCurrent BIT NOT NULL DEFAULT 1
);

INSERT INTO Warehouse.DimCustomer (CustomerId, CustomerName, TerritoryId, TerritoryName, CustomerType, ValidFrom, ValidTo, IsCurrent)
SELECT 
    c.CustomerID,
    COALESCE(p.FirstName + ' ' + p.LastName, s.Name) AS CustomerName,
    c.TerritoryID,
    t.Name AS TerritoryName,
    CASE WHEN p.BusinessEntityID IS NOT NULL THEN 'Person' ELSE 'Store' END AS CustomerType,
    c.ModifiedDate,
    '9999-12-31',
    1
FROM Staging.Customer c
LEFT JOIN AdventureWorks2022.Person.Person p ON c.PersonID = p.BusinessEntityID
LEFT JOIN AdventureWorks2022.Sales.Store s ON c.StoreID = s.BusinessEntityID
LEFT JOIN AdventureWorks2022.Sales.SalesTerritory t ON c.TerritoryID = t.TerritoryID;

-- ============================================================
-- 3. DimProduct (SCD Type 2)
-- ============================================================
IF OBJECT_ID('Warehouse.DimProduct', 'U') IS NOT NULL DROP TABLE Warehouse.DimProduct;
CREATE TABLE Warehouse.DimProduct (
    ProductSk INT IDENTITY(1,1) PRIMARY KEY,
    ProductId INT NOT NULL,
    ProductNumber NVARCHAR(25),
    ProductName NVARCHAR(50),
    Color NVARCHAR(15),
    StandardCost MONEY,
    ListPrice MONEY,
    ProductCategory NVARCHAR(50),
    ProductSubcategory NVARCHAR(50),
    ValidFrom DATETIME NOT NULL,
    ValidTo DATETIME NOT NULL,
    IsCurrent BIT NOT NULL DEFAULT 1
);

INSERT INTO Warehouse.DimProduct (ProductId, ProductNumber, ProductName, Color, StandardCost, ListPrice, ProductCategory, ProductSubcategory, ValidFrom, ValidTo, IsCurrent)
SELECT 
    p.ProductID,
    p.ProductNumber,
    p.Name,
    ISNULL(p.Color, 'N/A'),
    p.StandardCost,
    p.ListPrice,
    ISNULL(pc.Name, 'Uncategorized'),
    ISNULL(psc.Name, 'Uncategorized'),
    p.ModifiedDate,
    '9999-12-31',
    1
FROM Staging.Product p
LEFT JOIN AdventureWorks2022.Production.ProductSubcategory psc ON p.ProductSubcategoryID = psc.ProductSubcategoryID
LEFT JOIN AdventureWorks2022.Production.ProductCategory pc ON psc.ProductCategoryID = pc.ProductCategoryID;

-- ============================================================
-- 4. DimSupplier (Type 1)
-- ============================================================
IF OBJECT_ID('Warehouse.DimSupplier', 'U') IS NOT NULL DROP TABLE Warehouse.DimSupplier;
CREATE TABLE Warehouse.DimSupplier (
    SupplierSk INT IDENTITY(1,1) PRIMARY KEY,
    SupplierId INT NOT NULL,
    SupplierName NVARCHAR(50),
    CreditRating TINYINT,
    CreditRatingDesc VARCHAR(20),
    PreferredStatus BIT,
    IsActive BIT
);

INSERT INTO Warehouse.DimSupplier (SupplierId, SupplierName, CreditRating, CreditRatingDesc, PreferredStatus, IsActive)
SELECT 
    BusinessEntityID,
    Name,
    CreditRating,
    CASE CreditRating
        WHEN 1 THEN 'Excellent'
        WHEN 2 THEN 'Good'
        WHEN 3 THEN 'Fair'
        WHEN 4 THEN 'Poor'
        WHEN 5 THEN 'Very Poor'
        ELSE 'Unknown'
    END,
    PreferredVendorStatus,
    ActiveFlag
FROM Staging.Vendor;

-- ============================================================
-- 5. FactSales
-- ============================================================
IF OBJECT_ID('Warehouse.FactSales', 'U') IS NOT NULL DROP TABLE Warehouse.FactSales;
CREATE TABLE Warehouse.FactSales (
    FactSalesId INT IDENTITY(1,1) PRIMARY KEY,
    SalesOrderId INT NOT NULL,
    SalesOrderDetailId INT NOT NULL,
    DateKey INT NOT NULL,
    CustomerSk INT NOT NULL,
    ProductSk INT NOT NULL,
    TerritoryId INT NULL,
    OrderQty INT NOT NULL,
    UnitPrice MONEY NOT NULL,
    UnitPriceDiscount MONEY NOT NULL,
    LineTotal MONEY NOT NULL,
    StandardCost MONEY NOT NULL,
    CostTotal MONEY NOT NULL,
    GrossMargin MONEY NOT NULL,
    SpecialOfferID INT NULL
);

INSERT INTO Warehouse.FactSales (
    SalesOrderId, SalesOrderDetailId, DateKey, CustomerSk, ProductSk, TerritoryId,
    OrderQty, UnitPrice, UnitPriceDiscount, LineTotal, StandardCost, CostTotal, GrossMargin, SpecialOfferID
)
SELECT 
    sod.SalesOrderID,
    sod.SalesOrderDetailID,
    dd.DateKey,
    dc.CustomerSk,
    dp.ProductSk,
    soh.TerritoryID,
    sod.OrderQty,
    sod.UnitPrice,
    sod.UnitPriceDiscount,
    sod.LineTotal,
    dp.StandardCost,
    (sod.OrderQty * dp.StandardCost) AS CostTotal,
    (sod.LineTotal - (sod.OrderQty * dp.StandardCost)) AS GrossMargin,
    sod.SpecialOfferID
FROM Staging.SalesOrderDetail sod
INNER JOIN Staging.SalesOrderHeader soh ON sod.SalesOrderID = soh.SalesOrderID
INNER JOIN Warehouse.DimDate dd ON CAST(FORMAT(soh.OrderDate, 'yyyyMMdd') AS INT) = dd.DateKey
INNER JOIN Warehouse.DimCustomer dc ON soh.CustomerID = dc.CustomerId AND dc.IsCurrent = 1
INNER JOIN Warehouse.DimProduct dp ON sod.ProductID = dp.ProductId AND dp.IsCurrent = 1;

-- ============================================================
-- 6. FactPurchases (line-item grain)
-- ============================================================
IF OBJECT_ID('Warehouse.FactPurchases', 'U') IS NOT NULL DROP TABLE Warehouse.FactPurchases;
CREATE TABLE Warehouse.FactPurchases (
    FactPurchaseId INT IDENTITY(1,1) PRIMARY KEY,
    PurchaseOrderId INT NOT NULL,
    PurchaseOrderDetailId INT NOT NULL,
    DateKey INT NOT NULL,
    SupplierSk INT NOT NULL,
    ProductSk INT NOT NULL,
    OrderQty INT NOT NULL,
    UnitPrice MONEY NOT NULL,
    ReceivedQty DECIMAL(8,2),
    RejectedQty DECIMAL(8,2),
    LineTotal AS (OrderQty * UnitPrice),
    Status TINYINT,
    ShipDate DATETIME NULL
);

INSERT INTO Warehouse.FactPurchases (
    PurchaseOrderId, PurchaseOrderDetailId, DateKey, SupplierSk, ProductSk,
    OrderQty, UnitPrice, ReceivedQty, RejectedQty, Status, ShipDate
)
SELECT 
    poh.PurchaseOrderID,
    pod.PurchaseOrderDetailID,
    dd.DateKey,
    ds.SupplierSk,
    dp.ProductSk,
    pod.OrderQty,
    pod.UnitPrice,
    pod.ReceivedQty,
    pod.RejectedQty,
    poh.Status,
    poh.ShipDate
FROM Staging.PurchaseOrderDetail pod
INNER JOIN Staging.PurchaseOrderHeader poh ON pod.PurchaseOrderID = poh.PurchaseOrderID
INNER JOIN Warehouse.DimDate dd ON CAST(FORMAT(poh.OrderDate, 'yyyyMMdd') AS INT) = dd.DateKey
INNER JOIN Warehouse.DimSupplier ds ON poh.VendorID = ds.SupplierId
INNER JOIN Warehouse.DimProduct dp ON pod.ProductID = dp.ProductId AND dp.IsCurrent = 1;

-- ============================================================
-- 7. InventorySnapshot (using ProductSk, not ProductId)
-- ============================================================
IF OBJECT_ID('Warehouse.InventorySnapshot', 'U') IS NOT NULL DROP TABLE Warehouse.InventorySnapshot;
CREATE TABLE Warehouse.InventorySnapshot (
    SnapshotId INT IDENTITY(1,1) PRIMARY KEY,
    SnapshotDate DATE NOT NULL,
    ProductSk INT NOT NULL,
    OnHandQuantity INT NOT NULL,
    SafetyStockLevel INT NOT NULL,
    ReorderPoint INT NOT NULL
);

WITH LastSales AS (
    SELECT 
        sod.ProductID,
        SUM(sod.OrderQty) AS TotalSoldLast30
    FROM Staging.SalesOrderDetail sod
    INNER JOIN Staging.SalesOrderHeader soh ON sod.SalesOrderID = soh.SalesOrderID
    WHERE soh.OrderDate >= DATEADD(DAY, -30, (SELECT MAX(OrderDate) FROM Staging.SalesOrderHeader))
    GROUP BY sod.ProductID
)
INSERT INTO Warehouse.InventorySnapshot (SnapshotDate, ProductSk, OnHandQuantity, SafetyStockLevel, ReorderPoint)
SELECT 
    (SELECT MAX(OrderDate) FROM Staging.SalesOrderHeader) AS SnapshotDate,
    dp.ProductSk,
    ISNULL(i.Quantity, p.SafetyStockLevel * 2) AS OnHandQuantity,
    p.SafetyStockLevel,
    p.ReorderPoint
FROM Staging.Product p
INNER JOIN Warehouse.DimProduct dp ON p.ProductID = dp.ProductId AND dp.IsCurrent = 1
LEFT JOIN AdventureWorks2022.Production.ProductInventory i ON p.ProductID = i.ProductID AND i.LocationID = 1
LEFT JOIN LastSales ls ON p.ProductID = ls.ProductID;

-- ============================================================
-- 8. SupplierPerformance (with DateKeys)
-- ============================================================
IF OBJECT_ID('Warehouse.SupplierPerformance', 'U') IS NOT NULL DROP TABLE Warehouse.SupplierPerformance;
CREATE TABLE Warehouse.SupplierPerformance (
    PerformanceId INT IDENTITY(1,1) PRIMARY KEY,
    SupplierId INT NOT NULL,
    OrderDate DATE NOT NULL,
    OrderDateKey INT NOT NULL,
    ExpectedDeliveryDate DATE NOT NULL,
    ExpectedDateKey INT NOT NULL,
    ActualDeliveryDate DATE NULL,
    ActualDateKey INT NULL,
    IsOnTime BIT NULL,
    LeadTimeDays INT NULL,
    OrderValue MONEY NOT NULL
);

INSERT INTO Warehouse.SupplierPerformance (
    SupplierId, OrderDate, OrderDateKey, ExpectedDeliveryDate, ExpectedDateKey,
    ActualDeliveryDate, ActualDateKey, IsOnTime, LeadTimeDays, OrderValue
)
SELECT 
    VendorID,
    CAST(OrderDate AS DATE) AS OrderDate,
    CAST(FORMAT(OrderDate, 'yyyyMMdd') AS INT),
    DATEADD(DAY, ISNULL(v.StandardLeadTimeDays, 7), OrderDate) AS ExpectedDeliveryDate,
    CAST(FORMAT(DATEADD(DAY, ISNULL(v.StandardLeadTimeDays, 7), OrderDate), 'yyyyMMdd') AS INT),
    CAST(ShipDate AS DATE) AS ActualDeliveryDate,
    CASE WHEN ShipDate IS NOT NULL THEN CAST(FORMAT(ShipDate, 'yyyyMMdd') AS INT) ELSE NULL END,
    CASE 
        WHEN ShipDate IS NULL THEN NULL
        WHEN ShipDate <= DATEADD(DAY, ISNULL(v.StandardLeadTimeDays, 7), OrderDate) THEN 1
        ELSE 0
    END AS IsOnTime,
    CASE 
        WHEN ShipDate IS NULL THEN NULL
        ELSE DATEDIFF(DAY, OrderDate, ShipDate)
    END AS LeadTimeDays,
    TotalDue
FROM Staging.PurchaseOrderHeader poh
LEFT JOIN Staging.Vendor v ON poh.VendorID = v.BusinessEntityID
WHERE OrderDate IS NOT NULL;

COMMIT TRANSACTION;
PRINT 'Warehouse layer committed successfully.';

END TRY
BEGIN CATCH
    ROLLBACK TRANSACTION;
    THROW;
END CATCH;