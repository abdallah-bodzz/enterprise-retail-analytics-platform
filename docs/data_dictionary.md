# Data Dictionary — Enterprise Retail Analytics Platform

**Schema Coverage:** Staging (Bronze) · Warehouse (Silver) · Mart (Gold) · Views · Python Outputs  
**Last Updated:** Q2 2025  
**Source System:** AdventureWorks 2022

---

## Table of Contents

- [Bronze Layer — Staging Schema](#bronze-layer--staging-schema)
- [Silver Layer — Warehouse Schema](#silver-layer--warehouse-schema)
- [Gold Layer — Mart Schema](#gold-layer--mart-schema)
- [Analytical Views](#analytical-views)
- [Python Output Tables](#python-output-tables)
- [Stored Procedures](#stored-procedures)

---

## Bronze Layer — Staging Schema

Raw extraction from AdventureWorks OLTP. No business logic. All tables include a `LoadDate` audit column.

---

### `Staging.SalesOrderHeader`

Source: `AdventureWorks.Sales.SalesOrderHeader`

| Column | Data Type | Nullable | Description |
|--------|-----------|----------|-------------|
| SalesOrderID | INT | NOT NULL | PK. Unique sales order identifier |
| OrderDate | DATE | NOT NULL | Date the order was placed |
| DueDate | DATE | NULL | Expected ship/due date |
| ShipDate | DATE | NULL | Actual ship date |
| CustomerID | INT | NOT NULL | FK → SalesOrderDetail.CustomerID |
| TerritoryID | INT | NULL | Sales territory; FK → SalesTerritory |
| SubTotal | DECIMAL(18,2) | NOT NULL | Order subtotal before tax/freight |
| TaxAmt | DECIMAL(18,2) | NOT NULL | Tax amount |
| Freight | DECIMAL(18,2) | NOT NULL | Freight cost |
| TotalDue | DECIMAL(18,2) | NOT NULL | SubTotal + Tax + Freight |
| LoadDate | DATETIME | NOT NULL | ETL audit: datetime this row was staged |

---

### `Staging.SalesOrderDetail`

Source: `AdventureWorks.Sales.SalesOrderDetail`

| Column | Data Type | Nullable | Description |
|--------|-----------|----------|-------------|
| SalesOrderDetailID | INT | NOT NULL | PK. Unique line item identifier |
| SalesOrderID | INT | NOT NULL | FK → SalesOrderHeader.SalesOrderID |
| ProductID | INT | NOT NULL | FK → Product.ProductID |
| SpecialOfferID | INT | NULL | FK → SpecialOffer (promotion) |
| OrderQty | SMALLINT | NOT NULL | Quantity ordered |
| UnitPrice | DECIMAL(18,2) | NOT NULL | Selling price per unit |
| UnitPriceDiscount | DECIMAL(18,2) | NOT NULL | Discount applied per unit |
| LineTotal | DECIMAL(18,2) | NOT NULL | OrderQty × (UnitPrice − Discount) |
| LoadDate | DATETIME | NOT NULL | ETL audit |

---

### `Staging.Product`

Source: `AdventureWorks.Production.Product`

| Column | Data Type | Nullable | Description |
|--------|-----------|----------|-------------|
| ProductID | INT | NOT NULL | PK. Unique product identifier |
| Name | NVARCHAR(50) | NOT NULL | Product name |
| ProductNumber | NVARCHAR(25) | NOT NULL | SKU / product number |
| Color | NVARCHAR(15) | NULL | Product color (nullable — some products have no color) |
| StandardCost | DECIMAL(18,2) | NOT NULL | Standard manufacturing / purchase cost (COGS basis) |
| ListPrice | DECIMAL(18,2) | NOT NULL | Catalog list price |
| ProductSubcategoryID | INT | NULL | FK → ProductSubcategory |
| ModifiedDate | DATETIME | NOT NULL | Last modified in source system |
| LoadDate | DATETIME | NOT NULL | ETL audit |

---

### `Staging.Customer`

Source: `AdventureWorks.Sales.Customer`

| Column | Data Type | Nullable | Description |
|--------|-----------|----------|-------------|
| CustomerID | INT | NOT NULL | PK. Unique customer identifier |
| PersonID | INT | NULL | FK → Person.Person (NULL for store/B2B customers) |
| StoreID | INT | NULL | FK → Sales.Store (NULL for individual/B2C customers) |
| TerritoryID | INT | NULL | FK → SalesTerritory |
| ModifiedDate | DATETIME | NOT NULL | Last modified in source system |
| LoadDate | DATETIME | NOT NULL | ETL audit |

---

### `Staging.PurchaseOrderHeader`

Source: `AdventureWorks.Purchasing.PurchaseOrderHeader`

| Column | Data Type | Nullable | Description |
|--------|-----------|----------|-------------|
| PurchaseOrderID | INT | NOT NULL | PK. Unique purchase order identifier |
| VendorID | INT | NOT NULL | FK → Vendor.BusinessEntityID |
| OrderDate | DATE | NOT NULL | Date PO was created |
| ShipDate | DATE | NULL | Expected delivery date |
| SubTotal | DECIMAL(18,2) | NOT NULL | PO subtotal |
| TaxAmt | DECIMAL(18,2) | NOT NULL | Tax amount |
| Freight | DECIMAL(18,2) | NOT NULL | Freight cost |
| TotalDue | DECIMAL(18,2) | NOT NULL | Total PO value |
| Status | TINYINT | NOT NULL | 1=Pending, 2=Approved, 3=Rejected, 4=Complete |
| LoadDate | DATETIME | NOT NULL | ETL audit |

---

### `Staging.PurchaseOrderDetail`

Source: `AdventureWorks.Purchasing.PurchaseOrderDetail`

| Column | Data Type | Nullable | Description |
|--------|-----------|----------|-------------|
| PurchaseOrderDetailID | INT | NOT NULL | PK. Unique PO line identifier |
| PurchaseOrderID | INT | NOT NULL | FK → PurchaseOrderHeader |
| ProductID | INT | NOT NULL | FK → Product |
| OrderQty | SMALLINT | NOT NULL | Quantity ordered from supplier |
| UnitPrice | DECIMAL(18,2) | NOT NULL | Unit purchase price |
| ReceivedQty | DECIMAL(8,2) | NOT NULL | Quantity actually received |
| RejectedQty | DECIMAL(8,2) | NOT NULL | Quantity rejected (QA failure) |
| DueDate | DATE | NULL | Expected delivery date for this line |
| LoadDate | DATETIME | NOT NULL | ETL audit |

---

### `Staging.Vendor`

Source: `AdventureWorks.Purchasing.Vendor`

| Column | Data Type | Nullable | Description |
|--------|-----------|----------|-------------|
| BusinessEntityID | INT | NOT NULL | PK. Unique vendor/supplier identifier |
| AccountNumber | NVARCHAR(15) | NOT NULL | Supplier account number |
| Name | NVARCHAR(50) | NOT NULL | Supplier legal name |
| CreditRating | TINYINT | NOT NULL | 1 (Superior) to 5 (Below Average) |
| PreferredVendorStatus | BIT | NOT NULL | 1 = Preferred supplier |
| ActiveFlag | BIT | NOT NULL | 1 = Active |
| LoadDate | DATETIME | NOT NULL | ETL audit |

---

## Silver Layer — Warehouse Schema

Cleaned, historized data. SCD Type 2 on `DimCustomer` and `DimProduct`.

---

### `Warehouse.DimDate`

Generated — not sourced from OLTP. Covers 2011–2026.

| Column | Data Type | Nullable | Description |
|--------|-----------|----------|-------------|
| DateKey | INT | NOT NULL | PK. Format: YYYYMMDD (e.g., 20230115) |
| FullDate | DATE | NOT NULL | Full date value |
| Year | SMALLINT | NOT NULL | Calendar year |
| Quarter | TINYINT | NOT NULL | 1–4 |
| Month | TINYINT | NOT NULL | 1–12 |
| MonthName | NVARCHAR(10) | NOT NULL | 'January' … 'December' |
| Day | TINYINT | NOT NULL | Day of month (1–31) |
| DayOfWeek | TINYINT | NOT NULL | 1 (Sunday) … 7 (Saturday) |
| DayName | NVARCHAR(10) | NOT NULL | 'Monday' … 'Sunday' |
| WeekNumber | TINYINT | NOT NULL | ISO week number (1–53) |
| IsWeekend | BIT | NOT NULL | 1 = Saturday or Sunday |

---

### `Warehouse.DimCustomer` (SCD Type 2)

| Column | Data Type | Nullable | Description |
|--------|-----------|----------|-------------|
| CustomerSk | INT | NOT NULL | PK. Surrogate key (auto-increment) |
| CustomerId | INT | NOT NULL | Natural key from source |
| CustomerName | NVARCHAR(150) | NULL | Full name (Person) or store name |
| CustomerType | NVARCHAR(10) | NOT NULL | 'Person' or 'Store' |
| TerritoryId | INT | NULL | FK → SalesTerritory |
| TerritoryName | NVARCHAR(50) | NULL | Denormalized territory name |
| ValidFrom | DATE | NOT NULL | SCD2: row effective start date |
| ValidTo | DATE | NULL | SCD2: row effective end date (NULL = current) |
| IsCurrent | BIT | NOT NULL | 1 = current active row |

---

### `Warehouse.DimProduct` (SCD Type 2)

| Column | Data Type | Nullable | Description |
|--------|-----------|----------|-------------|
| ProductSk | INT | NOT NULL | PK. Surrogate key |
| ProductId | INT | NOT NULL | Natural key from source |
| ProductNumber | NVARCHAR(25) | NOT NULL | SKU |
| ProductName | NVARCHAR(50) | NOT NULL | Product name |
| Color | NVARCHAR(15) | NULL | Color |
| StandardCost | DECIMAL(18,2) | NOT NULL | Cost at this version (SCD2-tracked) |
| ListPrice | DECIMAL(18,2) | NOT NULL | List price at this version |
| ProductSubcategoryId | INT | NULL | FK → ProductSubcategory |
| ProductSubcategory | NVARCHAR(50) | NULL | Denormalized subcategory name |
| ProductCategory | NVARCHAR(50) | NULL | Denormalized category name |
| ValidFrom | DATE | NOT NULL | SCD2: row effective start date |
| ValidTo | DATE | NULL | SCD2: row effective end date |
| IsCurrent | BIT | NOT NULL | 1 = current active row |

---

### `Warehouse.DimSupplier` (SCD Type 1 — overwrite)

| Column | Data Type | Nullable | Description |
|--------|-----------|----------|-------------|
| SupplierSk | INT | NOT NULL | PK. Surrogate key |
| SupplierId | INT | NOT NULL | Natural key (BusinessEntityID) |
| SupplierName | NVARCHAR(50) | NOT NULL | Supplier legal name |
| AccountNumber | NVARCHAR(15) | NOT NULL | Account number |
| CreditRating | TINYINT | NOT NULL | 1–5 (1 = best) |
| CreditRatingDesc | NVARCHAR(20) | NOT NULL | 'Superior' / 'Excellent' / 'Above Average' / 'Average' / 'Below Average' |
| PreferredStatus | BIT | NOT NULL | 1 = Preferred |
| IsActive | BIT | NOT NULL | 1 = Active supplier |

---

### `Warehouse.FactSales`

| Column | Data Type | Nullable | Description |
|--------|-----------|----------|-------------|
| SalesOrderDetailId | INT | NOT NULL | PK (natural) |
| SalesOrderId | INT | NOT NULL | FK → SalesOrderHeader |
| DateKey | INT | NOT NULL | FK → DimDate |
| CustomerSk | INT | NOT NULL | FK → DimCustomer |
| ProductSk | INT | NOT NULL | FK → DimProduct |
| TerritoryId | INT | NULL | Sales territory ID |
| SpecialOfferId | INT | NULL | FK → SpecialOffer (promotion) |
| OrderQty | SMALLINT | NOT NULL | Quantity sold |
| UnitPrice | DECIMAL(18,2) | NOT NULL | Selling price per unit |
| UnitPriceDiscount | DECIMAL(18,2) | NOT NULL | Discount per unit |
| LineTotal | DECIMAL(18,2) | NOT NULL | Net revenue for this line |
| CostTotal | DECIMAL(18,2) | NOT NULL | StandardCost × OrderQty (COGS) |
| GrossMargin | DECIMAL(18,2) | NOT NULL | LineTotal − CostTotal |

---

### `Warehouse.FactPurchases`

| Column | Data Type | Nullable | Description |
|--------|-----------|----------|-------------|
| PurchaseOrderDetailId | INT | NOT NULL | PK (natural) |
| PurchaseOrderId | INT | NOT NULL | FK → PurchaseOrderHeader |
| DateKey | INT | NOT NULL | FK → DimDate (order date) |
| SupplierSk | INT | NOT NULL | FK → DimSupplier |
| ProductSk | INT | NOT NULL | FK → DimProduct |
| OrderQty | SMALLINT | NOT NULL | Quantity ordered |
| UnitPrice | DECIMAL(18,2) | NOT NULL | Purchase price per unit |
| ReceivedQty | DECIMAL(8,2) | NOT NULL | Quantity received |
| RejectedQty | DECIMAL(8,2) | NOT NULL | Quantity rejected |
| LineTotal | DECIMAL(18,2) | NOT NULL | OrderQty × UnitPrice |
| Status | TINYINT | NOT NULL | 1=Pending 2=Approved 3=Rejected 4=Complete |

---

### `Warehouse.InventorySnapshot`

| Column | Data Type | Nullable | Description |
|--------|-----------|----------|-------------|
| SnapshotId | INT | NOT NULL | PK. Auto-increment |
| SnapshotDate | DATE | NOT NULL | Date of inventory snapshot |
| ProductSk | INT | NOT NULL | FK → DimProduct |
| OnHandQuantity | INT | NOT NULL | Units on hand at snapshot date |
| SafetyStockLevel | SMALLINT | NOT NULL | Minimum acceptable on-hand level |
| ReorderPoint | SMALLINT | NOT NULL | Trigger quantity for replenishment |

---

### `Warehouse.SupplierPerformance`

Analytic table — one row per purchase order, tracking delivery timing.

| Column | Data Type | Nullable | Description |
|--------|-----------|----------|-------------|
| SupplierId | INT | NOT NULL | FK → DimSupplier (natural key) |
| PurchaseOrderId | INT | NOT NULL | FK → PurchaseOrderHeader |
| OrderDateKey | INT | NOT NULL | FK → DimDate (order placed) |
| ExpectedDateKey | INT | NULL | FK → DimDate (expected delivery) |
| ActualDateKey | INT | NULL | FK → DimDate (actual delivery) |
| IsOnTime | BIT | NULL | 1 = delivered on or before ExpectedDate |
| LeadTimeDays | INT | NULL | ActualDate − OrderDate |
| OrderValue | DECIMAL(18,2) | NOT NULL | Total PO value |

---

## Gold Layer — Mart Schema

Star schema. SCD2 dimensions collapsed to current-state only. Derived metrics pre-calculated.

---

### `Mart.DimDate`

Identical to `Warehouse.DimDate`. Copied to Mart schema for single-schema Power BI connectivity.

---

### `Mart.DimCustomer`

Current-state view of `Warehouse.DimCustomer` (IsCurrent = 1 rows only).

| Column | Data Type | Description |
|--------|-----------|-------------|
| CustomerSk | INT | PK. Surrogate key |
| CustomerId | INT | Natural key |
| CustomerName | NVARCHAR(150) | Full name or store name |
| CustomerType | NVARCHAR(10) | 'Person' or 'Store' |
| TerritoryId | INT | FK → DimTerritory |
| TerritoryName | NVARCHAR(50) | Denormalized territory name |

---

### `Mart.DimProduct`

Current-state view of `Warehouse.DimProduct` (IsCurrent = 1 rows only).

| Column | Data Type | Description |
|--------|-----------|-------------|
| ProductSk | INT | PK. Surrogate key |
| ProductId | INT | Natural key |
| ProductNumber | NVARCHAR(25) | SKU |
| ProductName | NVARCHAR(50) | Product name |
| Color | NVARCHAR(15) | Color (nullable) |
| StandardCost | DECIMAL(18,2) | Current standard cost |
| ListPrice | DECIMAL(18,2) | Current list price |
| ProductSubcategory | NVARCHAR(50) | Subcategory name |
| ProductCategory | NVARCHAR(50) | Category name |

---

### `Mart.DimSupplier`

Identical to `Warehouse.DimSupplier`.

---

### `Mart.DimTerritory`

New dimension — sourced from `AdventureWorks.Sales.SalesTerritory`.

| Column | Data Type | Description |
|--------|-----------|-------------|
| TerritoryId | INT | PK. Natural key |
| TerritoryName | NVARCHAR(50) | Territory name (e.g., 'Southwest') |
| CountryRegionCode | NVARCHAR(3) | ISO country code |
| GroupName | NVARCHAR(50) | Region grouping (e.g., 'North America') |

---

### `Mart.DimPromotion`

New dimension — sourced from `AdventureWorks.Sales.SpecialOffer`.

| Column | Data Type | Description |
|--------|-----------|-------------|
| PromotionId | INT | PK. Natural key (SpecialOfferID) |
| PromotionName | NVARCHAR(255) | Offer description |
| DiscountPct | DECIMAL(10,4) | Discount percentage (0.00–1.00) |
| PromotionType | NVARCHAR(50) | Type of promotion |
| MinQty | INT | Minimum order quantity for offer |
| MaxQty | INT | NULL | Maximum order quantity (NULL = no cap) |
| StartDate | DATE | Promotion start date |
| EndDate | DATE | NULL | Promotion end date |

---

### `Mart.DimWarehouse`

Seeded reference table (not sourced from OLTP — represents physical DC locations).

| Column | Data Type | Description |
|--------|-----------|-------------|
| WarehouseId | INT | PK. Surrogate key |
| WarehouseName | NVARCHAR(50) | DC name (e.g., 'North DC') |
| Location | NVARCHAR(50) | City (Seattle / Atlanta / Newark / Los Angeles / Chicago) |

---

### `Mart.FactSales`

| Column | Data Type | Description |
|--------|-----------|-------------|
| SalesOrderDetailId | INT | PK |
| SalesOrderId | INT | FK → header |
| DateKey | INT | FK → DimDate |
| CustomerSk | INT | FK → DimCustomer |
| ProductSk | INT | FK → DimProduct |
| PromotionId | INT | FK → DimPromotion |
| TerritoryId | INT | FK → DimTerritory |
| OrderQty | SMALLINT | Quantity sold |
| UnitPrice | DECIMAL(18,2) | Selling price |
| LineTotal | DECIMAL(18,2) | Net revenue |
| CostTotal | DECIMAL(18,2) | COGS (StandardCost × Qty) |
| GrossMargin | DECIMAL(18,2) | LineTotal − CostTotal |
| GrossMarginPercent | DECIMAL(10,4) | GrossMargin / LineTotal |

---

### `Mart.FactPurchases`

| Column | Data Type | Description |
|--------|-----------|-------------|
| PurchaseOrderDetailId | INT | PK |
| PurchaseOrderId | INT | FK → header |
| DateKey | INT | FK → DimDate |
| SupplierSk | INT | FK → DimSupplier |
| ProductSk | INT | FK → DimProduct |
| OrderQty | SMALLINT | Quantity ordered |
| UnitPrice | DECIMAL(18,2) | Purchase price |
| ReceivedQty | DECIMAL(8,2) | Quantity received |
| RejectedQty | DECIMAL(8,2) | Quantity rejected |
| LineTotal | DECIMAL(18,2) | OrderQty × UnitPrice |
| Status | TINYINT | PO status code |
| StatusDesc | NVARCHAR(20) | 'Pending' / 'Approved' / 'Rejected' / 'Complete' |
| FulfillmentRatePercent | DECIMAL(10,4) | ReceivedQty / OrderQty |

---

### `Mart.FactInventorySnapshot`

| Column | Data Type | Description |
|--------|-----------|-------------|
| SnapshotId | INT | PK |
| SnapshotDateKey | INT | FK → DimDate |
| ProductSk | INT | FK → DimProduct |
| OnHandQuantity | INT | Units on hand |
| SafetyStockLevel | SMALLINT | Minimum acceptable level |
| ReorderPoint | SMALLINT | Replenishment trigger quantity |

---

### `Mart.BridgeProductWarehouse`

Many-to-many bridge: one product can be allocated across multiple DCs.

| Column | Data Type | Description |
|--------|-----------|-------------|
| ProductSk | INT | FK → DimProduct. PK (composite) |
| WarehouseId | INT | FK → DimWarehouse. PK (composite) |
| AllocationPercent | DECIMAL(5,2) | % of inventory held at this DC |
| IsPrimary | BIT | 1 = primary DC for this product |

---

## Analytical Views

### `Mart.vw_CustomerRFM`

Pre-aggregated RFM scores per customer. Consumed by Power BI Customer Analytics page.

| Column | Data Type | Description |
|--------|-----------|-------------|
| CustomerSk | INT | FK → DimCustomer |
| CustomerId | INT | Natural key |
| CustomerName | NVARCHAR(150) | Customer name |
| DaysSinceLastPurchase | INT | Recency (days) |
| TotalOrders | INT | Frequency (order count) |
| TotalSpend | DECIMAL(18,2) | Monetary (total revenue) |
| RecencyScore | INT | 1–5 (5 = most recent) |
| FrequencyScore | INT | 1–5 (5 = most frequent) |
| MonetaryScore | INT | 1–5 (5 = highest spend) |
| RFMScore | INT | Sum of R+F+M scores (3–15) |

---

### `Mart.vw_InventoryTurnover`

Inventory turnover by product. Consumed by Inventory Intelligence dashboard.

| Column | Data Type | Description |
|--------|-----------|-------------|
| ProductSk | INT | FK → DimProduct |
| ProductName | NVARCHAR(50) | Product name |
| ProductCategory | NVARCHAR(50) | Category |
| TotalCOGS | DECIMAL(18,2) | Total cost of goods sold |
| AvgInventoryValue | DECIMAL(18,2) | Average on-hand value |
| InventoryTurnover | DECIMAL(10,2) | COGS / AvgInventory |
| DaysOnHand | DECIMAL(10,2) | 365 / InventoryTurnover |

---

### `Mart.vw_SalesPerformance`

Daily sales aggregation. Consumed by Sales Performance and Executive Summary.

| Column | Data Type | Description |
|--------|-----------|-------------|
| DateKey | INT | FK → DimDate |
| FullDate | DATE | Date value |
| Year | SMALLINT | Year |
| Month | TINYINT | Month |
| TotalRevenue | DECIMAL(18,2) | Sum of LineTotal |
| TotalOrders | INT | Count of distinct SalesOrderId |
| TotalUnitsSold | INT | Sum of OrderQty |
| TotalGrossMargin | DECIMAL(18,2) | Sum of GrossMargin |
| GrossMarginPercent | DECIMAL(10,4) | Avg GrossMarginPercent |

---

### `Mart.vw_SupplierPerformance`

Supplier scorecard aggregation. Consumed by Supplier & Procurement dashboard.

| Column | Data Type | Description |
|--------|-----------|-------------|
| SupplierSk | INT | FK → DimSupplier |
| SupplierName | NVARCHAR(50) | Supplier name |
| TotalOrders | INT | Count of POs |
| OnTimeOrders | INT | POs delivered on or before expected date |
| OnTimeDeliveryPct | DECIMAL(10,4) | OnTimeOrders / TotalOrders |
| AvgLeadTimeDays | DECIMAL(10,2) | Average LeadTimeDays |
| TotalSpend | DECIMAL(18,2) | Sum of OrderValue |
| PerformanceTier | NVARCHAR(15) | 'Excellent' / 'Good' / 'Fair' / 'Poor' |

---

## Python Output Tables

### `Mart.ProductABC`

Output of `python/analytics.py` ABC classification. Written to SQL Server after each run.

| Column | Data Type | Description |
|--------|-----------|-------------|
| ProductSk | INT | PK. FK → Mart.DimProduct |
| ProductName | NVARCHAR(50) | Product name (denormalized) |
| TotalRevenue | DECIMAL(18,2) | Lifetime revenue for this product |
| RevenueShare | DECIMAL(10,6) | This product's % of total revenue |
| CumulativeShare | DECIMAL(10,6) | Running cumulative revenue % |
| ABCClass | CHAR(1) | 'A' (top 80%) / 'B' (next 15%) / 'C' (bottom 5%) |

---

### `Mart.CustomerSegments`

Output of `python/analytics.py` RFM + K-means segmentation. Written to SQL Server after each run.

| Column | Data Type | Description |
|--------|-----------|-------------|
| CustomerSk | INT | PK. FK → Mart.DimCustomer |
| CustomerName | NVARCHAR(150) | Customer name (denormalized) |
| RecencyScore | INT | 1–5 (5 = most recent) |
| FrequencyScore | INT | 1–5 (5 = most frequent) |
| MonetaryScore | INT | 1–5 (5 = highest spend) |
| RFMScore | INT | Composite score (3–15) |
| KMeansCluster | INT | Raw K-means cluster ID (0–3) |
| Segment | NVARCHAR(20) | 'Champions' / 'Loyal' / 'At Risk' / 'Lost' |

---

## Stored Procedures

### `Mart.sp_CalculateMonthlyMetrics`

Materializes monthly KPIs into `Mart.FactMonthlyMetrics`.

**Parameters:**

| Parameter | Data Type | Description |
|-----------|-----------|-------------|
| @Year | INT | Target year (e.g., 2024) |
| @Month | INT | Target month (1–12) |

**Output table: `Mart.FactMonthlyMetrics`**

| Column | Data Type | Description |
|--------|-----------|-------------|
| MetricYear | INT | Year |
| MetricMonth | INT | Month |
| TotalRevenue | DECIMAL(18,2) | Sum of LineTotal |
| GrossMarginPct | DECIMAL(10,4) | Weighted avg gross margin % |
| TotalOrders | INT | Count of distinct SalesOrderId |
| ActiveCustomers | INT | Count of distinct CustomerSk with a sale |
| SupplierOnTimePct | DECIMAL(10,4) | % POs delivered on time |
| InventoryTurnover | DECIMAL(10,2) | COGS / AvgInventory for the month |

---

*For Power BI DAX measures, see `powerbi/DAX/*.md`.*  
*For SQL implementation details, see `docs/project_documentation.md`.*