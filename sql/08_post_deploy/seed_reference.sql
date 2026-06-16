/*
====================================================================
seed_warehouse.sql
Purpose: Create DimWarehouse dimension and populate with standard locations
====================================================================
*/

USE AdventureWorks2022;
GO

IF OBJECT_ID('Mart.DimWarehouse', 'U') IS NOT NULL DROP TABLE Mart.DimWarehouse;
CREATE TABLE Mart.DimWarehouse (
    WarehouseId INT PRIMARY KEY,
    WarehouseName VARCHAR(50),
    Location VARCHAR(50)
);

INSERT INTO Mart.DimWarehouse (WarehouseId, WarehouseName, Location) VALUES
    (1, 'North DC', 'Seattle'),
    (2, 'South DC', 'Atlanta'),
    (3, 'East DC', 'Newark'),
    (4, 'West DC', 'Los Angeles'),
    (5, 'Central DC', 'Chicago');

PRINT 'DimWarehouse seeded.';