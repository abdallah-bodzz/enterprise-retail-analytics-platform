# Complete Refactored Schema Diagram – Production Ready

## Layer Summary

| Layer | Purpose | Tables | Key Characteristics |
|-------|---------|--------|---------------------|
| **Staging** | Raw copy from source | 7 | No FKs, idempotent (DROP/CREATE), audit columns |
| **Warehouse** | Cleaned, historized SCD2 | 8 | FKs, unique constraints on current rows, DateKeys |
| **Mart** | Star schema for reporting | 11 + 4 views | Clustered on date keys, self-contained, no warehouse dependencies |

---

## 1. Staging Layer (Source-aligned, no constraints)

### Staging.SalesOrderHeader
| Column | Type | Nullable | PK |
|--------|------|----------|-----|
| SalesOrderID | INT | NOT NULL | ✓ |
| OrderDate | DATETIME | NULL | |
| DueDate | DATETIME | NULL | |
| ShipDate | DATETIME | NULL | |
| Status | TINYINT | NULL | |
| CustomerID | INT | NULL | |
| SalesPersonID | INT | NULL | |
| TerritoryID | INT | NULL | |
| SubTotal | MONEY | NULL | |
| TaxAmt | MONEY | NULL | |
| Freight | MONEY | NULL | |
| TotalDue | MONEY | NULL | |
| LoadDate | DATETIME | DEFAULT(GETDATE()) | |
| SourceSystem | VARCHAR(50) | DEFAULT('AdventureWorks') | |

### Staging.SalesOrderDetail
| Column | Type | Nullable | PK |
|--------|------|----------|-----|
| SalesOrderID | INT | NULL | |
| SalesOrderDetailID | INT | NOT NULL | ✓ |
| OrderQty | SMALLINT | NULL | |
| ProductID | INT | NULL | |
| SpecialOfferID | INT | NULL | |
| UnitPrice | MONEY | NULL | |
| UnitPriceDiscount | MONEY | NULL | |
| LineTotal | MONEY | NULL | |
| LoadDate | DATETIME | DEFAULT(GETDATE()) | |
| SourceSystem | VARCHAR(50) | DEFAULT('AdventureWorks') | |

### Staging.Product
| Column | Type | Nullable | PK |
|--------|------|----------|-----|
| ProductID | INT | NOT NULL | ✓ |
| Name | NVARCHAR(50) | NULL | |
| ProductNumber | NVARCHAR(25) | NULL | |
| Color | NVARCHAR(15) | NULL | |
| SafetyStockLevel | SMALLINT | NULL | |
| ReorderPoint | SMALLINT | NULL | |
| StandardCost | MONEY | NULL | |
| ListPrice | MONEY | NULL | |
| ProductSubcategoryID | INT | NULL | |
| ModifiedDate | DATETIME | NULL | |
| LoadDate | DATETIME | DEFAULT(GETDATE()) | |
| SourceSystem | VARCHAR(50) | DEFAULT('AdventureWorks') | |

### Staging.Customer
| Column | Type | Nullable | PK |
|--------|------|----------|-----|
| CustomerID | INT | NOT NULL | ✓ |
| PersonID | INT | NULL | |
| StoreID | INT | NULL | |
| TerritoryID | INT | NULL | |
| ModifiedDate | DATETIME | NULL | |
| LoadDate | DATETIME | DEFAULT(GETDATE()) | |
| SourceSystem | VARCHAR(50) | DEFAULT('AdventureWorks') | |

### Staging.PurchaseOrderHeader
| Column | Type | Nullable | PK |
|--------|------|----------|-----|
| PurchaseOrderID | INT | NOT NULL | ✓ |
| VendorID | INT | NULL | |
| OrderDate | DATETIME | NULL | |
| ShipDate | DATETIME | NULL | |
| Status | TINYINT | NULL | |
| SubTotal | MONEY | NULL | |
| TaxAmt | MONEY | NULL | |
| Freight | MONEY | NULL | |
| TotalDue | MONEY | NULL | |
| LoadDate | DATETIME | DEFAULT(GETDATE()) | |
| SourceSystem | VARCHAR(50) | DEFAULT('AdventureWorks') | |

