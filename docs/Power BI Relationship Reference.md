# Power BI Relationship Reference – Mart Layer

**Developer:** Abdallah A Khames  
**Version:** 1.0  
**Date:** 2026-06-10  
**Purpose:** Official relationship mapping for the `mart` schema in Power BI semantic model.

---

## 1. Relationship Summary

| # | From (Fact / Bridge) | Column | To (Dimension) | Column | Cardinality | Cross Filter Direction |
|---|----------------------|--------|----------------|--------|-------------|------------------------|
| 1 | FactSales | DateKey | DimDate | DateKey | Many-to-One | Single |
| 2 | FactSales | CustomerSk | DimCustomer | CustomerSk | Many-to-One | Single |
| 3 | FactSales | ProductSk | DimProduct | ProductSk | Many-to-One | Single |
| 4 | FactSales | PromotionId | DimPromotion | PromotionId | Many-to-One | Single |
| 5 | FactSales | TerritoryId | DimTerritory | TerritoryId | Many-to-One | Single |
| 6 | FactPurchases | DateKey | DimDate | DateKey | Many-to-One | Single |
| 7 | FactPurchases | SupplierSk | DimSupplier | SupplierSk | Many-to-One | Single |
| 8 | FactPurchases | ProductSk | DimProduct | ProductSk | Many-to-One | Single |
| 9 | FactInventorySnapshot | SnapshotDateKey | DimDate | DateKey | Many-to-One | Single |
| 10 | FactInventorySnapshot | ProductSk | DimProduct | ProductSk | Many-to-One | Single |
| 11 | FactMonthlyMetrics | MonthDateKey | DimDate | DateKey | Many-to-One | Single |
| 12 | BridgeProductWarehouse | ProductSk | DimProduct | ProductSk | Many-to-One | Single |
| 13 | BridgeProductWarehouse | WarehouseId | DimWarehouse | WarehouseId | Many-to-One | Single |

---

## 2. Relationship Details

### 2.1 Core Sales Star

**FactSales – DimDate**  
- Join: `FactSales[DateKey] = DimDate[DateKey]`  
- Enables time‑intelligence (YTD, MTD, YoY).  
- Clustered index on `(DateKey, ProductSk)` in SQL – optimal for date filtering.

**FactSales – DimCustomer**  
- Join: `FactSales[CustomerSk] = DimCustomer[CustomerSk]`  
- Provides customer attributes (name, type, territory).  
- Current‑only dimension (SCD2 filtered to `IsCurrent = 1` in mart build).

**FactSales – DimProduct**  
- Join: `FactSales[ProductSk] = DimProduct[ProductSk]`  
- Supplies product hierarchy, cost, and list price.

**FactSales – DimPromotion**  
- Join: `FactSales[PromotionId] = DimPromotion[PromotionId]`  
- `PromotionId` can be NULL (no promotion applied).  
- Power BI automatically handles NULLs – no special filter needed.

**FactSales – DimTerritory**  
- Join: `FactSales[TerritoryId] = DimTerritory[TerritoryId]`  
- Enables geographic roll‑ups (Country, Group).  
- Territory is also denormalized into `DimCustomer` – use this dimension for region‑only analysis.

### 2.2 Procurement Star

**FactPurchases – DimDate**  
- Join: `FactPurchases[DateKey] = DimDate[DateKey]`  
- Order date, not ship date.

**FactPurchases – DimSupplier**  
- Join: `FactPurchases[SupplierSk] = DimSupplier[SupplierSk]`  
- Supplier attributes (credit rating, preferred status).

**FactPurchases – DimProduct**  
- Join: `FactPurchases[ProductSk] = DimProduct[ProductSk]`  
- Allows product‑level purchase analysis.

### 2.3 Inventory Star

**FactInventorySnapshot – DimDate**  
- Join: `FactInventorySnapshot[SnapshotDateKey] = DimDate[DateKey]`  
- Snapshot date (last sales date in source data).

**FactInventorySnapshot – DimProduct**  
- Join: `FactInventorySnapshot[ProductSk] = DimProduct[ProductSk]`  
- Provides on‑hand quantity per product at snapshot time.

### 2.4 Monthly Metrics

**FactMonthlyMetrics – DimDate**  
- Join: `FactMonthlyMetrics[MonthDateKey] = DimDate[DateKey]`  
- MonthDateKey is the first day of the month (e.g., 20250101 for Jan 2025).  
- Each month has multiple rows, one per `MetricName` (Revenue, GrossMarginPercent, OrderCount, ActiveCustomers, SupplierOnTimePercent, InventoryTurnover).  
- To visualise a metric, filter by `MetricName` and use `MetricValue`.

### 2.5 Many‑to‑Many Bridge: Product ↔ Warehouse

**BridgeProductWarehouse – DimProduct**  
- Join: `BridgeProductWarehouse[ProductSk] = DimProduct[ProductSk]`  
- One product can have multiple warehouse allocations.

**BridgeProductWarehouse – DimWarehouse**  
- Join: `BridgeProductWarehouse[WarehouseId] = DimWarehouse[WarehouseId]`  
- One warehouse can store many products.

