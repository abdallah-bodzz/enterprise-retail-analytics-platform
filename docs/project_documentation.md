# Project Documentation
## Enterprise Retail Analytics Platform

**Version:** 1.0.0  
**Author:** Abdallah A Khames / BODZZ  
**Repository:** [github.com/abdallah-bodzz/enterprise-retail-analytics-platform](https://github.com/abdallah-bodzz/enterprise-retail-analytics-platform)  
**Classification:** Technical Reference

---

## Table of Contents

1. [Executive Summary](#1-executive-summary)
2. [Business Context](#2-business-context)
3. [Scope](#3-scope)
4. [Technology Stack](#4-technology-stack)
5. [Solution Architecture](#5-solution-architecture)
6. [Data Model Details](#6-data-model-details)
7. [SQL Implementation](#7-sql-implementation)
8. [Python Implementation](#8-python-implementation)
9. [Power BI Implementation](#9-power-bi-implementation)
10. [Key Findings & Recommendations](#10-key-findings--recommendations)
11. [Implementation Roadmap](#11-implementation-roadmap)
12. [Best Practices & Future Considerations](#12-best-practices--future-considerations)
13. [Appendices](#13-appendices)

---

## 1. Executive Summary

### Project Goal

Build an institutional-grade ERP analytics platform that transforms raw transaction logs from a simulated AdventureWorks 2022 ERP environment into a clean, high-performance data lakehouse with a suite of six interconnected Power BI dashboards — all framed and delivered as an ERP consulting engagement.

### ERP Business Context

This project simulates a real-world ERP analytics implementation for a mid-sized retail organization (Retail Dynamics Ltd.). The data originates from six ERP modules typical of any mid-market ERP system (Microsoft Dynamics 365, SAP B1, Odoo): Sales, Inventory, Purchasing, Supplier Management, Customer Management, and Financial Management.

### Value Proposition

A data platform is only as good as its performance and its alignment with business operators. This architecture:

- Enforces **strict separation of concerns** across three data layers (Bronze/Silver/Gold)
- **Pre-calculates heavy metrics** at load time to guarantee sub-second Power BI response
- **Maps technical data assets directly to corporate personas** (CEO, Sales Director, Operations, Procurement, Warehouse, Finance)
- Delivers **Python-driven intelligence** (ABC classification, RFM + K-means) that most mid-market ERP implementations lack

---

## 2. Business Context

### 2.1 Simulated Client Background — Retail Dynamics Ltd.

Retail Dynamics Ltd. is a multi-channel retailer operating across the United States with five distribution centers (Seattle, Atlanta, Newark, Los Angeles, Chicago). The company sells three product families — Bikes, Components, Accessories — across both B2C (individual customers) and B2B (store accounts) channels.

The company's ERP system (AdventureWorks 2022) is the operational record-keeper for all transactions. Before this engagement, no cross-functional analytics layer existed. Decision-making was driven by ad-hoc SQL queries, Excel exports, and intuition.

### 2.2 Key ERP Challenges

| Challenge | Business Impact |
|-----------|----------------|
| No unified data model across modules | Sales, Inventory, and Procurement answered questions independently, often with conflicting numbers |
| No historical tracking of master data | Price and attribute changes overwrote history; point-in-time analysis was impossible |
| No inventory velocity intelligence | Dead stock accumulated; high-priority SKUs stocked out during peak periods |
| No supplier performance visibility | Unreliable suppliers received equal purchasing allocation to best-in-class suppliers |
| No customer segmentation | 19,800 customers treated identically regardless of engagement level or spend |
| No executive dashboard | Leadership made decisions from monthly Excel P&Ls that masked category and territory dynamics |

### 2.3 Stakeholder Personas

Five personas drive the design of every component in this platform:

![Stakeholder Map](diagrams/stakeholder_map.png)

| Persona | Primary Questions | Dashboard Page |
|---------|------------------|----------------|
| **CEO** | Revenue trend, margin health, top-line KPIs | Executive Summary |
| **Sales Director** | Category performance, territory comparison, promotion effectiveness | Sales Performance |
| **Operations Manager** | Inventory levels, stockout risk, ABC class distribution | Inventory Intelligence |
| **Procurement Manager** | Supplier OTD, lead time variance, spend consolidation | Supplier & Procurement |
| **Warehouse Manager** | Per-DC stock levels, reorder alerts, product-warehouse allocation | Inventory Intelligence |
| **CFO** | Gross margin by product/territory, financial KPI trends | Financial Overview |

### 2.4 ERP Module Mapping

| ERP Module | Source System | Mart Tables |
|------------|---------------|-------------|
| Sales Management | SalesOrderHeader, SalesOrderDetail | FactSales, DimPromotion |
| Inventory Management | Production.ProductInventory | FactInventorySnapshot, DimWarehouse |
| Purchasing & Procurement | PurchaseOrderHeader, PurchaseOrderDetail | FactPurchases |
| Supplier Management | Purchasing.Vendor | DimSupplier |
| Customer Management | Sales.Customer, Person.Person | DimCustomer, CustomerSegments |
| Financial Management | Calculated: LineTotal, StandardCost | FactSales (GrossMargin, GrossMarginPct) |

---

## 3. Scope

### In-Scope ERP Modules

- Sales Management (transactions, territories, promotions)
- Inventory Management (stock levels, reorder points, safety stock, DC allocation)
- Purchasing & Procurement (purchase orders, fulfillment, lead time)
- Supplier Management (vendor master, credit rating, performance tracking)
- Customer Management (B2C + B2B, RFM segmentation)
- Warehouse Management (5 DCs, product-warehouse bridge allocation)
- Core Financial Analytics (gross margin, COGS, monthly KPI materialization)

### Out of Scope

- Accounts Payable / Accounts Receivable ledger
- General Ledger / full P&L
- Payroll / HR modules
- Live ERP integration (Odoo Phase 2 — architecture is ready, not implemented)
- Real-time streaming / event-driven pipeline (batch ETL only in Phase 1)
- Mobile Power BI application

---

## 4. Technology Stack

| Layer | Technology | Version | Purpose |
|-------|-----------|---------|---------|
| Source / OLTP | AdventureWorks 2022 | SQL Server 2022 | Simulated ERP source |
| Database | Microsoft SQL Server | 2022 | All schema layers |
| ETL / Data Warehouse | T-SQL | — | Bronze/Silver/Gold pipeline |
| Analytics | Python | 3.11 | ABC classification, RFM, DQ |
| ML / Segmentation | scikit-learn | Latest | K-means clustering |
| Data manipulation | pandas | Latest | DataFrame-based ETL |
| DB connectivity | SQLAlchemy + pyodbc | Latest | Python → SQL Server |
| Dashboards | Power BI Desktop | Latest | 6-page dashboard suite |
| Reporting | Markdown / HTML | — | Executive report, DQ report |

### Python Dependencies (`requirements.txt`)

```
pandas
numpy
scikit-learn
sqlalchemy
pyodbc
matplotlib
seaborn
jinja2
```

---

## 5. Solution Architecture

![System Architecture](diagrams/architecture.png)

### 5.1 Layer Overview

The platform follows the **Medallion Architecture** — three discrete layers with strict separation of responsibilities.

```
ERP Source (AdventureWorks 2022 OLTP)
         │
         ▼
┌─────────────────────────────────┐
│   BRONZE — Staging Schema        │
│   Raw extraction, no logic       │
│   Audit columns (LoadDate)       │
│   7 tables                       │
└────────────────┬────────────────┘
                 │
                 ▼
┌─────────────────────────────────┐
│   SILVER — Warehouse Schema      │
│   Cleaned + historized           │
│   SCD Type 2 (Customer, Product) │
│   8 tables                       │
└────────────────┬────────────────┘
                 │
                 ▼
┌─────────────────────────────────┐
│   GOLD — Mart Schema             │
│   Star schema, Power BI-ready    │
│   Pre-calculated metrics         │
│   10 tables + 4 views            │
└────────────────┬────────────────┘
                 │
                 ▼
┌─────────────────────────────────┐
│   PYTHON ANALYTICS               │
│   ABC classification             │
│   RFM + K-means segmentation     │
│   Data quality validation        │
└────────────────┬────────────────┘
                 │
                 ▼
┌─────────────────────────────────┐
│   POWER BI (6 pages)             │
│   Executive / Sales / Inventory  │
│   Procurement / Customer / Finance│
└─────────────────────────────────┘
```

### 5.2 Full Data Flow

![Data Flow Diagram](diagrams/data_flow.png)

**Source → Bronze:** Direct INSERT...SELECT from AdventureWorks. No transformations. `LoadDate = GETDATE()` stamped on every row.

**Bronze → Silver:** Data cleansing (NULL handling, type casting), SCD Type 2 merge for DimCustomer and DimProduct, COGS calculation, DimDate generation, InventorySnapshot simulation, SupplierPerformance analytic table build.

**Silver → Gold:** Star schema projection — SCD2 dimensions collapsed to current-row-only views, derived metrics calculated (GrossMarginPercent, FulfillmentRatePercent, StatusDesc), new dimensions added (DimTerritory, DimPromotion, DimWarehouse), bridge table seeded (BridgeProductWarehouse).

**Gold → Python:** Analytics pipeline reads from Mart, writes results back (ProductABC, CustomerSegments), generates DQ report HTML.

**Gold → Power BI:** Direct connection to Mart schema. Star schema ensures clean relationships and fast query performance.

---

## 6. Data Model Details

### 6.1 Mart Star Schema ERD

![ERD — Mart Schema](diagrams/erd_mart.png)

### 6.2 Central Fact Tables

**FactSales** is the primary fact table, with grain at the sales order line level (one row per `SalesOrderDetailId`). It connects to:
- `DimDate` (order date)
- `DimCustomer` (who bought)
- `DimProduct` (what was bought)
- `DimPromotion` (what offer was applied)
- `DimTerritory` (where)

**FactPurchases** mirrors the sales model for procurement. Grain: one row per `PurchaseOrderDetailId`. Connects to `DimDate`, `DimSupplier`, `DimProduct`.

**FactInventorySnapshot** captures daily stock positions. Grain: one row per Product per Snapshot Date. Connects to `DimDate` and `DimProduct`.

### 6.3 SCD Type 2 Design

![SCD Type 2 Logic](diagrams/scd_type2.png)

SCD Type 2 is implemented on `DimCustomer` and `DimProduct` in the Warehouse layer. Each row carries:

- `ValidFrom` — effective start date of this version
- `ValidTo` — effective end date (NULL for current row)
- `IsCurrent` — BIT flag for fast current-row filtering

When a product's `StandardCost` changes, the existing row is closed (`ValidTo = today - 1`, `IsCurrent = 0`) and a new row is inserted with the updated cost and `ValidFrom = today`. This means that a sales transaction from 2019 joined to `DimProduct` at the 2019 effective row returns the 2019 cost — enabling historically accurate margin calculation.

The Mart layer collapses to current-state only (`WHERE IsCurrent = 1`) for Power BI simplicity.

### 6.4 Bridge Table Pattern

`BridgeProductWarehouse` implements a many-to-many relationship between Products and Warehouses (DCs). A product can be stocked in multiple DCs with an `AllocationPercent` indicating the expected distribution and an `IsPrimary` flag marking the primary storage location.

This table is seeded (simulated allocation) in Phase 1. Phase 2 should populate it from actual WMS data.

### 6.5 Data Dictionary

See [data_dictionary.md](data_dictionary.md) for full column-level documentation across all 25+ tables.

---

## 7. SQL Implementation

### 7.1 Schema Creation (`00_setup/01_create_schemas.sql`)

Five schemas are created:

| Schema | Purpose |
|--------|---------|
| `Staging` | Bronze layer — raw extraction |
| `Warehouse` | Silver layer — cleaned, historized |
| `Mart` | Gold layer — star schema, consumption |
| `Control` | ETL metadata (run logs, watermarks) |
| `ETL` | Stored procedures for pipeline orchestration |

### 7.2 Bronze Layer — Staging (`01_staging/staging.sql`)

Seven tables populated via direct INSERT...SELECT from AdventureWorks:

```sql
-- Pattern for all staging loads
INSERT INTO Staging.SalesOrderHeader (
    SalesOrderID, OrderDate, CustomerID, TerritoryID,
    SubTotal, TotalDue, LoadDate
)
SELECT
    SalesOrderID, OrderDate, CustomerID, TerritoryID,
    SubTotal, TotalDue, GETDATE()
FROM AdventureWorks2022.Sales.SalesOrderHeader;
```

No business logic. No joins. Pure extraction with audit timestamp.

### 7.3 Silver Layer — Warehouse (`02_warehouse/warehouse.sql`)

#### DimDate Generation

```sql
-- Generate one row per date, 2011-01-01 to 2026-12-31
WITH DateCTE AS (
    SELECT CAST('2011-01-01' AS DATE) AS FullDate
    UNION ALL
    SELECT DATEADD(DAY, 1, FullDate)
    FROM DateCTE
    WHERE FullDate < '2026-12-31'
)
INSERT INTO Warehouse.DimDate (DateKey, FullDate, Year, Quarter, Month, ...)
SELECT
    CONVERT(INT, FORMAT(FullDate, 'yyyyMMdd')) AS DateKey,
    FullDate,
    YEAR(FullDate) AS Year,
    DATEPART(QUARTER, FullDate) AS Quarter,
    ...
FROM DateCTE
OPTION (MAXRECURSION 10000);
```

#### SCD Type 2 Merge Pattern

```sql
-- Simplified SCD Type 2 for DimProduct
-- 1. Close rows where tracked attributes have changed
UPDATE Warehouse.DimProduct
SET ValidTo = CAST(GETDATE() AS DATE), IsCurrent = 0
WHERE IsCurrent = 1
  AND ProductId IN (
      SELECT p.ProductID FROM Staging.Product p
      JOIN Warehouse.DimProduct d ON p.ProductID = d.ProductId
      WHERE d.IsCurrent = 1
        AND (p.StandardCost <> d.StandardCost OR p.ListPrice <> d.ListPrice)
  );

-- 2. Insert new version for changed rows + genuinely new rows
INSERT INTO Warehouse.DimProduct (ProductId, ProductName, StandardCost, ..., ValidFrom, ValidTo, IsCurrent)
SELECT p.ProductID, p.Name, p.StandardCost, ..., CAST(GETDATE() AS DATE), NULL, 1
FROM Staging.Product p
LEFT JOIN Warehouse.DimProduct d ON p.ProductID = d.ProductId AND d.IsCurrent = 1
WHERE d.ProductSk IS NULL  -- new product
   OR (d.StandardCost <> p.StandardCost OR d.ListPrice <> p.ListPrice); -- changed product
```

#### COGS Calculation

```sql
-- FactSales: calculate CostTotal and GrossMargin at load time
INSERT INTO Warehouse.FactSales (..., CostTotal, GrossMargin)
SELECT
    ...,
    p.StandardCost * sod.OrderQty AS CostTotal,
    sod.LineTotal - (p.StandardCost * sod.OrderQty) AS GrossMargin
FROM Staging.SalesOrderDetail sod
JOIN Warehouse.DimProduct p ON sod.ProductID = p.ProductId AND p.IsCurrent = 1
JOIN Staging.SalesOrderHeader soh ON sod.SalesOrderID = soh.SalesOrderID;
```

### 7.4 Constraints (`02_warehouse/02a_add_constraints.sql`)

After all data is loaded, foreign key constraints and unique indexes are applied:

```sql
-- Sample FK constraint
ALTER TABLE Warehouse.FactSales
ADD CONSTRAINT FK_FactSales_DimProduct
    FOREIGN KEY (ProductSk) REFERENCES Warehouse.DimProduct(ProductSk);

-- Unique constraint to prevent duplicate SCD2 rows
ALTER TABLE Warehouse.DimProduct
ADD CONSTRAINT UQ_DimProduct_ActiveVersion
    UNIQUE (ProductId, IsCurrent)
    WHERE IsCurrent = 1;
```

Constraints are applied post-load (not inline during ETL) to maximize load performance.

### 7.5 Gold Layer — Mart (`03_mart/mart.sql`)

The Mart layer projects from Warehouse with three key differences:

1. SCD Type 2 dimensions are projected as current-state only (`WHERE IsCurrent = 1`)
2. Derived metrics are added (`GrossMarginPercent`, `FulfillmentRatePercent`, `StatusDesc`)
3. New dimensions are added (`DimTerritory`, `DimPromotion`) and seeded (`DimWarehouse`)

```sql
-- Mart.FactSales — add GrossMarginPercent
INSERT INTO Mart.FactSales (..., GrossMarginPercent)
SELECT
    ...,
    CASE WHEN LineTotal = 0 THEN 0
         ELSE GrossMargin / LineTotal
    END AS GrossMarginPercent
FROM Warehouse.FactSales;

-- Mart.FactPurchases — add StatusDesc and FulfillmentRatePercent
INSERT INTO Mart.FactPurchases (..., StatusDesc, FulfillmentRatePercent)
SELECT
    ...,
    CASE Status
        WHEN 1 THEN 'Pending'
        WHEN 2 THEN 'Approved'
        WHEN 3 THEN 'Rejected'
        WHEN 4 THEN 'Complete'
    END AS StatusDesc,
    CASE WHEN OrderQty = 0 THEN 0
         ELSE ReceivedQty / CAST(OrderQty AS DECIMAL(10,2))
    END AS FulfillmentRatePercent
FROM Warehouse.FactPurchases;
```

### 7.6 Indexing Strategy (`07_indexes/indexes.sql`)

Performance indexes on the Mart layer follow standard data warehouse indexing patterns:

```sql
-- Clustered index on fact table PKs (default with PK constraint)
-- Non-clustered indexes on every FK in fact tables

CREATE NONCLUSTERED INDEX IX_FactSales_DateKey
ON Mart.FactSales (DateKey)
INCLUDE (LineTotal, GrossMargin);

CREATE NONCLUSTERED INDEX IX_FactSales_CustomerSk
ON Mart.FactSales (CustomerSk)
INCLUDE (LineTotal, OrderQty);

CREATE NONCLUSTERED INDEX IX_FactSales_ProductSk
ON Mart.FactSales (ProductSk)
INCLUDE (LineTotal, CostTotal, GrossMargin);
```

Every FK column in every fact table has a covering index. This eliminates table scans on Power BI's most common cross-filter patterns.

### 7.7 Analytical Views (`04_views/`)

Four views pre-aggregate complex calculations that would otherwise run on every Power BI query:

**`vw_CustomerRFM`** — Calculates Recency, Frequency, and Monetary scores from `FactSales`. Used by the Customer Analytics dashboard and as input to the Python RFM pipeline.

**`vw_InventoryTurnover`** — Calculates COGS, average inventory value, turnover ratio, and days-on-hand per product. Surfaces in Inventory Intelligence.

**`vw_SalesPerformance`** — Daily revenue, order count, units sold, and margin. Feeds the time-series charts in Sales Performance and Executive Summary.

**`vw_SupplierPerformance`** — Aggregates `SupplierPerformance` to per-supplier OTD%, avg lead time, total spend, and performance tier. Core of the Procurement dashboard.

### 7.8 Stored Procedure — Monthly KPIs (`05_procedures/sp_kpis.sql`)

```sql
CREATE PROCEDURE Mart.sp_CalculateMonthlyMetrics
    @Year  INT,
    @Month INT
AS
BEGIN
    -- Delete existing entry for this period (idempotent)
    DELETE FROM Mart.FactMonthlyMetrics
    WHERE MetricYear = @Year AND MetricMonth = @Month;

    -- Insert fresh calculation
    INSERT INTO Mart.FactMonthlyMetrics (
        MetricYear, MetricMonth,
        TotalRevenue, GrossMarginPct, TotalOrders,
        ActiveCustomers, SupplierOnTimePct, InventoryTurnover
    )
    SELECT
        @Year, @Month,
        SUM(fs.LineTotal),
        AVG(fs.GrossMarginPercent),
        COUNT(DISTINCT fs.SalesOrderId),
        COUNT(DISTINCT fs.CustomerSk),
        -- Supplier OTD for the month
        (SELECT AVG(CAST(IsOnTime AS FLOAT))
         FROM Warehouse.SupplierPerformance sp
         JOIN Warehouse.DimDate d ON sp.OrderDateKey = d.DateKey
         WHERE d.Year = @Year AND d.Month = @Month),
        -- Inventory turnover for the month (annualized)
        (SELECT AVG(InventoryTurnover)
         FROM Mart.vw_InventoryTurnover)
    FROM Mart.FactSales fs
    JOIN Mart.DimDate d ON fs.DateKey = d.DateKey
    WHERE d.Year = @Year AND d.Month = @Month;
END;
```

### 7.9 State Machine — Data Integrity

![State Machine](diagrams/state_machine.png)

The state machine diagram documents the valid status transitions for both `FactSales` (order lifecycle) and `FactPurchases` (PO lifecycle), as well as SCD Type 2 row state transitions. This is the authoritative reference for `StatusDesc` values and `IsCurrent` logic.

### 7.10 Verification (`06_verify/verify_all.sql`)

The verification script checks every layer:

```sql
-- Row count checks
SELECT 'Staging.SalesOrderHeader' AS TableName, COUNT(*) AS RowCount FROM Staging.SalesOrderHeader
UNION ALL SELECT 'Warehouse.FactSales', COUNT(*) FROM Warehouse.FactSales
UNION ALL SELECT 'Mart.FactSales', COUNT(*) FROM Mart.FactSales;

-- SCD2 integrity check — no product should have two IsCurrent = 1 rows
SELECT ProductId, COUNT(*) AS CurrentRows
FROM Warehouse.DimProduct WHERE IsCurrent = 1
GROUP BY ProductId HAVING COUNT(*) > 1;

-- FK integrity — orphaned fact rows
SELECT COUNT(*) AS OrphanedSalesRows
FROM Mart.FactSales fs
LEFT JOIN Mart.DimProduct dp ON fs.ProductSk = dp.ProductSk
WHERE dp.ProductSk IS NULL;
```

Run `verify_all.sql` after any ETL execution to confirm data integrity before refreshing Power BI.

---

## 8. Python Implementation

### 8.1 Module Overview

```
python/
├── config.py      # Connection strings, runtime config, thresholds
├── utils.py       # DB helpers, logging setup, retry decorator
├── analytics.py   # ABC classification + RFM + K-means
├── dq_report.py   # Data quality validation → HTML
├── run.py         # CLI entry point
└── __init__.py
```

### 8.2 Configuration (`config.py`)

```python
# Connection config (environment-variable driven)
DB_CONFIG = {
    'server': os.getenv('DB_SERVER', 'localhost'),
    'database': os.getenv('DB_NAME', 'AdventureWorks2022'),
    'trusted_connection': 'yes',  # Windows Auth default
}

# ABC thresholds (industry standard, recalibrate annually)
ABC_THRESHOLDS = {
    'A': 0.80,  # Top 80% of revenue → Class A
    'B': 0.95,  # Next 15% → Class B
    # Remainder → Class C
}

# K-means config
KMEANS_CLUSTERS = 4
RANDOM_STATE = 42
```

### 8.3 ABC Product Classification (`analytics.py`)

```python
def run_abc_classification(engine):
    """
    Pareto-based ABC classification.
    Reads: Mart.FactSales + Mart.DimProduct
    Writes: Mart.ProductABC
    """
    query = """
        SELECT dp.ProductSk, dp.ProductName,
               SUM(fs.LineTotal) AS TotalRevenue
        FROM Mart.FactSales fs
        JOIN Mart.DimProduct dp ON fs.ProductSk = dp.ProductSk
        GROUP BY dp.ProductSk, dp.ProductName
        ORDER BY TotalRevenue DESC
    """
    df = pd.read_sql(query, engine)

    # Calculate revenue share and cumulative share
    total_rev = df['TotalRevenue'].sum()
    df['RevenueShare'] = df['TotalRevenue'] / total_rev
    df['CumulativeShare'] = df['RevenueShare'].cumsum()

    # Assign ABC class
    df['ABCClass'] = 'C'
    df.loc[df['CumulativeShare'] <= 0.80, 'ABCClass'] = 'A'
    df.loc[(df['CumulativeShare'] > 0.80) &
           (df['CumulativeShare'] <= 0.95), 'ABCClass'] = 'B'

    # Write to Mart.ProductABC
    df.to_sql('ProductABC', engine, schema='Mart',
              if_exists='replace', index=False)
    logger.info(f"ABC classification complete: {len(df)} products")
    return df
```

**Result:** 504 products classified — approximately 45 Class A, 120 Class B, 339 Class C.

### 8.4 RFM + K-means Customer Segmentation (`analytics.py`)

```python
def run_customer_segmentation(engine):
    """
    RFM scoring + K-means clustering.
    Reads: Mart.vw_CustomerRFM
    Writes: Mart.CustomerSegments
    """
    df = pd.read_sql("SELECT * FROM Mart.vw_CustomerRFM", engine)

    # Normalize RFM scores for clustering
    scaler = StandardScaler()
    rfm_scaled = scaler.fit_transform(
        df[['RecencyScore', 'FrequencyScore', 'MonetaryScore']]
    )

    # K-means clustering (k=4, determined by elbow method)
    kmeans = KMeans(n_clusters=4, random_state=42, n_init=10)
    df['KMeansCluster'] = kmeans.fit_predict(rfm_scaled)

    # Map clusters to business-meaningful segment labels
    # Clusters sorted by mean RFM score descending
    cluster_means = df.groupby('KMeansCluster')['RFMScore'].mean().sort_values(ascending=False)
    segment_labels = {
        cluster_means.index[0]: 'Champions',
        cluster_means.index[1]: 'Loyal',
        cluster_means.index[2]: 'At Risk',
        cluster_means.index[3]: 'Lost',
    }
    df['Segment'] = df['KMeansCluster'].map(segment_labels)

    df.to_sql('CustomerSegments', engine, schema='Mart',
              if_exists='replace', index=False)
    logger.info(f"Segmentation complete: {len(df)} customers across 4 segments")
    return df
```

**Result:** ~19,800 customers segmented into Champions, Loyal, At Risk, Lost.

### 8.5 Data Quality Framework (`dq_report.py`)

The DQ framework runs eight categories of checks across all Mart tables:

| Check Type | Description |
|------------|-------------|
| **Row count** | Validates minimum row count thresholds per table |
| **Null rate** | Flags columns with NULL rate above 5% threshold |
| **Referential integrity** | Orphaned FK rows in fact tables |
| **Duplicate keys** | Duplicate PK values |
| **Range validation** | Negative quantities, prices, margins outside expected bounds |
| **Date range** | Dates outside expected range (2011–2026) |
| **SCD2 integrity** | Products/customers with multiple IsCurrent=1 rows |
| **Completeness** | Required dimension tables have expected row counts |

Output: `reports/dq_report.html` — styled HTML report with pass/fail status per check.

### 8.6 CLI Entry Point (`run.py`)

```bash
# Run all analytics
python run.py --all

# Individual modules
python run.py --abc          # ABC classification only
python run.py --segments     # Customer segmentation only
python run.py --dq           # Data quality report only

# With custom connection
python run.py --all --server MYSERVER --database MyDB
```

---

## 9. Power BI Implementation

### 9.1 Dashboard Structure

![Dashboard Map](diagrams/dashboard_map.png)

Six pages, each mapped to a primary persona:

| Page | Persona | Primary Visuals |
|------|---------|----------------|
| **Executive Summary** | CEO | Revenue KPI, margin trend, top 5 products, monthly metrics table |
| **Sales Performance** | Sales Director | Revenue by territory map, category bar chart, time-series trend, promotion impact table |
| **Inventory Intelligence** | Ops / Warehouse | ABC scatter plot, stockout risk table, inventory turnover by category, DC stock heatmap |
| **Supplier & Procurement** | Procurement Manager | OTD% gauge, lead time variance box plot, spend by supplier bar, performance tier donut |
| **Customer Analytics** | CRM / Marketing | Segment distribution donut, RFM scatter, customer type split, geographic segment map |
| **Financial Overview** | CFO | Gross margin waterfall, margin by category table, month-over-month KPI cards, territory margin comparison |

### 9.2 Data Model in Power BI

The Power BI data model is a clean star schema connecting directly to the Mart schema. All relationships:

- `FactSales[DateKey]` → `DimDate[DateKey]`
- `FactSales[CustomerSk]` → `DimCustomer[CustomerSk]`
- `FactSales[ProductSk]` → `DimProduct[ProductSk]`
- `FactSales[PromotionId]` → `DimPromotion[PromotionId]`
- `FactSales[TerritoryId]` → `DimTerritory[TerritoryId]`
- `FactPurchases[DateKey]` → `DimDate[DateKey]`
- `FactPurchases[SupplierSk]` → `DimSupplier[SupplierSk]`
- `FactPurchases[ProductSk]` → `DimProduct[ProductSk]`
- `FactInventorySnapshot[SnapshotDateKey]` → `DimDate[DateKey]`
- `FactInventorySnapshot[ProductSk]` → `DimProduct[ProductSk]`
- `ProductABC[ProductSk]` → `DimProduct[ProductSk]`
- `CustomerSegments[CustomerSk]` → `DimCustomer[CustomerSk]`

All relationships are many-to-one (fact → dimension), single direction. No bidirectional filters (performance risk in large models).

### 9.3 Key DAX Measures

The full DAX library is in `powerbi/DAX/*.md`. Core measures by module:

**Sales Measures:**
```dax
Total Revenue = SUM(FactSales[LineTotal])

Gross Margin % = DIVIDE(SUM(FactSales[GrossMargin]), SUM(FactSales[LineTotal]), 0)

Revenue YoY Growth % =
VAR CurrentRevenue = [Total Revenue]
VAR PriorYearRevenue = CALCULATE([Total Revenue], SAMEPERIODLASTYEAR(DimDate[FullDate]))
RETURN DIVIDE(CurrentRevenue - PriorYearRevenue, PriorYearRevenue, 0)
```

**Inventory Measures:**
```dax
Products Below Reorder Point =
CALCULATE(
    COUNTROWS(FactInventorySnapshot),
    FactInventorySnapshot[OnHandQuantity] < FactInventorySnapshot[ReorderPoint]
)

Inventory Turnover =
DIVIDE(SUM(FactSales[CostTotal]), AVERAGE(FactInventorySnapshot[OnHandQuantity]))
```

**Supplier Measures:**
```dax
Supplier On-Time % =
DIVIDE(
    CALCULATE(COUNTROWS(vw_SupplierPerformance), vw_SupplierPerformance[IsOnTime] = 1),
    COUNTROWS(vw_SupplierPerformance),
    0
)
```

**Customer Measures:**
```dax
Active Customers =
DISTINCTCOUNT(FactSales[CustomerSk])

Champions Count =
CALCULATE(COUNTROWS(CustomerSegments), CustomerSegments[Segment] = "Champions")
```

### 9.4 Role-Based Views

Bookmarks in Power BI simulate persona-based views:
- **CEO Bookmark:** Executive Summary page, all KPI cards visible
- **Sales Bookmark:** Sales Performance page, territory slicer pre-set to "All"
- **Operations Bookmark:** Inventory Intelligence, ABC filter pre-set to "A"
- **Procurement Bookmark:** Supplier page, performance tier filter visible
- **Finance Bookmark:** Financial Overview, YoY comparison enabled

For production deployment: configure Power BI Row-Level Security (RLS) so each user sees only their relevant pages and data scope by default.

---

## 10. Key Findings & Recommendations

See [executive_report.md](../reports/executive_report.md) for the full findings and recommendation set with financial impact estimates.

**Summary:**

| Finding | Recommendation | Priority |
|---------|---------------|----------|
| 339 Class C SKUs generating 5% of revenue with high carrying cost | Phase out 180 dead-stock SKUs | High |
| At Risk customer cohort — historically active, recency declining | Targeted re-engagement campaign | High |
| SKUs consistently below ReorderPoint | Automate reorder triggers via SQL Agent | High |
| Supplier OTD% variance untracked | Consolidate spend with Tier 1 suppliers | Medium |
| Territory margin spread visible but unmanaged | Implement territory margin floor policy | Medium |
| No persona-based dashboard access | Configure Power BI RLS | Low |

---

## 11. Implementation Roadmap

### Phase 1 — Foundation (Complete)
- Schema design and creation
- Bronze/Silver/Gold ETL pipeline
- Star schema with SCD Type 2
- Python analytics pipeline
- Power BI dashboards (6 pages)
- Technical diagrams and documentation

### Phase 2 — Automation & Live Data (Q4 2025)
- SQL Agent job for monthly KPI materialization
- Automated reorder trigger pipeline
- Odoo ERP live connector (replace AdventureWorks batch)
- Power BI RLS configuration
- At Risk customer export to CRM

### Phase 3 — Advanced Analytics (H1 2026)
- Demand forecasting (Prophet / ARIMA on FactSales time series)
- Customer Lifetime Value prediction model
- Supplier scorecard PDF automation
- Anomaly detection on daily inventory snapshots

### Phase 4 — Scale & Govern (H2 2026)
- Azure Data Factory migration (replace SQL Agent)
- Power BI Premium workspace + scheduled refresh
- Microsoft Purview data catalog integration
- Formal data governance framework

---

## 12. Best Practices & Future Considerations

### Performance Optimization

- **Covering indexes on all FK columns** in fact tables. Implemented in `indexes.sql`. Do not remove without performance testing.
- **Pre-calculate at ETL time.** GrossMarginPercent, FulfillmentRatePercent, StatusDesc — all computed in SQL, not DAX. This is the correct pattern: SQL is faster than DAX for deterministic derived columns.
- **Views as abstraction layers.** The four analytical views (`vw_CustomerRFM`, etc.) exist to simplify Power BI but also to centralize complex logic. If the underlying tables change, update the view — not every DAX measure.
- **Avoid bidirectional relationships in Power BI.** The current model uses single-direction cross-filter. Bidirectional is a performance trap in large models.

### Security Considerations

- **Connection strings:** Never hardcode. Use environment variables (see `config.py`).
- **SQL Server logins:** Use a dedicated read-only service account for Power BI connections to the Mart schema. No write access required.
- **Row-level security:** Implement Power BI RLS before production rollout. The stakeholder map defines the access matrix.
- **Backup strategy:** The `.bak` files in `data/raw/` are the recovery point. Back up the SQL Server instance separately.

### Potential Enhancements

| Enhancement | Effort | Value |
|-------------|--------|-------|
| Demand forecasting (Prophet) | Medium | High |
| Customer Lifetime Value model | Medium | High |
| Real-time Odoo integration | High | Very High |
| Supplier scorecard automation | Low | Medium |
| Mobile Power BI optimization | Low | Medium |
| Azure Synapse migration | High | High (at scale) |
| Data catalog (Purview) | Medium | Medium |

---

## 13. Appendices

### A. SQL Script Reference

| Script | Location | Execution Order |
|--------|----------|----------------|
| Create schemas | `sql/00_setup/01_create_schemas.sql` | 1 |
| Load staging | `sql/01_staging/staging.sql` | 2 |
| Build warehouse | `sql/02_warehouse/warehouse.sql` | 3 |
| Add constraints | `sql/02_warehouse/02a_add_constraints.sql` | 4 |
| Build mart | `sql/03_mart/mart.sql` | 5 |
| Create views | `sql/04_views/*.sql` | 6 |
| Create procedures | `sql/05_procedures/sp_kpis.sql` | 7 |
| Verify | `sql/06_verify/verify_all.sql` | 8 |
| Create indexes | `sql/07_indexes/indexes.sql` | 9 |
| Seed reference data | `sql/08_post_deploy/seed_reference.sql` | 10 |

### B. Python Module Reference

| Module | Key Functions |
|--------|--------------|
| `config.py` | `get_engine()`, `ABC_THRESHOLDS`, `KMEANS_CLUSTERS` |
| `utils.py` | `get_logger()`, `retry()`, `execute_sql()` |
| `analytics.py` | `run_abc_classification()`, `run_customer_segmentation()` |
| `dq_report.py` | `run_dq_checks()`, `generate_html_report()` |
| `run.py` | CLI: `--all`, `--abc`, `--segments`, `--dq` |

### C. Power BI Measure Library Summary

| Module | Key Measures |
|--------|-------------|
| Sales | Total Revenue, Gross Margin %, Revenue YoY, Units Sold |
| Inventory | Products Below Reorder, Inventory Turnover, Dead Stock Count |
| Supplier | OTD %, Avg Lead Time, Total Spend, Tier Distribution |
| Customer | Active Customers, Segment Counts, Champions %, Avg RFM Score |
| Finance | Net Margin, Margin by Category, Monthly KPI Trend |
| Time Intelligence | YoY, QoQ, MTD, YTD (applied via DimDate) |

### D. Diagram Reference

| Diagram | File | When to Reference |
|---------|------|------------------|
| System Architecture | `docs/diagrams/architecture.png` | Overall platform overview |
| Data Flow | `docs/diagrams/data_flow.png` | ETL pipeline explanation |
| SCD Type 2 | `docs/diagrams/scd_type2.png` | Historical tracking logic |
| ERD (Mart) | `docs/diagrams/erd_mart.png` | Data model relationships |
| State Machine | `docs/diagrams/state_machine.png` | Order/PO lifecycle + SCD2 states |
| Stakeholder Map | `docs/diagrams/stakeholder_map.png` | Persona-to-dashboard alignment |
| Dashboard Map | `docs/diagrams/dashboard_map.png` | Power BI UX blueprint |

---

*For the business-facing narrative of this project, see [case_study/business_case.md](../case_study/business_case.md).*  
*For financial findings and recommendations, see [reports/executive_report.md](../reports/executive_report.md).*