### Staging.PurchaseOrderDetail
| Column | Type | Nullable | PK |
|--------|------|----------|-----|
| PurchaseOrderID | INT | NULL | |
| PurchaseOrderDetailID | INT | NOT NULL | ✓ |
| DueDate | DATETIME | NULL | |
| OrderQty | SMALLINT | NULL | |
| ProductID | INT | NULL | |
| UnitPrice | MONEY | NULL | |
| ReceivedQty | DECIMAL(8,2) | NULL | |
| RejectedQty | DECIMAL(8,2) | NULL | |
| StockedQty | DECIMAL(8,2) | NULL | |
| ModifiedDate | DATETIME | NULL | |
| LoadDate | DATETIME | DEFAULT(GETDATE()) | |
| SourceSystem | VARCHAR(50) | DEFAULT('AdventureWorks') | |

### Staging.Vendor
| Column | Type | Nullable | PK |
|--------|------|----------|-----|
| BusinessEntityID | INT | NOT NULL | ✓ |
| Name | NVARCHAR(50) | NULL | |
| CreditRating | TINYINT | NULL | |
| PreferredVendorStatus | BIT | NULL | |
| ActiveFlag | BIT | NULL | |
| StandardLeadTimeDays | INT | NULL | |
| LoadDate | DATETIME | DEFAULT(GETDATE()) | |
| SourceSystem | VARCHAR(50) | DEFAULT('AdventureWorks') | |

---

## 2. Warehouse Layer (SCD2, FKs, DateKeys)

### Warehouse.DimDate
| Column | Type | Nullable | PK | FK |
|--------|------|----------|-----|-----|
| DateKey | INT | NOT NULL | ✓ | |
| FullDate | DATE | NOT NULL | | |
| Year | INT | NOT NULL | | |
| Quarter | INT | NOT NULL | | |
| Month | INT | NOT NULL | | |
| MonthName | VARCHAR(10) | NOT NULL | | |
| Day | INT | NOT NULL | | |
| DayOfWeek | INT | NOT NULL | | |
| DayName | VARCHAR(10) | NOT NULL | | |
| WeekNumber | INT | NOT NULL | | |
| IsWeekend | BIT | NOT NULL | | |

### Warehouse.DimCustomer (SCD2)
| Column | Type | Nullable | PK | Unique constraint |
|--------|------|----------|-----|-------------------|
| CustomerSk | INT IDENTITY | NOT NULL | ✓ | |
| CustomerId | INT | NOT NULL | | (CustomerId, IsCurrent) unique where IsCurrent=1 |
| CustomerName | VARCHAR(100) | NULL | | |
| TerritoryId | INT | NULL | | |
| TerritoryName | VARCHAR(50) | NULL | | |
| CustomerType | VARCHAR(20) | NULL | | |
| ValidFrom | DATETIME | NOT NULL | | |
| ValidTo | DATETIME | NOT NULL | | |
| IsCurrent | BIT | NOT NULL DEFAULT 1 | | |

### Warehouse.DimProduct (SCD2)
| Column | Type | Nullable | PK | Unique constraint |
|--------|------|----------|-----|-------------------|
| ProductSk | INT IDENTITY | NOT NULL | ✓ | |
| ProductId | INT | NOT NULL | | (ProductId, IsCurrent) unique where IsCurrent=1 |
| ProductNumber | NVARCHAR(25) | NULL | | |
| ProductName | NVARCHAR(50) | NULL | | |
| Color | NVARCHAR(15) | NULL | | |
| StandardCost | MONEY | NULL | | |
| ListPrice | MONEY | NULL | | |
| ProductCategory | NVARCHAR(50) | NULL | | |
| ProductSubcategory | NVARCHAR(50) | NULL | | |
| ValidFrom | DATETIME | NOT NULL | | |
| ValidTo | DATETIME | NOT NULL | | |
| IsCurrent | BIT | NOT NULL DEFAULT 1 | | |