**How to use in DAX (example – sales by warehouse):**  
```dax
Sales by Warehouse = 
SUMX(
    BridgeProductWarehouse,
    CALCULATE(SUM(FactSales[LineTotal])) * BridgeProductWarehouse[AllocationPercent] / 100
)
```
- `AllocationPercent` indicates what fraction of product sales is attributed to each warehouse.
- `IsPrimary` flag identifies the main warehouse for a product.

---

## 3. Relationship Diagram (Text)

```
DimDate ◄──── FactSales
DimDate ◄──── FactPurchases
DimDate ◄──── FactInventorySnapshot
DimDate ◄──── FactMonthlyMetrics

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

---

## 4. Integrity Notes

| Relationship | NULL Handling | Orphan Risk |
|--------------|---------------|--------------|
| FactSales → DimPromotion | PromotionId can be NULL (no promotion) – allowed, no orphan | None (row exists without promotion) |
| All others | Foreign key columns are NOT NULL in fact tables | Verified by SQL foreign keys in warehouse layer |

**Power BI setting for all relationships:**  
- Cardinality: **Many-to-One**  
- Cross filter direction: **Single** (unless bridge table requires Both)  
- Assume referential integrity: **None** (default – safe for all)

---

## 5. all relationships in the power bi using dax

```dax
EVALUATE
SELECTCOLUMNS(
    INFO.VIEW.RELATIONSHIPS(),
    "Relationship Summary", [Relationship],
    "From Table", [FromTable],
    "From Column", [FromColumn],
    "Cardinality (From)", [FromCardinality],
    "To Table", [ToTable],
    "To Column", [ToColumn],
    "Cardinality (To)", [ToCardinality],
    "Cross Filter Direction", [CrossFilteringBehavior],
    "Is Active", IF([IsActive] = TRUE(), "Yes", "No")
)
ORDER BY 
    [From Table] ASC, 
    [Is Active] DESC
```

the output:
```
[Relationship Summary]	[From Table]	[From Column]	[Cardinality (From)]	[To Table]	[To Column]	[Cardinality (To)]	[Cross Filter Direction]	[Is Active]
'Mart BridgeProductWarehouse'[WarehouseId] *[<-]1 'Mart DimWarehouse'[WarehouseId]	Mart BridgeProductWarehouse	WarehouseId	Many	Mart DimWarehouse	WarehouseId	One	OneDirection	Yes
'Mart BridgeProductWarehouse'[ProductSk] 1[<->]1 'Mart DimProduct'[ProductSk]	Mart BridgeProductWarehouse	ProductSk	One	Mart DimProduct	ProductSk	One	BothDirections	Yes
'Mart DimProduct'[ProductSk] 1[<->]1 'Mart BridgeProductWarehouse'[ProductSk]	Mart DimProduct	ProductSk	One	Mart BridgeProductWarehouse	ProductSk	One	BothDirections	Yes
'Mart FactInventorySnapshot'[SnapshotDateKey] *[<-]1 'Mart DimDate'[DateKey]	Mart FactInventorySnapshot	SnapshotDateKey	Many	Mart DimDate	DateKey	One	OneDirection	Yes
'Mart FactInventorySnapshot'[ProductSk] *[<->]1 'Mart DimProduct'[ProductSk]	Mart FactInventorySnapshot	ProductSk	Many	Mart DimProduct	ProductSk	One	BothDirections	Yes
'Mart FactMonthlyMetrics'[MonthDateKey] *[<-]1 'Mart DimDate'[DateKey]	Mart FactMonthlyMetrics	MonthDateKey	Many	Mart DimDate	DateKey	One	OneDirection	Yes
'Mart FactPurchases'[DateKey] *[<-]1 'Mart DimDate'[DateKey]	Mart FactPurchases	DateKey	Many	Mart DimDate	DateKey	One	OneDirection	Yes
'Mart FactPurchases'[ProductSk] *[<-]1 'Mart DimProduct'[ProductSk]	Mart FactPurchases	ProductSk	Many	Mart DimProduct	ProductSk	One	OneDirection	Yes
'Mart FactPurchases'[SupplierSk] *[<-]1 'Mart DimSupplier'[SupplierSk]	Mart FactPurchases	SupplierSk	Many	Mart DimSupplier	SupplierSk	One	OneDirection	Yes
'Mart FactSales'[CustomerSk] *[<-]1 'Mart DimCustomer'[CustomerSk]	Mart FactSales	CustomerSk	Many	Mart DimCustomer	CustomerSk	One	OneDirection	Yes
'Mart FactSales'[DateKey] *[<-]1 'Mart DimDate'[DateKey]	Mart FactSales	DateKey	Many	Mart DimDate	DateKey	One	OneDirection	Yes
'Mart FactSales'[ProductSk] *[<-]1 'Mart DimProduct'[ProductSk]	Mart FactSales	ProductSk	Many	Mart DimProduct	ProductSk	One	OneDirection	Yes
'Mart FactSales'[PromotionId] *[<-]1 'Mart DimPromotion'[PromotionId]	Mart FactSales	PromotionId	Many	Mart DimPromotion	PromotionId	One	OneDirection	Yes
'Mart FactSales'[TerritoryId] *[<-]1 'Mart DimTerritory'[TerritoryId]	Mart FactSales	TerritoryId	Many	Mart DimTerritory	TerritoryId	One	OneDirection	Yes
```
---

This document supersedes any autodetected relationships. Use it as the single source of truth for building measures and reports.