## Analysis – Mart Layer Documentation Status

we now have **18 objects** (tables + views) in the Mart schema. The team needs a clear reference.

### Observations

| What’s Good | What Needs Work |
|-------------|-----------------|
| Core dimensions (Customer, Date, Product, Supplier) are solid. | Duplicate view: `vw_SupplierPerformance` vs `vw_SupplierPerformance_Enhanced`. The enhanced version is superior; drop the old one. |
| Fact tables (Sales, Purchases) have correct grain. | `FactInventoryMovements` is a placeholder (SALE only) – must be documented as limited. |
| Analytical views (RFM, SalesPerformance, InventoryTurnover, ProductProfitability) are rich and Power‑BI ready. | `CustomerSegments` (Python) and `vw_CustomerRFM` (SQL) overlap. Decide which to use. |
| `MonthlyKPIs` table with YoY and target status is production‑grade. | No index recommendations included. Add a note for the team. |

**Recommendation:**  
- Keep only `vw_SupplierPerformance_Enhanced`, drop `vw_SupplierPerformance`.  
- Use `vw_CustomerRFM` for SQL‑only segments; `CustomerSegments` for Python‑generated (requires script).  
- Provide a **single reference document** with grain, key columns, and Power BI usage notes.

Below is the final **data dictionary / cheat sheet** for the team.

---

# Mart Layer Reference – Power BI Team

## Quick Navigation