### Warehouse.DimSupplier (Type 1)
| Column | Type | Nullable | PK |
|--------|------|----------|-----|
| SupplierSk | INT IDENTITY | NOT NULL | ✓ |
| SupplierId | INT | NOT NULL | |
| SupplierName | NVARCHAR(50) | NULL | |
| CreditRating | TINYINT | NULL | |
| CreditRatingDesc | VARCHAR(20) | NULL | |
| PreferredStatus | BIT | NULL | |
| IsActive | BIT | NULL | |

### Warehouse.FactSales
| Column | Type | Nullable | PK | FK |
|--------|------|----------|-----|-----|
| FactSalesId | INT IDENTITY | NOT NULL | ✓ | |
| SalesOrderId | INT | NOT NULL | | |
| SalesOrderDetailId | INT | NOT NULL | | |
| DateKey | INT | NOT NULL | | → DimDate.DateKey |
| CustomerSk | INT | NOT NULL | | → DimCustomer.CustomerSk |
| ProductSk | INT | NOT NULL | | → DimProduct.ProductSk |
| TerritoryId | INT | NULL | | (no FK, used for denormalization) |
| OrderQty | INT | NOT NULL | | |
| UnitPrice | MONEY | NOT NULL | | |
| UnitPriceDiscount | MONEY | NOT NULL | | |
| LineTotal | MONEY | NOT NULL | | |
| StandardCost | MONEY | NOT NULL | | |
| CostTotal | MONEY | NOT NULL | | |
| GrossMargin | MONEY | NOT NULL | | |
| SpecialOfferID | INT | NULL | | (no FK in warehouse) |

### Warehouse.FactPurchases (line-item grain)
| Column | Type | Nullable | PK | FK |
|--------|------|----------|-----|-----|
| FactPurchaseId | INT IDENTITY | NOT NULL | ✓ | |
| PurchaseOrderId | INT | NOT NULL | | |
| PurchaseOrderDetailId | INT | NOT NULL | | |
| DateKey | INT | NOT NULL | | → DimDate.DateKey |
| SupplierSk | INT | NOT NULL | | → DimSupplier.SupplierSk |
| ProductSk | INT | NOT NULL | | → DimProduct.ProductSk |
| OrderQty | INT | NOT NULL | | |
| UnitPrice | MONEY | NOT NULL | | |
| ReceivedQty | DECIMAL(8,2) | NULL | | |
| RejectedQty | DECIMAL(8,2) | NULL | | |
| LineTotal | MONEY | computed (OrderQty * UnitPrice) | | |
| Status | TINYINT | NULL | | |
| ShipDate | DATETIME | NULL | | |

### Warehouse.InventorySnapshot (point-in-time)
| Column | Type | Nullable | PK | FK |
|--------|------|----------|-----|-----|
| SnapshotId | INT IDENTITY | NOT NULL | ✓ | |
| SnapshotDate | DATE | NOT NULL | | |
| ProductSk | INT | NOT NULL | | → DimProduct.ProductSk |
| OnHandQuantity | INT | NOT NULL | | |
| SafetyStockLevel | INT | NOT NULL | | |
| ReorderPoint | INT | NOT NULL | | |

### Warehouse.SupplierPerformance
| Column | Type | Nullable | PK | FK |
|--------|------|----------|-----|-----|
| PerformanceId | INT IDENTITY | NOT NULL | ✓ | |
| SupplierId | INT | NOT NULL | | → DimSupplier.SupplierId |
| OrderDate | DATE | NOT NULL | | |
| OrderDateKey | INT | NOT NULL | | → DimDate.DateKey |
| ExpectedDeliveryDate | DATE | NOT NULL | | |
| ExpectedDateKey | INT | NOT NULL | | → DimDate.DateKey |
| ActualDeliveryDate | DATE | NULL | | |
| ActualDateKey | INT | NULL | | → DimDate.DateKey (nullable) |
| IsOnTime | BIT | NULL | | |
| LeadTimeDays | INT | NULL | | |
| OrderValue | MONEY | NOT NULL | | |

---

## 3. Mart Layer (Star schema, current-state, self-contained)

