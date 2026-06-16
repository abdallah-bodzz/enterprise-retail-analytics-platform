/*
====================================================================
01_create_schemas.sql
Purpose: Create Staging, Warehouse, Mart schemas
====================================================================
*/

USE AdventureWorks2022;
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Staging')
    EXEC('CREATE SCHEMA Staging');
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Warehouse')
    EXEC('CREATE SCHEMA Warehouse');
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Mart')
    EXEC('CREATE SCHEMA Mart');
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Control')
    EXEC('CREATE SCHEMA Control');
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'ETL')
    EXEC('CREATE SCHEMA ETL');
GO

-- Verify
SELECT name FROM sys.schemas WHERE name IN ('Staging', 'Warehouse', 'Mart', 'Control', 'ETL');