- [Dimension Tables](#dimension-tables)
- [Fact Tables](#fact-tables)
- [Analytical Views](#analytical-views)
- [Python-Generated Tables](#python-generated-tables)
- [Join Map & Dashboard Mapping](#join-map--dashboard-mapping)

---

## Dimension Tables

### `Mart.DimCustomer`
**Grain:** One row per customer (current state)  
**Key:** `CustomerSk`  
**Rows:** ~19,800  

| Column | Type | Description |
|--------|------|-------------|
| CustomerSk | INT | Surrogate key (join to FactSales) |
| CustomerId | INT | Business key |
| CustomerName | VARCHAR(100) | Person or store name |
| TerritoryId | INT | Sales territory ID |
| TerritoryName | VARCHAR(50) | e.g., 'Northwest' |
| CustomerType | VARCHAR(20) | 'Person' or 'Store' |

**Power BI:** Use as filter on territory or type.

---

### `Mart.DimDate`
**Grain:** One row per day (2011‑2026)  
**Key:** `DateKey`  
**Rows:** 5,844  

| Column | Description |
|--------|-------------|
| DateKey | yyyyMMdd (join) |
| FullDate | Actual date |
| Year, Quarter, Month, MonthName | Calendar hierarchy |
| IsWeekend | 1 = Saturday/Sunday |
| FiscalYear, FiscalQuarter, FiscalMonth | Oct‑Sep fiscal year |
| FiscalYearLabel | e.g., 'FY2014' |
| IsUSHoliday | New Year, July 4, Veterans Day, Christmas |
| IsBusinessDay | Not weekend & not holiday |

**Power BI:** Mark as date table. Use `FiscalYearLabel` for retail reporting.

---

### `Mart.DimProduct`
**Grain:** One row per product (current state)  
**Key:** `ProductSk`  
**Rows:** 504  

| Column | Description |
|--------|-------------|
| ProductSk, ProductId | Surrogate + business key |
| ProductName, ProductNumber | |
| StandardCost, ListPrice | |
| ProductCategory, ProductSubcategory | |
| GrossMarginPct | (ListPrice – StandardCost)/ListPrice |
| MarginTier | 'High' (≥40%), 'Mid' (20‑40%), 'Low' (<20%) |
| PriceBand | 'Premium' (≥500), 'Mid' (100‑499), 'Budget' (<100) |

**Power BI:** Use `MarginTier` and `PriceBand` for segmentation.

---

### `Mart.DimSupplier`
**Grain:** One row per vendor  
**Key:** `SupplierSk`  
**Rows:** 104  

| Column | Description |
|--------|-------------|
| SupplierSk, SupplierId | Surrogate + business key |
| SupplierName | |
| CreditRating | 1=Excellent … 5=Very Poor |
| CreditRatingDesc | Decoded |
| PreferredStatus, IsActive | |

---

### `Mart.DimWarehouse`
**Grain:** 5 hardcoded warehouses (placeholder)  
**Key:** `WarehouseId`  

| Column | Value |
|--------|-------|
| WarehouseId | 1..5 |
| WarehouseName | e.g., 'North Distribution Center' |
| Location | City, State |

**Note:** Not yet linked to facts. For future use.

---

## Fact Tables

### `Mart.FactSales`
**Grain:** One row per sales order line item  
**Rows:** ~121,000  
**Foreign keys:** `DateKey`, `CustomerSk`, `ProductSk`

| Column | Description |
|--------|-------------|
| SalesOrderId, SalesOrderDetailId | Order and line ID |
| DateKey, CustomerSk, ProductSk | Joins to dimensions |
| TerritoryId | Denormalised sales territory |
| OrderQty, UnitPrice, UnitPriceDiscount | |
| LineTotal | Revenue |
| StandardCost, CostTotal | From product master at sale time |
| GrossMargin | LineTotal – CostTotal |

**Power BI:** Core fact table for all sales measures.

---

### `Mart.FactPurchases`
**Grain:** One row per purchase order header  
**Rows:** ~4,000  
**Keys:** `PurchaseOrderId` (PK), `DateKey`, `SupplierSk`

| Column | Description |
|--------|-------------|
| Status | 1=Pending,2=Approved,3=Rejected,4=Completed |
| StatusDesc | Decoded |
| ShipDate | Actual ship date |
| SubTotal, TaxAmt, Freight, TotalDue | |

**Power BI:** Use for procurement analytics.

---

### `Mart.FactInventoryMovements` (Limited)
**Grain:** One row per movement (SALE only in Phase 1)  
**Rows:** ~8,000  

| Column | Description |
|--------|-------------|
| MovementDateKey, ProductSk, WarehouseId | |
| QuantityChange | Negative = sale |
| EndingQuantity | Stock after movement |
| MovementType | Only 'SALE' – no receipts |

**Limitation:** Not suitable for inventory valuation. Use `vw_InventoryTurnover` instead.

---

### `Mart.MonthlyKPIs`
**Grain:** One row per KPI per month (8 KPIs × months)  
**Rows:** ~400  

| Column | Description |
|--------|-------------|
| KPIYear, KPIMonth | |
| KPIName | Revenue, GrossMarginPercent, OrderCount, ActiveCustomers, SupplierOnTimePercent, InventoryTurnover |
| KPIValue | Actual |
| PriorYearValue | Same month previous year |
| YoYChangePct | % change |
| KPITarget | Benchmark (defined in stored procedure) |
| KPIStatus | 'Above Target', 'On Track', 'Below Target' |

**Power BI:** Executive dashboard with status indicators.

---

## Analytical Views

### `Mart.vw_SalesPerformance`
**Grain:** Day + Territory + ProductCategory + ProductSubcategory  
**Adds:** AvgOrderValue, MoMRevenueGrowthPct, YTDRevenue, DiscountImpact  

**Use:** Sales trend charts, territory comparisons.

---

### `Mart.vw_InventoryTurnover`
**Grain:** One row per product  
**Adds:** InventoryTurnover, DaysInventoryOutstanding, GMROI, StockHealthFlag, IsUnderstocked, IsOverstocked, ABCClass  

**Depends on:** `ProductABC` (if not run, ABCClass = NULL)  
**Use:** Inventory intelligence page.

---

### `Mart.vw_ProductProfitability`
**Grain:** One row per product  
**Adds:** RevenueRank, ProfitRank, ProfitabilityQuintile, ProfitabilityTier (Star/Solid/Average/Weak/Review)  

**Use:** Product performance matrix.

---

### `Mart.vw_CustomerRFM`
**Grain:** One row per customer  
**Adds:** RecencyDays, Frequency, Monetary, RFMScore, SegmentLabel (Champions/Loyal/At Risk/Lost)  

**Use:** Customer analytics – no Python dependency.

---

### `Mart.vw_SupplierPerformance_Enhanced` (use this, drop the old)
**Grain:** One row per supplier  
**Adds:** TotalOrders, OnTimeOrders, LateOrders, OnTimePercent, AvgLeadTimeDays, LeadTimeVariance, TotalSpend, PerformanceTier (Excellent/Good/Fair/Poor)  

**Business rules for tier:**  
- Excellent: ≥90% on‑time  
- Good: 75‑89%  
- Fair: 50‑74%  
- Poor: <50%

**Use:** Supplier scorecard, procurement dashboard.

---

## Python-Generated Tables

These are written by `analytics.py` and can be refreshed independently.

### `Mart.ProductABC`
**Grain:** One row per product  
**Columns:** ProductSk, TotalRevenue, CumulativeSharePct, ABCClass ('A','B','C')  

**Rules:** A = top 70% revenue, B = next 20%, C = bottom 10%.

---

### `Mart.CustomerSegments`
**Grain:** One row per customer  
**Columns:** CustomerSk, RecencyDays, Frequency, Monetary, RecencyScore, FrequencyScore, MonetaryScore, Cluster, SegmentLabel  

**Segment labels:** Champions (highest spend), Loyal, At Risk, Lost.  
**Note:** Requires Python to run. Use `vw_CustomerRFM` as fallback.

---

## Join Map & Dashboard Mapping

### Relationships
```
FactSales → DimCustomer (CustomerSk)
FactSales → DimProduct (ProductSk)
FactSales → DimDate (DateKey)

FactPurchases → DimSupplier (SupplierSk)
FactPurchases → DimDate (DateKey)

ProductABC → DimProduct (ProductSk)
CustomerSegments → DimCustomer (CustomerSk)

All views are built on the above tables.
```

### Dashboard Page to Primary Objects

| Page | Primary Objects |
|------|-----------------|
| Executive Summary | `MonthlyKPIs`, `vw_SalesPerformance` (aggregated to month) |
| Sales Performance | `FactSales`, `vw_SalesPerformance`, `DimDate`, `DimProduct` |
| Inventory Intelligence | `vw_InventoryTurnover`, `ProductABC`, `DimProduct` |
| Supplier & Procurement | `vw_SupplierPerformance_Enhanced`, `FactPurchases`, `DimSupplier` |
| Customer Analytics | `vw_CustomerRFM`, `CustomerSegments`, `DimCustomer` |
| Financial Overview | `FactSales`, `MonthlyKPIs`, `vw_ProductProfitability` |

---

## Known Limitations (Document in Power BI)

| Limitation | Impact | Mitigation |
|------------|--------|-------------|
| Negative gross margins | Some products show loss | Accept as source data reality; add filter if needed |
| Inventory SALE-only | Turnover is directional | Use `vw_InventoryTurnover` with caution |
| Supplier on‑time simulated | Expected delivery = OrderDate+7 days | Label charts "simulated" |
| Python tables not updated | CustomerSegments may be stale | Schedule `analytics.py` or use `vw_CustomerRFM` |
| No indexes on Mart | Large queries may be slow | Run index creation script (provided separately) |

---

## Index Recommendations (run after enhancements)

```sql
CREATE INDEX IX_FactSales_DateKey ON Mart.FactSales(DateKey);
CREATE INDEX IX_FactSales_ProductSk ON Mart.FactSales(ProductSk);
CREATE INDEX IX_FactSales_CustomerSk ON Mart.FactSales(CustomerSk);
CREATE INDEX IX_MonthlyKPIs_Year_Month ON Mart.MonthlyKPIs(KPIYear, KPIMonth);
```

---

**Document version:** 1.0  
**Last updated:** 2026-06-08