### Mart.DimDate (copy from warehouse)
| Column | Type | PK | FK |
|--------|------|-----|-----|
| DateKey | INT | ✓ | |
| FullDate | DATE | | |
| Year | INT | | |
| Quarter | INT | | |
| Month | INT | | |
| MonthName | VARCHAR(10) | | |
| Day | INT | | |
| DayOfWeek | INT | | |
| DayName | VARCHAR(10) | | |
| WeekNumber | INT | | |
| IsWeekend | BIT | | |

### Mart.DimCustomer (current only)
| Column | Type | PK |
|--------|------|-----|
| CustomerSk | INT | ✓ |
| CustomerId | INT | |
| CustomerName | VARCHAR(100) | |
| TerritoryId | INT | |
| TerritoryName | VARCHAR(50) | |
| CustomerType | VARCHAR(20) | |

### Mart.DimProduct (current only)
| Column | Type | PK |
|--------|------|-----|
| ProductSk | INT | ✓ |
| ProductId | INT | |
| ProductNumber | NVARCHAR(25) | |
| ProductName | NVARCHAR(50) | |
| Color | NVARCHAR(15) | |
| StandardCost | MONEY | |
| ListPrice | MONEY | |
| ProductCategory | NVARCHAR(50) | |
| ProductSubcategory | NVARCHAR(50) | |

### Mart.DimSupplier
| Column | Type | PK |
|--------|------|-----|
| SupplierSk | INT | ✓ |
| SupplierId | INT | |
| SupplierName | NVARCHAR(50) | |
| CreditRating | TINYINT | |
| CreditRatingDesc | VARCHAR(20) | |
| PreferredStatus | BIT | |
| IsActive | BIT | |

### Mart.DimTerritory (new, from source)
| Column | Type | PK |
|--------|------|-----|
| TerritoryId | INT | ✓ |
| TerritoryName | NVARCHAR(50) | |
| CountryRegionCode | NCHAR(3) | |
| GroupName | NVARCHAR(50) | |

### Mart.DimPromotion
| Column | Type | PK |
|--------|------|-----|
| PromotionId | INT | ✓ |
| PromotionName | NVARCHAR(255) | |
| DiscountPct | DECIMAL(5,2) | |
| PromotionType | NVARCHAR(50) | |
| MinQty | INT | |
| MaxQty | INT | |

### Mart.DimWarehouse (new)
| Column | Type | PK |
|--------|------|-----|
| WarehouseId | INT | ✓ |
| WarehouseName | VARCHAR(50) | |
| Location | VARCHAR(50) | |

### Mart.BridgeProductWarehouse
| Column | Type | Nullable | PK | FK |
|--------|------|----------|-----|-----|
| ProductSk | INT | NOT NULL | (ProductSk, WarehouseId) | → DimProduct.ProductSk |
| WarehouseId | INT | NOT NULL | (ProductSk, WarehouseId) | → DimWarehouse.WarehouseId |
| AllocationPercent | DECIMAL(5,2) | NOT NULL | | |
| IsPrimary | BIT | NOT NULL DEFAULT 0 | | |

### Mart.FactSales (denormalized star)
| Column | Type | Nullable | PK | FK |
|--------|------|----------|-----|-----|
| SalesOrderDetailId | INT | NOT NULL | ✓ | |
| SalesOrderId | INT | NOT NULL | | |
| DateKey | INT | NOT NULL | | → DimDate.DateKey |
| CustomerSk | INT | NOT NULL | | → DimCustomer.CustomerSk |
| ProductSk | INT | NOT NULL | | → DimProduct.ProductSk |
| PromotionId | INT | NULL | | → DimPromotion.PromotionId (NULL for no promo) |
| TerritoryId | INT | NULL | | (denormalized) |
| OrderQty | INT | NOT NULL | | |
| UnitPrice | MONEY | NOT NULL | | |
| UnitPriceDiscount | MONEY | NOT NULL | | |
| LineTotal | MONEY | NOT NULL | | |
| StandardCost | MONEY | NOT NULL | | |
| CostTotal | MONEY | NOT NULL | | |
| GrossMargin | MONEY | NOT NULL | | |
| GrossMarginPercent | DECIMAL(10,2) | computed | | |

