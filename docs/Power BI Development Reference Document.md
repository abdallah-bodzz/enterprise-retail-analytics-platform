# Power BI Development Reference Document – Full Model (Mart Layer + Measure Tables)

**Version:** 2.0  
**Date:** June 2026  
**Author:** Abdallah A Khames  
**Purpose:** Single source of truth for Power BI developer – includes all Mart tables, relationships, and the six measure tables with complete KPI definitions.

---

## Table of Contents

1. [Mart Layer – Table Inventory](#1-mart-layer--table-inventory)  
2. [Mart Layer – Schemas & Relationships](#2-mart-layer--schemas--relationships)  
3. [Measure Tables Overview](#3-measure-tables-overview)  
4. [Measure Table: `_Sales Measures`](#4-measure-table-_sales-measures)  
5. [Measure Table: `_Time Measures`](#5-measure-table-_time-measures)  
6. [Measure Table: `_Customer Measures`](#6-measure-table-_customer-measures)  
7. [Measure Table: `_Inventory Measures`](#7-measure-table-_inventory-measures)  
8. [Measure Table: `_Supplier Measures`](#8-measure-table-_supplier-measures)  
9. [Measure Table: `_Finance Measures`](#9-measure-table-_finance-measures)  
10. [Relationship Summary (Diagram & Matrix)](#10-relationship-summary-diagram--matrix)  
11. [Data Validation & Best Practices](#11-data-validation--best-practices)

---

## 1. Mart Layer – Table Inventory

| # | Table Name | Type | Row Count (approx) | Refresh |
|---|------------|------|--------------------|---------|
| 1 | `DimDate` | Dimension | 5,844 | Daily |
| 2 | `DimCustomer` | Dimension | 19,000 | Daily |
| 3 | `DimProduct` | Dimension | 504 | Daily |
| 4 | `DimSupplier` | Dimension | 104 | Daily |
| 5 | `DimTerritory` | Dimension | 10 | Daily |
| 6 | `DimPromotion` | Dimension | 16 | Daily |
| 7 | `DimWarehouse` | Dimension | 5 | Daily |
| 8 | `BridgeProductWarehouse` | Bridge | 504 | Daily |
| 9 | `FactSales` | Fact | 121,000 | Daily |
| 10 | `FactPurchases` | Fact | 8,800 | Daily |
| 11 | `FactInventorySnapshot` | Fact | 504 | Daily |
| 12 | `FactMonthlyMetrics` | Fact | 180 (30 months × 6 metrics) | Daily |

> **Note:** Mart views (`vw_CustomerRFM`, `vw_InventoryTurnover`, etc.) are **not** imported. All required logic is implemented directly in the measure tables.

---

## 2. Mart Layer – Schemas & Relationships

### 2.1 Dimension Primary Keys

| Dimension | Primary Key |
|-----------|-------------|
| `DimDate` | `DateKey` (INT) |
| `DimCustomer` | `CustomerSk` (INT) |
| `DimProduct` | `ProductSk` (INT) |
| `DimSupplier` | `SupplierSk` (INT) |
| `DimTerritory` | `TerritoryId` (INT) |
| `DimPromotion` | `PromotionId` (INT) |
| `DimWarehouse` | `WarehouseId` (INT) |

### 2.2 Fact Table Foreign Keys

| Fact Table | Foreign Key | → Dimension | Nullable |
|------------|-------------|-------------|----------|
| `FactSales` | `DateKey` | `DimDate` | NO |
| `FactSales` | `CustomerSk` | `DimCustomer` | NO |
| `FactSales` | `ProductSk` | `DimProduct` | NO |
| `FactSales` | `PromotionId` | `DimPromotion` | YES |
| `FactSales` | `TerritoryId` | `DimTerritory` | YES |
| `FactPurchases` | `DateKey` | `DimDate` | NO |
| `FactPurchases` | `SupplierSk` | `DimSupplier` | NO |
| `FactPurchases` | `ProductSk` | `DimProduct` | NO |
| `FactInventorySnapshot` | `SnapshotDateKey` | `DimDate` | NO |
| `FactInventorySnapshot` | `ProductSk` | `DimProduct` | NO |
| `FactMonthlyMetrics` | `MonthDateKey` | `DimDate` | NO |

### 2.3 Bridge Table (Many-to-Many)

`BridgeProductWarehouse` connects `DimProduct` (via `ProductSk`) and `DimWarehouse` (via `WarehouseId`).  
**Cross-filter direction:** Both (or single from `DimProduct` → `Bridge` → `DimWarehouse`). Do **not** connect `FactSales` directly to `DimWarehouse`.

---

## 3. Measure Tables Overview

Six empty tables created via **Enter Data** (one column `_`, one blank row, then hide the `_` column).  
All measures are persisted using DAX Query View with `DEFINE MEASURE` and the **“Update model with changes”** feature.

| Measure Table | Purpose | Depends On |
|---------------|---------|-------------|
| `_Sales Measures` | Core sales, discounts, margin, top/bottom products | `FactSales`, `DimProduct`, `DimCustomer` |
| `_Time Measures` | YTD, YoY, MoM, rolling windows, trend metrics | `_Sales Measures`, `DimDate` (date table) |
| `_Customer Measures` | Acquisition, retention, RFM aggregates, CLV | `_Sales Measures`, `FactSales`, `DimCustomer` |
| `_Inventory Measures` | Stock levels, turnover, risk, coverage | `FactInventorySnapshot`, `FactMonthlyMetrics` |
| `_Supplier Measures` | Spend, fulfillment, lead time, on‑time % | `FactPurchases`, `DimSupplier`, `FactMonthlyMetrics` |
| `_Finance Measures` | P&L, contribution, break‑even, Pareto | `_Sales Measures`, `DimProduct`, `FactInventorySnapshot` |

---

## 4. Measure Table: `_Sales Measures`

**Folder / Group:** `_Sales Measures`  
**Description:** All revenue, cost, margin, order volume, discount/promotion, and product concentration metrics.

### Core Financial
| Measure Name | Description |
|--------------|-------------|
| `Total Revenue` | Sum of `LineTotal` (discounts already applied). |
| `Total Cost` | Sum of `CostTotal` (StandardCost × OrderQty). |
| `Gross Margin $` | Sum of `GrossMargin` (LineTotal – CostTotal). |
| `Gross Margin %` | `Gross Margin $` / `Total Revenue`. |

### Order Volume
| Measure Name | Description |
|--------------|-------------|
| `Total Orders` | Distinct `SalesOrderId`. |
| `Total Units Sold` | Sum of `OrderQty`. |
| `Average Order Value` | `Total Revenue` / `Total Orders`. |
| `Average Selling Price` | `Total Revenue` / `Total Units Sold`. |
| `Avg Items per Order` | `Total Units Sold` / `Total Orders`. |

### Margin per Unit/Order
| Measure Name | Description |
|--------------|-------------|
| `Gross Margin per Order` | `Gross Margin $` / `Total Orders`. |
| `Gross Margin per Unit` | `Gross Margin $` / `Total Units Sold`. |

### Discount & Promotion
| Measure Name | Description |
|--------------|-------------|
| `Discount Impact` | SUMX(OrderQty × UnitPriceDiscount) – actual dollars given away. |
| `Discount Rate %` | `Discount Impact` / `Total Revenue`. |
| `Promoted Sales Revenue` | Revenue where `PromotionId` is not blank. |
| `Non-Promoted Sales Revenue` | Revenue where `PromotionId` is blank. |
| `Promotion Attach Rate %` | `Promoted Sales Revenue` / `Total Revenue`. |
| `Promoted Margin %` | Gross margin % for promoted orders. |
| `Non-Promoted Margin %` | Gross margin % for non‑promoted orders. |
| `Promo Margin Impact Pts` | `Promoted Margin %` – `Non-Promoted Margin %` (negative = discount erosion). |

### Customer/Product Efficiency
| Measure Name | Description |
|--------------|-------------|
| `Total Customers` | Distinct `CustomerSk` (lifetime). |
| `Revenue per Customer` | `Total Revenue` / `Total Customers`. |
| `Orders per Customer` | `Total Orders` / `Total Customers`. |
| `Revenue per Product` | `Total Revenue` / distinct `ProductSk`. |

### Top/Bottom Products (for KPI cards)
| Measure Name | Description |
|--------------|-------------|
| `Top 10 Products Revenue` | Sum of revenue from top 10 products. |
| `Bottom 10 Products Revenue` | Sum of revenue from bottom 10 products. |
| `Top Product Name` | Name of highest‑revenue product (dynamic text). |
| `Top Product Revenue` | Revenue value of top product. |

### Diagnostics (hide in production – underscore prefix)
| Measure Name | Description |
|--------------|-------------|
| `_DQ_NullCustomerCount` | Rows with missing `CustomerSk`. |
| `_DQ_NullProductCount` | Rows with missing `ProductSk`. |
| `_DQ_NegativeRevenueCount` | Rows with `LineTotal` < 0. |
| `_DQ_ZeroPriceCount` | Rows with `UnitPrice` ≤ 0. |
| `_DQ_ActivePromotionCount` | Distinct `PromotionId` used (excluding NULL). |

---

## 5. Measure Table: `_Time Measures`

**Folder:** `_Time Measures`  
**Description:** Time intelligence – YTD, YoY, MoM, QoQ, rolling windows, and pre‑aggregated monthly metrics.  
**Dependencies:** `_Sales Measures` and `DimDate` marked as date table on `FullDate`.

### YTD & Prior Year
| Measure Name | Description |
|--------------|-------------|
| `Revenue YTD` | Year‑to‑date revenue (calendar year). |
| `Revenue PY` | Revenue same period prior year. |
| `Revenue YTD PY` | YTD revenue for same period prior year. |

### YoY Metrics
| Measure Name | Description |
|--------------|-------------|
| `Revenue YoY Change $` | Absolute change vs prior year. |
| `Revenue YoY %` | Percentage change vs prior year (BLANK if no prior). |
| `Revenue YTD vs PY $` | YTD dollar change vs prior year. |
| `Revenue YTD vs PY %` | YTD percentage change. |
| `Orders YoY %` | Year‑over‑year change in order count. |
| `Gross Margin % YoY Change` | Percentage point change in margin vs prior year. |

### MoM & QoQ
| Measure Name | Description |
|--------------|-------------|
| `Revenue MoM Change $` | Absolute change vs previous month. |
| `Revenue MoM %` | Percentage change vs previous month. |
| `Gross Margin % MoM Change` | Margin point change vs previous month. |
| `Revenue QoQ %` | Percentage change vs previous quarter. |

### Rolling Windows
| Measure Name | Description |
|--------------|-------------|
| `Revenue Rolling 12M` | Sum of last 12 months revenue. |
| `Revenue Rolling 3M` | Sum of last 3 months revenue. |
| `Gross Margin % Rolling 12M` | Weighted margin over last 12 months. |

### Pre‑aggregated Monthly Metrics (use in line charts for performance)
| Measure Name | Source `FactMonthlyMetrics` |
|--------------|----------------------------|
| `Monthly Revenue` | MetricName = "Revenue" |
| `Monthly Gross Margin %` | "GrossMarginPercent" |
| `Monthly Orders` | "OrderCount" |
| `Monthly Active Customers` | "ActiveCustomers" |
| `Monthly Inventory Turnover` | "InventoryTurnover" |
| `Monthly Supplier On-Time %` | "SupplierOnTimePercent" |

### Executive Utilities
| Measure Name | Description |
|--------------|-------------|
| `Best Month Revenue` | Highest monthly revenue. |
| `Worst Month Revenue` | Lowest monthly revenue. |
| `Current Period Label` | e.g., "Jun 2026" from max date in context. |
| `Previous Period Label` | Month prior to current label. |
| `YoY Trend Icon` | ▲▲ / ▲ / → / ▼ / ▼▼ based on YoY %. |

### Diagnostics (hide)
| Measure Name | Description |
|--------------|-------------|
| `_DateRangeStart` | First year in `DimDate`. |
| `_DateRangeEnd` | Last year in `DimDate`. |
| `_DateTableValidated` | 1 if date table works, else 0. |

---

## 6. Measure Table: `_Customer Measures`

**Folder:** `_Customer Measures`  
**Description:** Acquisition, retention, RFM aggregates, lifetime value proxies, churn risk, concentration.  
**Dependencies:** `_Sales Measures`, `FactSales`, `DimDate`.

### Counts & Acquisition
| Measure Name | Description |
|--------------|-------------|
| `Total Distinct Customers` | Lifetime distinct customers. |
| `Active Customers L12M` | Customers with order in last 12 months. |
| `Active Customers Current Month` | Customers active this month. |
| `New Customers (Period)` | First purchase within selected date range (recommended). |

### Repeat & Retention
| Measure Name | Description |
|--------------|-------------|
| `Repeat Customers` | Customers with >1 order (lifetime). |
| `Repeat Rate %` | `Repeat Customers` / `Total Distinct Customers`. |
| `Repeat Rate (Period) %` | Repeat rate within current date range. |
| `Customer Retention Rate %` | YoY retention: active this year who were active last year. |

### Value Metrics
| Measure Name | Description |
|--------------|-------------|
| `Avg Revenue per Customer` | Lifetime revenue / total customers. |
| `Avg Revenue per Active Customer` | Revenue / active customers L12M. |
| `Avg Orders per Customer` | Total orders / total customers. |
| `CLV Proxy (12M)` | `Avg Revenue per Active Customer` × (1 + `Repeat Rate %`). |

### RFM Aggregates (model‑level)
| Measure Name | Description |
|--------------|-------------|
| `RFM Avg Recency Days` | Average days since last purchase across all customers. |
| `RFM Avg Frequency` | Average distinct orders per customer. |
| `RFM Avg Monetary` | Average revenue per customer. |

### Concentration & Health
| Measure Name | Description |
|--------------|-------------|
| `Top 20% Customer Revenue %` | Revenue share of top 20% of customers (Pareto). |
| `Churn Risk Score` | 0‑100 based on recency (higher = riskier). |
| `Avg Customer Tenure Months` | Average months since first purchase. |

### Trend (pre‑aggregated)
| Measure Name | Description |
|--------------|-------------|
| `Monthly Active Customers (Trend)` | From `FactMonthlyMetrics` (fast line chart). |

### Diagnostics (hide)
| Measure Name | Description |
|--------------|-------------|
| `_DataValidation` | PASS if revenue, orders, customers exist. |
| `_LastRefreshDate` | Current datetime. |

---

## 7. Measure Table: `_Inventory Measures`

**Folder:** `_Inventory Measures`  
**Description:** Stock levels, safety stock, stockout risk, turnover, DIO. **No ABC classification** (ABC can be added later as calculated columns on `DimProduct`).  
**Dependencies:** `FactInventorySnapshot`, `FactMonthlyMetrics`, `DimDate`.

### Stock Levels
| Measure Name | Description |
|--------------|-------------|
| `Total On Hand Qty` | Sum of `OnHandQuantity`. |
| `Total Safety Stock Level` | Sum of `SafetyStockLevel`. |
| `Total Reorder Point` | Sum of `ReorderPoint`. |

### Stock Health & Risk
| Measure Name | Description |
|--------------|-------------|
| `Below Safety Stock Count` | Products where OnHand < SafetyStock. |
| `Stockout Risk Count` | Products where OnHand ≤ ReorderPoint. |
| `Stockout Risk %` | Risk count / total products. |
| `Inventory Coverage Ratio` | `Total On Hand` / `Total Safety Stock`. |

### Turnover & DIO (date‑aware)
| Measure Name | Description |
|--------------|-------------|
| `Inventory Turnover` | Average monthly turnover from `FactMonthlyMetrics` (respects date slicers). |
| `Days Inventory Outstanding` | 365 / `Inventory Turnover`. |
| `Inventory Turnover Current Month` | Turnover for current calendar month. |

### Trend (pre‑aggregated)
| Measure Name | Description |
|--------------|-------------|
| `Monthly Inventory Turnover (Trend)` | From `FactMonthlyMetrics` – use in line charts. |

### Diagnostics (hide)
| Measure Name | Description |
|--------------|-------------|
| `_SnapshotFreshness` | Latest date in `FactInventorySnapshot`. |

---

## 8. Measure Table: `_Supplier Measures`

**Folder:** `_Supplier Measures`  
**Description:** Procurement spend, fulfillment, rejection, on‑time delivery, lead times, preferred supplier analysis.  
**Dependencies:** `FactPurchases`, `DimSupplier`, `FactMonthlyMetrics`, `DimDate`.

### Spend & Volume
| Measure Name | Description |
|--------------|-------------|
| `Total Purchase Spend` | Sum of `LineTotal` in `FactPurchases`. |
| `Total Purchase Orders` | Distinct `PurchaseOrderId`. |
| `Total Units Ordered` | Sum of `OrderQty`. |
| `Total Units Received` | Sum of `ReceivedQty`. |
| `Total Units Rejected` | Sum of `RejectedQty`. |

### Quality & Fulfillment
| Measure Name | Description |
|--------------|-------------|
| `Rejection Rate %` | `Total Units Rejected` / `Total Units Received`. |
| `Avg Fulfillment Rate %` | Average of `FulfillmentRatePercent`. |

### Order Status
| Measure Name | Description |
|--------------|-------------|
| `Completed Orders Count` | Status = 4. |
| `Pending Orders Count` | Status = 1. |
| `Approved Orders Count` | Status = 2. |
| `Rejected Orders Count` | Status = 3. |
| `Order Completion Rate %` | Completed / total. |

### On‑Time Delivery (date‑aware)
| Measure Name | Description |
|--------------|-------------|
| `Supplier On-Time %` | From `FactMonthlyMetrics` (respects slicers). |
| `Supplier On-Time Current Month` | Current month OTP. |

### Lead Time
| Measure Name | Description |
|--------------|-------------|
| `Avg Lead Time Days` | Average days between order date and ship date. |
| `Median Lead Time Days` | Median lead time (robust). |

### Preferred & Active Suppliers
| Measure Name | Description |
|--------------|-------------|
| `Preferred Supplier Spend %` | Spend with `PreferredStatus = TRUE`. |
| `Active Supplier Count` | Suppliers with `IsActive = TRUE`. |
| `Spend per Supplier` | Total spend / active supplier count. |

### Risk & Concentration
| Measure Name | Description |
|--------------|-------------|
| `Purchase Spend YoY %` | Year‑over‑year change in spend. |
| `HighRisk Supplier Spend` | Spend with `CreditRating >= 4`. |
| `HighRisk Spend %` | High‑risk spend / total spend. |

### Trend (pre‑aggregated)
| Measure Name | Description |
|--------------|-------------|
| `Monthly Supplier OTP (Trend)` | From `FactMonthlyMetrics`. |
| `Monthly Purchase Spend (Trend)` | Monthly spend (falls back to `FactPurchases`). |

### Diagnostics (hide)
| Measure Name | Description |
|--------------|-------------|
| `_DataValidation` | PASS if spend, active suppliers, OTP exist. |
| `_LastPurchaseOrderDate` | Max date in `FactPurchases`. |

---

## 9. Measure Table: `_Finance Measures`

**Folder:** `_Finance Measures`  
**Description:** P&L core, contribution, break‑even, Pareto, profitability by category, efficiency ratios.  
**Dependencies:** `_Sales Measures`, `DimProduct`, `FactInventorySnapshot`.

### P&L Core
| Measure Name | Description |
|--------------|-------------|
| `Net Revenue` | Alias for `Total Revenue`. |
| `COGS` | Alias for `Total Cost`. |
| `Gross Profit` | Alias for `Gross Margin $`. |
| `Gross Profit Margin %` | Alias for `Gross Margin %`. |

### Contribution & Per‑Unit
| Measure Name | Description |
|--------------|-------------|
| `Contribution Margin per Unit` | `Gross Profit` / `Total Units Sold`. |
| `Contribution Margin per Order` | `Gross Profit` / `Total Orders`. |
| `Gross Profit per Customer` | `Gross Profit` / distinct customers. |

### Break‑Even & Benchmarks
| Measure Name | Description |
|--------------|-------------|
| `Break-Even Revenue Estimate` | `COGS` / `Gross Profit Margin %` (simplified). |
| `Operating Leverage Proxy` | `Gross Profit` / `COGS`. |
| `Return on Sales %` | Same as `Gross Profit Margin %`. |

### Pareto & Concentration
| Measure Name | Description |
|--------------|-------------|
| `Revenue Top 20pct Products %` | Revenue share of top 20% SKUs. |
| `Revenue Top 10 Products %` | Revenue share of top 10 products. |
| `Active Product Count` | Products with revenue > 0. |
| `Avg Revenue per Active Product` | `Total Revenue` / `Active Product Count`. |

### Profitability by Category
| Measure Name | Description |
|--------------|-------------|
| `Revenue per Category` | Average revenue per category (visual helper). |
| `Most Profitable Category Revenue` | Revenue of highest‑margin category. |
| `Most Profitable Category Name` | Name of highest‑margin category. |
| `Least Profitable Category Name` | Name of lowest‑margin category. |

### YoY Financial Trends
| Measure Name | Description |
|--------------|-------------|
| `Gross Profit YoY %` | Year‑over‑year change in gross profit. |
| `COGS YoY %` | Year‑over‑year change in COGS. |

### Efficiency Ratios
| Measure Name | Description |
|--------------|-------------|
| `GMROI Proxy` | `Gross Profit` / average inventory value (simplified). |
| `Revenue per Employee (Proxy)` | Assumes 100 employees – override with actual count. |

### Dynamic Labels
| Measure Name | Description |
|--------------|-------------|
| `Top Product by Revenue` | Name of highest‑revenue product. |
| `Top Product Revenue_` | Revenue of top product. |
| `Profitability Status` | Text: Excellent / Good / Fair / Poor / Critical. |

### Diagnostics (hide)
| Measure Name | Description |
|--------------|-------------|
| `_DataValidation_` | PASS if revenue, COGS, margin exist. |
| `_ProductCoverage` | Active products / total products. |

---

## 10. Relationship Summary (Diagram & Matrix)

### Visual Relationship Diagram

```
DimDate ◄──── FactSales
DimDate ◄──── FactPurchases
DimDate ◄──── FactMonthlyMetrics
DimDate ◄──── FactInventorySnapshot

DimCustomer ◄──── FactSales

DimProduct ◄──── FactSales
DimProduct ◄──── FactPurchases
DimProduct ◄──── FactInventorySnapshot
DimProduct ◄──── BridgeProductWarehouse

DimSupplier ◄──── FactPurchases

DimPromotion ◄──── FactSales

DimTerritory ◄──── FactSales

DimWarehouse ◄──── BridgeProductWarehouse
```

### Measure Tables – No Relationships

All six measure tables (`_Sales Measures`, `_Time Measures`, `_Customer Measures`, `_Inventory Measures`, `_Supplier Measures`, `_Finance Measures`) are **standalone** tables containing only measures. They have **no relationships** to any Mart tables. Measures inside them reference Mart tables directly via DAX.

### Key Relationship Rules

| Rule | Explanation |
|------|-------------|
| `BridgeProductWarehouse` cross‑filter direction | Set to **Both** or single from `DimProduct` → `Bridge` → `DimWarehouse`. |
| `DimDate` must be marked as date table | Right‑click `DimDate` → “Mark as date table” → `FullDate` column. |
| Do **not** connect `FactSales` directly to `DimWarehouse` | Always go through `DimProduct` → `BridgeProductWarehouse` → `DimWarehouse`. |

---

## 11. Data Validation & Best Practices

### Before Building Dashboards

- [ ] All 12 Mart tables imported and relationships verified.
- [ ] `DimDate` marked as date table on `FullDate`.
- [ ] All six measure tables created (one column `_`, one blank row, then hide `_` column).
- [ ] All measures deployed via DAX Query View (run each script, click “Update model with changes”).
- [ ] Run diagnostic measures (`_DataValidation`, `_DateTableValidated`) – they should return “PASS” or 1.
- [ ] Hide all diagnostic measures (start with `_`) and the `_` column from end users.

### Measure Dependency Order

When creating measures, always follow this order (already reflected in the scripts):

1. `_Sales Measures` (base)
2. `_Time Measures` (depends on `_Sales Measures`)
3. `_Customer Measures` (depends on `_Sales Measures`)
4. `_Inventory Measures` (depends on Mart facts only)
5. `_Supplier Measures` (depends on Mart facts only)
6. `_Finance Measures` (depends on `_Sales Measures`)

### Performance Notes

- Use `Monthly Revenue`, `Monthly Active Customers (Trend)`, etc. in line charts instead of aggregating `FactSales` – these are **pre‑aggregated** and 10‑100x faster.
- Avoid using `TOPN` inside large iterators – the provided measures are optimised for production.

### Future Enhancements (Optional)

- Add `ABC Class` calculated column on `DimProduct` to enable inventory classification measures (Class A/B/C counts, Dead Stock).
- Add RFM segmentation calculated columns on `DimCustomer` to enable `Champions Count`, `At Risk Customers`, etc. (commented out in `_Customer Measures`).
- Replace `Revenue per Employee (Proxy)` with actual employee dimension.

---

**Document Version:** 2.0 – Production ready  
**Last Updated:** June 2026  
**Maintained by:** Abdallah A Khames