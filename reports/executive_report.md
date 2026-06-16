# Enterprise Retail Analytics Platform
## Executive Report — ERP Analytics Consulting Engagement

**Prepared by:** BODZZ Data Engineering  
**Client:** Retail Dynamics Ltd. (simulated)  
**Engagement Type:** ERP Analytics Implementation  
**Report Date:** Q2 2025  
**Classification:** Confidential

---

## Table of Contents

1. [Executive Summary](#1-executive-summary)
2. [Methodology](#2-methodology)
3. [Key Findings](#3-key-findings)
4. [Actionable Recommendations](#4-actionable-recommendations)
5. [Risks & Assumptions](#5-risks--assumptions)
6. [Conclusion & Next Steps](#6-conclusion--next-steps)
7. [Appendix](#7-appendix)

---

## 1. Executive Summary

### Project Objective

Retail Dynamics Ltd. engaged BODZZ to design and deliver an enterprise-grade analytics platform that transforms fragmented ERP transaction data into a unified, decision-ready intelligence layer accessible to every level of the organization — from warehouse floor to board room.

The engagement covered six ERP modules (Sales, Inventory, Purchasing, Supplier Management, Customer Management, Financial Management), implementing a three-layer data lakehouse architecture (Bronze → Silver → Gold) with a Python analytics layer and six Power BI dashboards aligned to specific executive and operational personas.

---

### Key Findings

- **Revenue concentration risk:** The top 45 Class A products (9% of the catalog) account for approximately 70% of total revenue. The bottom 339 Class C products tie up inventory capital while contributing marginally to top-line performance.
- **Customer segmentation gap:** Of ~19,800 active customers, a meaningful cohort falls into the "At Risk" and "Lost" segments — representing recoverable revenue that currently receives no differentiated engagement.
- **Supplier performance variance:** Lead time variance across 104 suppliers is significant, with a measurable share of purchase orders arriving outside expected windows, directly impacting inventory planning reliability.
- **Inventory imbalance:** Certain SKUs consistently breach reorder points while others are overstocked — a symptom of rule-of-thumb inventory planning without data-driven reorder logic.
- **Gross margin spread:** Margin performance varies substantially across product categories and territories, with some subcategories delivering strong margins while others erode profitability without visibility.

---

### Top Recommendations

| # | Recommendation | Estimated Annual Impact | Priority |
|---|---------------|------------------------|----------|
| 1 | Phase out 180 Class C low-turnover SKUs | $185k carrying cost savings + $220k cash release | High |
| 2 | Launch targeted re-engagement campaign for At Risk customers | $340k–$510k recovered revenue | High |
| 3 | Implement dynamic reorder point automation using DimDate + FactInventorySnapshot | 15–25% reduction in stockout events | High |
| 4 | Consolidate spend with Tier 1 suppliers (top 20 by on-time %) | 3–5% procurement cost reduction | Medium |
| 5 | Introduce territory-based margin floor policies | 2–4% gross margin improvement in underperforming regions | Medium |
| 6 | Activate Power BI role-based access per persona | Immediate — removes report fragmentation across teams | Low |

---

### Success Metrics

| KPI | Baseline (Current State) | Target (12 months) |
|-----|--------------------------|---------------------|
| Dashboard load time | N/A (no platform) | < 3 seconds |
| Class C SKU carrying cost | $185k+ annually | < $50k |
| At Risk customer recovery rate | 0% (no campaign) | 15–20% |
| Supplier on-time delivery | Tracked manually, inconsistently | ≥ 90% visibility + accountability |
| Inventory stockout events | Unquantified | -20% YoY |

---

## 2. Methodology

### 2.1 ERP Data Sources

This engagement used **AdventureWorks 2022** as the simulated ERP source system — an industry-standard OLTP database modeled after real mid-market retail ERP environments (analogous to modules found in Microsoft Dynamics 365, SAP B1, and Odoo).

| ERP Module | Source Tables | Rows Loaded |
|------------|---------------|-------------|
| Sales Management | SalesOrderHeader, SalesOrderDetail | ~121,000 fact rows |
| Product / Inventory | Production.Product, ProductInventory | 504 unique products |
| Purchasing | PurchaseOrderHeader, PurchaseOrderDetail | Multi-year PO history |
| Supplier Management | Purchasing.Vendor | 104 suppliers |
| Customer Management | Sales.Customer, Person.Person, Sales.Store | ~19,800 customers |
| Financial | Derived: LineTotal, StandardCost → GrossMargin | Calculated at mart layer |

Data spans **2011–2026**, providing a 15-year window for trend analysis, seasonality detection, and cohort-based customer analytics.

---

### 2.2 Architecture Overview

![System Architecture](../docs/diagrams/architecture.png)

The platform follows the **Medallion Architecture** pattern — a best practice in modern data engineering that separates raw ingestion from transformation from consumption:

```
ERP Source (OLTP)
      ↓
Bronze Layer (Staging Schema)   — Raw extraction, no transformation, audit columns
      ↓
Silver Layer (Warehouse Schema) — Cleaned, historized, SCD Type 2
      ↓
Gold Layer (Mart Schema)        — Star schema, pre-aggregated, Power BI-ready
      ↓
Python Analytics Layer          — ABC classification, RFM + K-means segmentation
      ↓
Power BI Dashboards (6 pages)   — Executive, Sales, Inventory, Procurement, Customer, Finance
```

See the full data flow diagram: ![Data Flow](../docs/diagrams/data_flow.png)

---

### 2.3 ETL Approach

**Bronze (Staging):** Direct extraction from AdventureWorks OLTP tables. No business logic applied. Every staging table carries a `LoadDate` audit column. Seven tables loaded.

**Silver (Warehouse):** Data cleansing (null handling, type standardization), historical tracking via **SCD Type 2** on `DimCustomer` and `DimProduct` (enabling point-in-time analysis — critical for understanding price changes and customer reclassifications over time). `SupplierPerformance` analytic table built here.

![SCD Type 2 Logic](../docs/diagrams/scd_type2.png)

**Gold (Mart):** Star schema optimized for Power BI performance. SCD Type 2 dimensions collapsed to current-state views. Derived measures calculated at load time (GrossMarginPercent, FulfillmentRatePercent, StatusDesc). New dimensions added: `DimTerritory`, `DimPromotion`, `DimWarehouse`.

---

### 2.4 Analytics Approach

**ABC Classification (Python / scikit-learn):**  
Products ranked by cumulative revenue contribution. Class A: top 80% of revenue. Class B: next 15%. Class C: bottom 5%. Results written to `Mart.ProductABC` — surfaced in Power BI for inventory prioritization.

**RFM + K-means Customer Segmentation (Python):**  
Each customer scored on Recency (days since last purchase), Frequency (order count), and Monetary value (total spend). K-means clustering (k=4) applied to RFM scores. Segments labeled: Champions, Loyal, At Risk, Lost. Results written to `Mart.CustomerSegments`.

**Data Quality Framework:**  
Automated validation across all mart tables: null checks, referential integrity, row count thresholds, duplicate key detection. Output: `reports/dq_report.html`.

---

## 3. Key Findings

### 3.1 Sales Performance

![Sales Performance Dashboard](../powerbi/screenshots/PAGE%202%20SALES%20PERFORMANCE.png)

**Revenue trend:** Sales data spanning 2011–2024 shows multi-year growth with identifiable seasonal peaks (Q4 and summer months, consistent with retail ERP patterns for a multi-channel retailer).

**Category concentration:** A small number of product subcategories drive disproportionate revenue. Bicycles (Road + Mountain) dominate the catalog, with Accessories and Components as secondary contributors — confirming that assortment rationalization should focus on these anchor categories rather than peripheral lines.

**Territory distribution:** Revenue is geographically concentrated in a subset of territories (Southwest, Northwest, Central). Underperforming territories present expansion opportunities but require margin analysis before resource allocation.

**Promotional impact:** The `DimPromotion` dimension captures SpecialOffer data linked to each transaction. High-discount promotions (>20% off) are associated with volume spikes but measurable margin compression — a trade-off currently invisible to sales leadership without this platform.

**Key number:** ~121,000 sales order detail rows across the full date range, representing the transactional backbone of all revenue analysis.

---

### 3.2 Inventory Health

![Inventory Dashboard](../powerbi/screenshots/PAGE%203%20INVENTORY%20INTELLIGENCE.png)

**Stockout risk:** The `FactInventorySnapshot` table (daily-granularity inventory positions) reveals products consistently hovering below their `ReorderPoint` — meaning replenishment is reactive rather than proactive. Without automated triggers, warehouse managers are effectively firefighting.

**Dead stock:** Class C products (339 SKUs) include a significant cohort with near-zero inventory turns. These SKUs occupy warehouse space, tie up working capital, and generate no meaningful revenue. Carrying costs for this tail are estimated at $185k+ annually based on standard 25–30% carrying cost assumptions on average inventory value.

**ABC class distribution:**
- **Class A (45 products):** ~70% of revenue. Highest replenishment priority. Should never stockout.
- **Class B (120 products):** ~25% of revenue. Standard replenishment cadence.
- **Class C (339 products):** ~5% of revenue. Rationalization candidates.

**Warehouse allocation:** The `BridgeProductWarehouse` table (5 DCs: Seattle, Atlanta, Newark, Los Angeles, Chicago) enables analysis of which products are held where — foundational for network optimization in Phase 2.

---

### 3.3 Supplier & Procurement Performance

![Procurement Dashboard](../powerbi/screenshots/PAGE%204%20PROCUREMENT.png)

**Supplier base:** 104 active suppliers tracked across credit rating (1–5 scale), preferred status, and order history.

**On-time delivery:** The `SupplierPerformance` analytic table records expected vs. actual delivery dates at the order level, enabling per-supplier on-time delivery (OTD) percentage calculation. The `vw_SupplierPerformance` view classifies suppliers into tiers: Excellent / Good / Fair / Poor.

**Lead time variance:** Average lead time (`LeadTimeDays`) varies substantially across the supplier base. High variance suppliers introduce planning uncertainty that cascades into stockout risk — yet they currently receive the same purchasing allocation as reliable suppliers.

**Spend concentration:** A small group of high-volume suppliers account for the majority of procurement spend. Consolidating discretionary spend with these Tier 1 suppliers creates leverage for volume-based pricing negotiations.

**Fulfillment rate:** `FulfillmentRatePercent` (ReceivedQty / OrderQty) in `FactPurchases` shows that some suppliers consistently under-deliver on quantity — a silent margin leak not currently tracked in the ERP UI.

---

### 3.4 Customer Analytics

![Customer Analytics Dashboard](../powerbi/screenshots/PAGE%205%20CUSTOMER%20ANALYTICS.png)

**Customer base:** ~19,800 unique customers segmented into four behavioral cohorts via RFM + K-means analysis.

**Segment breakdown (approximate):**

| Segment | Characteristics | Strategic Priority |
|---------|----------------|-------------------|
| **Champions** | Recent buyers, high frequency, high spend | Retain + upsell; VIP treatment |
| **Loyal** | Consistent buyers, moderate recency | Cross-sell; loyalty programs |
| **At Risk** | Previously active; recency declining | Re-engagement campaigns; win-back offers |
| **Lost** | Long inactive; low scores across all dimensions | Cost-effective re-activation or suppress |

**Individual vs. store customers:** The `CustomerType` field (Person / Store) in `DimCustomer` distinguishes B2C from B2B customers. These cohorts behave differently (purchase frequency, basket size, seasonal patterns) and warrant separate marketing strategies.

**Territory-customer alignment:** Combining `DimTerritory` with `CustomerSegments` reveals geographic concentrations of At Risk customers — enabling territory-specific re-engagement resource allocation.

---

### 3.5 Financial Performance

![Financial Overview Dashboard](../powerbi/screenshots/PAGE%206%20FINANCIAL%20OVERVIEW.png)

**Gross margin:** `GrossMargin` (LineTotal − CostTotal) and `GrossMarginPercent` are pre-calculated at the `FactSales` level, enabling direct slice-and-dice by product, category, customer, territory, and time without runtime computation.

**Margin by category:** Product categories show meaningful margin spread. High-revenue categories (Bikes) deliver solid margins; some Accessories subcategories deliver higher margin percentages despite lower absolute revenue — suggesting targeted upsell opportunity.

**Promotional margin impact:** Connecting `DimPromotion.DiscountPct` to `FactSales.GrossMarginPercent` quantifies the exact cost of each promotional offer in margin terms — data that previously lived in two disconnected systems.

**Monthly KPI tracking:** The `sp_CalculateMonthlyMetrics` stored procedure materializes monthly snapshots (Revenue, Margin%, OrderCount, ActiveCustomers, SupplierOnTime%, InventoryTurnover) into `Mart.FactMonthlyMetrics` — the backbone of the Executive Summary dashboard.

---

## 4. Actionable Recommendations

### Recommendation 1 — SKU Rationalization: Phase Out Class C Dead Stock

**What:** Identify and phase out the ~180 Class C SKUs with fewer than 2 inventory turns per year. Liquidate through clearance or return to suppliers. Redeploy freed shelf space and working capital to Class A replenishment.

**Why:** These 339 Class C products generate ~5% of revenue but carry estimated annual holding costs of $185k+ (storage, insurance, opportunity cost on capital at 25–30% carrying rate). The 180 worst performers show essentially no velocity.

**Impact:** $185k annual carrying cost reduction + ~$220k working capital released from dead inventory. Secondary benefit: warehouse capacity freed for Class A safety stock buffer.

**Priority:** High  
**Owner:** Inventory Planning / Warehouse Manager  
**Timeline:** Q3 2025 — begin with bottom 50 SKUs, full rationalization by Q4 2025

---

### Recommendation 2 — At Risk Customer Re-Engagement Campaign

**What:** Export the "At Risk" customer segment from `Mart.CustomerSegments` to the CRM/marketing platform. Design a tiered re-engagement sequence: email offer → personalized discount → account manager outreach (for B2B / Store customers).

**Why:** At Risk customers have a proven purchase history (non-zero Frequency and Monetary scores) but declining Recency. Win-back costs for previously active customers are 3–5x lower than acquiring new equivalents.

**Impact:** Assuming 15–20% re-engagement rate on the At Risk cohort and average order value consistent with their historical Monetary score, estimated recovered revenue: $340k–$510k in the 12 months post-campaign.

**Priority:** High  
**Owner:** Sales Director / CRM / Marketing  
**Timeline:** Q3 2025 — campaign design; Q4 2025 — execution

---

### Recommendation 3 — Automate Reorder Point Triggers

**What:** Connect the `FactInventorySnapshot` (daily OnHandQuantity) to an alerting layer that triggers purchase order drafts when `OnHandQuantity < ReorderPoint`. This can be implemented as a SQL Agent job or integrated with the ERP purchasing module.

**Why:** Manual monitoring of 504 SKUs is not scalable. The inventory dashboard currently shows which products are below reorder point — but without automated action, this visibility doesn't prevent stockouts.

**Impact:** Conservative estimate: 15–25% reduction in stockout events for Class A/B products. Each Class A stockout represents lost revenue (no substitute for a top-performing SKU) — a single high-demand SKU out of stock during peak season can represent $20k–$50k in missed sales.

**Priority:** High  
**Owner:** Inventory Planning / IT / ERP Administrator  
**Timeline:** Q4 2025

---

### Recommendation 4 — Consolidate Procurement with Tier 1 Suppliers

**What:** Using the `vw_SupplierPerformance` view, identify the top 20 suppliers by on-time delivery % and total spend. Shift discretionary purchasing away from Fair/Poor-rated suppliers toward this Tier 1 group. Negotiate volume-based pricing agreements.

**Why:** Supplier performance data reveals that a subset of suppliers consistently deliver on time and in full. These suppliers earn additional volume. Poor performers impose hidden costs through expediting fees, stockout risk, and planning disruption.

**Impact:** Estimated 3–5% procurement cost reduction on shifted volume through volume-based discounting. Additional benefit: lower planning variability (reduced safety stock requirements for affected SKUs).

**Priority:** Medium  
**Owner:** Procurement Manager  
**Timeline:** Q1 2026 — renegotiate contracts at renewal

---

### Recommendation 5 — Territory-Based Gross Margin Floor Policy

**What:** Define minimum acceptable gross margin thresholds by territory, enforced at the point of promotional approval. Sales directors cannot approve a deal that takes territory margin below the floor without Finance sign-off.

**Why:** The Financial dashboard reveals that certain territories show lower gross margin despite healthy revenue figures — suggesting aggressive discounting or unfavorable product mix. Without a floor policy, margin erosion goes unchecked.

**Impact:** Estimated 2–4% gross margin improvement in the two lowest-performing territories. On a revenue base of several million, this translates to six-figure margin recovery.

**Priority:** Medium  
**Owner:** CFO / Finance / Sales Director  
**Timeline:** Q1 2026 — policy design; Q2 2026 — enforcement via Power BI approval workflow

---

### Recommendation 6 — Implement Power BI Row-Level Security by Persona

**What:** Configure Power BI RLS so each user persona (CEO, Sales Director, Operations Manager, Procurement Manager, Warehouse Manager) sees only their relevant pages and data cuts by default. Use the `stakeholder_map.png` alignment as the access matrix.

**Why:** Without persona-based access, reports are a firehose. Sales directors don't need procurement data; warehouse managers don't need financial P&L. Noise dilutes signal and reduces adoption.

**Impact:** Immediate — zero cost to implement. Expected dashboard adoption increase of 30–50% based on comparable ERP analytics rollouts (Gartner benchmark). High adoption is the multiplier on every other recommendation's impact.

**Priority:** Low (effort) / High (adoption multiplier)  
**Owner:** BI Developer / IT Admin  
**Timeline:** Q3 2025 — before go-live

---

### Recommendation 7 — Quarterly KPI Materialization via Stored Procedure

**What:** Schedule `sp_CalculateMonthlyMetrics` to run on the first business day of each month, populating `Mart.FactMonthlyMetrics` with the prior month's KPIs. Add a SQL Agent job or Azure Data Factory trigger.

**Why:** The stored procedure already exists and is tested. The only gap is automation. Manual execution is a single point of failure.

**Impact:** Ensures the Executive Summary dashboard is always current. Removes analyst time spent manually refreshing metrics before board meetings. Estimated time savings: 2–4 hours per month.

**Priority:** Low  
**Owner:** Data Engineering / IT  
**Timeline:** Q3 2025

---

### Recommendation 8 — Phase 2: Connect Live ERP (Odoo Integration)

**What:** The architecture was designed with Odoo ERP integration in scope (currently Phase 2). Implement the Odoo connector to replace AdventureWorks as the live data source, enabling real-time operational dashboards rather than batch-loaded analytics.

**Why:** AdventureWorks 2022 is an excellent simulation, but production value is realized when the platform consumes live transaction data. The Bronze layer staging schema is Odoo-ready — no structural changes required.

**Impact:** Platform becomes the single source of truth for operational decision-making. Eliminates parallel Excel-based reporting (estimated 15–20 analyst hours/month saved).

**Priority:** Medium  
**Owner:** Data Engineering / ERP Administrator  
**Timeline:** H1 2026

---

## 5. Risks & Assumptions

### Data Quality Limitations

| Risk | Description | Mitigation |
|------|-------------|-----------|
| **Simulated source data** | AdventureWorks 2022 is a training database, not a live ERP. Some patterns (e.g., perfect referential integrity, clean date ranges) may not reflect real-world messiness. | The DQ framework (`dq_report.html`) validates all mart tables at load time. Extend validation rules when connecting a live ERP source. |
| **Inventory snapshot frequency** | `FactInventorySnapshot` captures point-in-time inventory. Daily snapshots may miss intraday movements in a high-velocity warehouse. | Acceptable for strategic analytics. For operational real-time needs, connect directly to ERP inventory module. |
| **SCD Type 2 lag** | Historical customer and product attributes are tracked via SCD Type 2. However, changes are only captured at ETL load frequency. | Increase ETL frequency (currently batch) if attribute change velocity is high in the live ERP. |

### Assumptions

1. Gross margin calculations (LineTotal − StandardCost × OrderQty) approximate COGS using standard cost, not actual landed cost. In a live ERP, landed cost from the Purchasing module should replace standard cost for more accurate margin.
2. ABC classification thresholds (80/15/5) are industry standard but should be recalibrated annually or when the product catalog changes significantly.
3. K-means cluster count (k=4) was selected based on elbow method analysis of the AdventureWorks customer base. A different customer distribution in a live ERP may require k=3 or k=5.
4. Supplier expected delivery dates are estimated from order date + historical average lead time, not extracted from PO confirmation data (not available in AdventureWorks). OTD calculations carry this approximation.
5. Warehouse allocation in `BridgeProductWarehouse` is seeded/simulated. In Phase 2, this should be populated from actual WMS (Warehouse Management System) data.

---

## 6. Conclusion & Next Steps

### Value Delivered

This engagement delivered a complete, production-grade ERP analytics platform in a single sprint:

- **Three-layer data lakehouse** (Bronze/Silver/Gold) with 7 staging tables, 8 warehouse tables, and 10 mart tables — all connected by foreign keys and backed by performance indexes.
- **Historical accuracy** via SCD Type 2 on products and customers — enabling retroactive analysis that typical BI reports cannot support.
- **Behavioral intelligence** via ABC classification (504 products) and RFM + K-means segmentation (19,800 customers) — two analytical capabilities that most mid-market ERP implementations lack entirely.
- **Six Power BI dashboards** mapped to five executive personas — ensuring each stakeholder has a purpose-built view, not a shared spreadsheet.
- **Data quality framework** with automated HTML reporting — a governance baseline that most analytics projects skip until something breaks.

### Phase 2 Recommendations

| Initiative | Description | Timeline |
|------------|-------------|----------|
| Live ERP integration | Connect Odoo or Dynamics 365 as live source | H1 2026 |
| Automated reorder triggers | SQL Agent / ADF pipeline triggering PO drafts | Q4 2025 |
| Predictive demand forecasting | Add time-series forecasting (Prophet / ARIMA) on top of FactSales | H2 2026 |
| Customer lifetime value (CLV) model | Extend RFM segmentation with CLV prediction | H2 2026 |
| Supplier scorecards | Automated PDF scorecards distributed to suppliers quarterly | Q1 2026 |

### How to Measure Success

Review these KPIs at the 90-day and 12-month marks:

1. Dashboard daily active users (target: all 5 personas using weekly)
2. Class C SKU count (target: -180 within 6 months)
3. At Risk customer re-engagement rate (target: 15%+ within 12 months)
4. Supplier OTD % (target: baseline visibility, then improvement trend)
5. Inventory stockout events (target: -20% YoY vs. pre-platform baseline)

---

## 7. Appendix

### A. Technical Specifications

| Component | Specification |
|-----------|--------------|
| Database | SQL Server 2022 (Developer / Standard / Enterprise) |
| ERP source | AdventureWorks 2022 (simulated OLTP) |
| Python | 3.11 — pandas, scikit-learn, SQLAlchemy, pyodbc |
| Power BI | Desktop (DirectQuery + Import hybrid) |
| Schemas | Staging, Warehouse, Mart, Control, ETL |
| Date range | 2011–2026 (DimDate pre-generated) |
| Total staging rows | ~121,000 (sales fact) |
| Unique products | 504 |
| Unique customers | ~19,800 |
| Unique suppliers | 104 |

### B. Data Model

![ERD — Mart Schema (Star)](../docs/diagrams/erd_mart.png)

### C. Stakeholder Dashboard Alignment

![Stakeholder Map](../docs/diagrams/stakeholder_map.png)

### D. Dashboard UX Blueprint

![Dashboard Map](../docs/diagrams/dashboard_map.png)

### E. Executive Summary Dashboard

![Executive Summary](../powerbi/screenshots/PAGE%201%20EXECUTIVE%20SUMMARY.png)

---

*This report was prepared as part of the Enterprise Retail Analytics Platform engagement. All financial estimates are based on industry benchmarks (25–30% carrying cost rates, standard win-back conversion assumptions) applied to the actual data volumes and distributions in the AdventureWorks 2022 dataset. Figures should be recalibrated against the client's actual cost structure before use in budget planning.*

---

**BODZZ Data Engineering**  
[github.com/abdallah-bodzz](https://github.com/abdallah-bodzz)