### Mart.FactPurchases (star, line-item grain)
| Column | Type | Nullable | PK | FK |
|--------|------|----------|-----|-----|
| PurchaseOrderDetailId | INT | NOT NULL | ✓ | |
| PurchaseOrderId | INT | NOT NULL | | |
| DateKey | INT | NOT NULL | | → DimDate.DateKey |
| SupplierSk | INT | NOT NULL | | → DimSupplier.SupplierSk |
| ProductSk | INT | NOT NULL | | → DimProduct.ProductSk |
| OrderQty | INT | NOT NULL | | |
| UnitPrice | MONEY | NOT NULL | | |
| ReceivedQty | DECIMAL(8,2) | NULL | | |
| RejectedQty | DECIMAL(8,2) | NULL | | |
| LineTotal | MONEY | computed | | |
| Status | TINYINT | NULL | | |
| StatusDesc | VARCHAR(20) | computed | | |
| ShipDate | DATETIME | NULL | | |
| FulfillmentRatePercent | DECIMAL(5,2) | computed | | |

### Mart.FactInventorySnapshot (point-in-time, product snapshot)
| Column | Type | Nullable | PK | FK |
|--------|------|----------|-----|-----|
| SnapshotDateKey | INT | NOT NULL | (SnapshotDateKey, ProductSk) | → DimDate.DateKey |
| ProductSk | INT | NOT NULL | (SnapshotDateKey, ProductSk) | → DimProduct.ProductSk |
| OnHandQuantity | INT | NOT NULL | | |
| SafetyStockLevel | INT | NOT NULL | | |
| ReorderPoint | INT | NOT NULL | | |

### Mart.FactMonthlyMetrics (replaces MonthlyKPIs)
| Column | Type | Nullable | PK | FK |
|--------|------|----------|-----|-----|
| MonthDateKey | INT | NOT NULL | (MonthDateKey, MetricName) | → DimDate.DateKey |
| MetricName | VARCHAR(50) | NOT NULL | (MonthDateKey, MetricName) | |
| MetricValue | DECIMAL(18,2) | NOT NULL | | |

---

## 4. Relationship Diagram (Textual)

```
┌─────────────────────────────────────────────────────────────────────────────────────┐
│                                     STAGING                                          │
│  (no FKs, direct copy from AdventureWorks)                                          │
└─────────────────────────────────────────────────────────────────────────────────────┘
         │                    │                    │                    │
         ▼                    ▼                    ▼                    ▼
┌─────────────────────────────────────────────────────────────────────────────────────┐
│                                   WAREHOUSE                                          │
├─────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                      │
│  DimDate ◄──────────────────────────────────────────────────────────────────┐       │
│     │                                                                        │       │
│     │ DateKey                                                               │       │
│     ▼                                                                        │       │
│  FactSales ────► DimCustomer (SCD2)                                         │       │
│     │              │                                                         │       │
│     │              └─ CustomerSk                                             │       │
│     │                                                                        │       │
│     └────────────► DimProduct (SCD2)                                        │       │
│                    │                                                         │       │
│                    └─ ProductSk                                             │       │
│                                                                              │       │
│  FactPurchases ──► DimSupplier                                              │       │
│     │              │                                                         │       │
│     │              └─ SupplierSk                                            │       │
│     │                                                                        │       │
│     └────────────► DimProduct (ProductSk)                                   │       │
│                    │                                                         │       │
│                    └─ ProductSk                                             │       │
│                                                                              │       │
│  InventorySnapshot ──► DimProduct (ProductSk)                               │       │
│                                                                              │       │
│  SupplierPerformance ──► DimSupplier (SupplierId)                           │       │
│                    │                                                         │       │
│                    └─ DimDate (OrderDateKey)                                │       │
│                    └─ DimDate (ExpectedDateKey)                             │       │
│                    └─ DimDate (ActualDateKey, nullable) ◄───────────────────┘       │
│                                                                                      │
└─────────────────────────────────────────────────────────────────────────────────────┘
         │                    │                    │                    │
         ▼                    ▼                    ▼                    ▼
┌─────────────────────────────────────────────────────────────────────────────────────┐
│                                      MART                                            │
├─────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                      │
│  DimDate ◄──────────────────────────────────────────────────────────────────┐       │
│  DimCustomer                                                               │       │
│  DimProduct                                                                │       │
│  DimSupplier                                                               │       │
│  DimTerritory                                                              │       │
│  DimPromotion                                                              │       │
│  DimWarehouse ◄── BridgeProductWarehouse ◄── DimProduct                   │       │
│                                                                             │       │
│  FactSales ──► DimDate, DimCustomer, DimProduct, DimPromotion             │       │
│  FactPurchases ──► DimDate, DimSupplier, DimProduct                        │       │
│  FactInventorySnapshot ──► DimDate, DimProduct                             │       │
│  FactMonthlyMetrics ──► DimDate                                            │       │
│                                                                             │       │
│  Views:                                                                     │       │
│    vw_SalesPerformance ──► FactSales + DimDate + DimProduct                │       │
│    vw_CustomerRFM ──► FactSales + DimCustomer                              │       │
│    vw_InventoryTurnover ──► FactSales + FactInventorySnapshot + DimProduct │       │
│    vw_SupplierPerformance ──► SupplierPerformance + DimSupplier            │       │
│                                                                             │       │
└─────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 5. Key Constraints Summary (Warehouse layer)

| Constraint | Type | Definition |
|------------|------|------------|
| UQ_DimCustomer_Current | Unique filtered index | `WHERE IsCurrent = 1` on (CustomerId, IsCurrent) |
| UQ_DimProduct_Current | Unique filtered index | `WHERE IsCurrent = 1` on (ProductId, IsCurrent) |
| FK_FactSales_DimCustomer | Foreign key | FactSales.CustomerSk → DimCustomer.CustomerSk |
| FK_FactSales_DimProduct | Foreign key | FactSales.ProductSk → DimProduct.ProductSk |
| FK_FactSales_DimDate | Foreign key | FactSales.DateKey → DimDate.DateKey |
| FK_FactPurchases_DimSupplier | Foreign key | FactPurchases.SupplierSk → DimSupplier.SupplierSk |
| FK_FactPurchases_DimProduct | Foreign key | FactPurchases.ProductSk → DimProduct.ProductSk |
| FK_FactPurchases_DimDate | Foreign key | FactPurchases.DateKey → DimDate.DateKey |
| FK_Inventory_DimProduct | Foreign key | InventorySnapshot.ProductSk → DimProduct.ProductSk |
| FK_SupplierPerformance_Supplier | Foreign key | SupplierPerformance.SupplierId → DimSupplier.SupplierId |
| FK_SupplierPerformance_OrderDate | Foreign key | SupplierPerformance.OrderDateKey → DimDate.DateKey |
| FK_SupplierPerformance_ExpectedDate | Foreign key | SupplierPerformance.ExpectedDateKey → DimDate.DateKey |
| FK_SupplierPerformance_ActualDate | Foreign key | SupplierPerformance.ActualDateKey → DimDate.DateKey (nullable allowed) |

---

## 6. Indexing Strategy (Mart layer)

| Table | Clustered Index | Non-clustered indexes |
|-------|----------------|----------------------|
| FactSales | (DateKey, ProductSk) | (CustomerSk, DateKey) INCLUDE (LineTotal, GrossMargin); (ProductSk, DateKey) INCLUDE (OrderQty, LineTotal); (PromotionId) WHERE PromotionId IS NOT NULL |
| FactPurchases | (DateKey) | (SupplierSk, DateKey) INCLUDE (LineTotal, ReceivedQty); (ProductSk, DateKey) INCLUDE (OrderQty, ReceivedQty) |
| DimDate | (DateKey) PK | (Year, Month) INCLUDE (FullDate, Quarter) |
| BridgeProductWarehouse | (ProductSk, WarehouseId) PK | (WarehouseId) INCLUDE (AllocationPercent, IsPrimary) |