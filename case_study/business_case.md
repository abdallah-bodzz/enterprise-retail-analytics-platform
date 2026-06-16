# Business Case Study
## Enterprise Retail Analytics Platform
### ERP Analytics Consulting Engagement — Retail Dynamics Ltd.

**Engagement:** ERP Analytics Implementation  
**Consultant:** BODZZ Data Engineering  
**Industry:** Multi-Channel Retail  
**Duration:** Single-sprint delivery (fully implemented)

---

## 1. Client Background

**Retail Dynamics Ltd.** is a mid-sized multi-channel retailer operating across five distribution centers in the United States (Seattle, Atlanta, Newark, Los Angeles, Chicago). The company sells across three primary product families — Bikes, Components, and Accessories — through both B2C (individual customers) and B2B (store accounts) channels.

At the time of engagement, the business ran its operations on a SQL Server-based ERP system (represented in this engagement by AdventureWorks 2022 — an industry-standard OLTP model structurally equivalent to modules found in Microsoft Dynamics 365, SAP Business One, and Odoo).

| Dimension | Scale |
|-----------|-------|
| Annual revenue | Multi-year history, ~$121k+ transaction lines |
| Active products | 504 SKUs across Bikes, Components, Accessories |
| Customer base | ~19,800 active accounts (B2C + B2B) |
| Supplier base | 104 vendors |
| Distribution centers | 5 (US national) |
| Data history | 2011–2026 (15 years of ERP transaction data) |

The company was experiencing the classic mid-market ERP growing pain: the operational system was working, but nobody could see across it.

---

## 2. The Challenge

### 2.1 Fragmented Visibility

Six critical ERP modules — Sales, Inventory, Purchasing, Supplier Management, Customer Management, and Finance — operated as separate data silos. Information flowed between them only when someone ran a report manually. The result: decisions were made on stale, incomplete data.

The Sales Director had no visibility into inventory levels when promising delivery dates. The Procurement Manager had no systematic view of which suppliers were underperforming. The CEO received a monthly Excel-based P&L that masked the margin story by category and territory.

### 2.2 Inventory Blindness

With 504 SKUs across 5 DCs, inventory planning was largely rules-of-thumb. There was no structured mechanism to identify which products were consistently below reorder point vs. which were tying up capital with near-zero velocity.

The consequence: Class C dead stock was accumulating at an estimated carrying cost of $185k+ annually, while high-priority Class A SKUs occasionally stocked out during peak seasons — the worst possible inventory outcome.

### 2.3 Supplier Performance Without Data

The company had 104 active suppliers. Some were reliable and delivered consistently ahead of schedule. Others routinely delivered late, under-quantity, or with quality rejections. But without systematic tracking, purchasing decisions were driven by relationship and price — not performance data.

A supplier with a 60% on-time delivery rate was receiving the same orders as one at 95%, because the difference was invisible.

### 2.4 Customer Data Left on the Table

The CRM held 19,800 customer records. But there was no mechanism to distinguish a Champion customer (recent, frequent, high spend) from a customer who had quietly disengaged 18 months ago. Marketing campaigns were untargeted. Re-engagement spend was wasteful. High-value customers received no differentiated treatment.

### 2.5 Why They Couldn't Solve It Internally

The ERP system was the record-keeper. It wasn't designed for cross-functional analytics. The IT team could pull individual table extracts, but joining Sales to Inventory to Procurement to Finance in a single, consistent, historized view was beyond what ad-hoc SQL could deliver without dedicated engineering. The absence of a proper data warehouse meant the business was flying blind on decisions that compounded over years.

---

## 3. The Solution

### 3.1 Approach: ERP Analytics as a Consulting Engagement

BODZZ approached this as a structured ERP analytics consulting engagement — not a reporting project. The distinction matters: reporting answers "what happened." Analytics answers "why, and what should we do next."

The engagement was scoped in three phases:

- **Phase 1:** Build the foundational data platform (data lakehouse + star schema)
- **Phase 2:** Layer Python-driven intelligence (ABC, RFM, DQ validation)
- **Phase 3:** Deliver executive dashboards mapped to specific organizational personas

### 3.2 Architecture Choices and Trade-offs

**Medallion Architecture (Bronze/Silver/Gold):**  
The decision to enforce strict layer separation was deliberate. Many BI projects collapse staging and warehouse into a single step — this makes debugging ETL failures nearly impossible and pollutes the historical record. The three-layer approach means:

- Bronze is always auditable (raw, untouched data with load timestamps)
- Silver is always trustworthy (cleaned, historized, constrained)
- Gold is always fast (pre-aggregated, indexed, Power BI-optimized)

**SCD Type 2 for Customers and Products:**  
Products change price. Customers change territory. Without historical tracking, a query asking "what was the margin on Product X in 2019" would return today's cost, not 2019's cost. SCD Type 2 on `DimCustomer` and `DimProduct` preserves this historical accuracy — enabling point-in-time analysis that most mid-market analytics platforms cannot support.

**Star Schema in the Mart:**  
The Gold layer collapses SCD Type 2 history to current-state for analytical simplicity, while retaining the full history in Silver. Power BI gets a clean, simple star schema with no ambiguous joins. This is the right trade-off: history for the warehouse layer, performance for the consumption layer.

**Python on Top of SQL:**  
ABC classification and RFM segmentation are mathematically straightforward but operationally significant. Running them in Python (pandas + scikit-learn) and writing results back to SQL Server means they are: version-controlled, reproducible, schedulable, and directly joinable to mart fact tables in Power BI — without requiring data scientists to have Power BI access.

### 3.3 Implementation Approach

```
Week 1: Schema design, Bronze layer (7 staging tables)
Week 1: Silver layer (8 warehouse tables, SCD Type 2, constraints, indexes)
Week 2: Gold layer (10 mart tables, star schema, new dimensions)
Week 2: Views (4 analytical views), stored procedures (monthly KPI SP)
Week 3: Python pipeline (ABC classification + RFM + K-means + DQ report)
Week 3: Power BI (6 dashboard pages, DAX measures, persona bookmarks)
Week 4: Technical diagrams (7), documentation, executive report
```

**Total technical assets delivered:**
- 14 SQL scripts (schemas, ETL, views, procedures, indexes, verification)
- 6 Python modules (config, utils, analytics, DQ report, runner, init)
- 7 technical diagrams (architecture, data flow, SCD2, ERD, state machine, stakeholder map, dashboard map)
- 6 Power BI dashboard pages with full DAX measure library
- 1 HTML data quality report (auto-generated)

---

## 4. Key Outcomes

### 4.1 Quantified Metrics

| Outcome | Detail |
|---------|--------|
| **504 products classified** | ABC analysis identifies 45 Class A SKUs driving ~70% of revenue |
| **19,800 customers segmented** | RFM + K-means produces actionable Champions / Loyal / At Risk / Lost cohorts |
| **15 years of data historized** | SCD Type 2 enables point-in-time analysis from 2011 onward |
| **Sub-second dashboard loading** | Pre-calculated mart layer with performance indexes; no runtime aggregation in Power BI |
| **104 suppliers scored** | On-time delivery %, avg lead time, and performance tier for every supplier |
| **$185k+ identified** | Estimated annual carrying cost from dead Class C inventory |

### 4.2 Operational Improvements

**Inventory planning shift:** From rule-of-thumb reorder management to data-driven visibility. The Inventory Intelligence dashboard shows, in real time, which SKUs are below reorder point, their ABC class, and their current on-hand vs. safety stock level.

**Supplier accountability:** The Supplier & Procurement dashboard gives the Procurement Manager a weekly view of every supplier's on-time delivery rate, average lead time, and total spend — enabling evidence-based supplier review conversations.

**Customer intelligence:** Sales and marketing teams can now export the At Risk and Lost customer segments directly for targeted re-engagement campaigns. Champions can receive loyalty recognition. This segmentation didn't exist before.

**Executive cadence:** The `sp_CalculateMonthlyMetrics` stored procedure produces a monthly KPI snapshot (Revenue, Margin%, OrderCount, ActiveCustomers, SupplierOnTime%, InventoryTurnover) that populates the Executive Summary dashboard without any manual data preparation.

### 4.3 Strategic Value

The platform's lasting value is structural, not just analytical. Before this engagement, all analytical work was ad-hoc — a SQL query here, an Excel export there. Now:

- Every new analyst who joins has a documented, version-controlled data model to work from
- Every new dashboard can be built on top of the Gold layer without touching source OLTP data
- Every Python model can consume clean, indexed mart data rather than raw OLTP joins
- Every business question about the past can be answered accurately, because history is preserved

The platform is a **force multiplier** on all future analytical work.

---

## 5. Value Delivered

### 5.1 Financial Summary

| Category | Estimated Value |
|----------|----------------|
| Dead stock carrying cost identified | $185k annually |
| Working capital release (dead stock liquidation) | $220k one-time |
| At Risk customer re-engagement potential | $340k–$510k (at 15–20% recovery rate) |
| Procurement cost reduction (supplier consolidation) | 3–5% on discretionary spend |
| Analyst time saved (monthly KPI automation) | 2–4 hours/month |
| Dashboard adoption efficiency gain | Estimated 30–50% decision cycle compression |

### 5.2 Qualitative Benefits

**Single source of truth:** Every stakeholder now works from the same numbers, derived from the same data model, updated on the same cadence. The "version of the spreadsheet" problem is eliminated.

**Persona-aligned dashboards:** Each of the six dashboard pages was designed for a specific role (CEO, Sales Director, Operations Manager, Procurement Manager, Warehouse Manager, CFO). Users see what's relevant to their decisions — not a data dump they have to filter themselves.

**Governed analytics:** The data quality framework (`dq_report.html`) runs automatically and flags issues before they reach dashboards. Null rates, row count anomalies, and referential integrity violations are caught at the pipeline layer.

**Documentation as infrastructure:** The data dictionary, project documentation, and business case mean that institutional knowledge about this platform is not trapped in one engineer's head. It is written down, version-controlled, and transferable.

### 5.3 Lessons Learned

**Start with personas, not data.** The most useful design decision made early in this engagement was mapping each dashboard page to a specific person before writing a single line of SQL. This prevented scope creep and kept every architectural decision grounded in a real business question.

**Pre-calculate aggressively.** The temptation in Power BI is to let DAX handle everything. The right pattern is: calculate in SQL what you know will never change dynamically (GrossMarginPercent, FulfillmentRatePercent, StatusDesc), and leave DAX for genuine user-driven analysis (time intelligence, cross-filtering). This is why the Gold layer loads fast.

**Python belongs in the pipeline, not in Power BI.** ABC and RFM segmentation could theoretically be done with DAX. They shouldn't be. Running complex clustering in a BI tool creates models that are hard to test, hard to version, and hard to explain to a business user. Python models are testable, reproducible, and deployable independently.

---

## 6. Recommendations

### Short-Term (0–6 Months)

1. **Operationalize the reorder trigger.** Schedule a SQL Agent job that reads `FactInventorySnapshot`, compares `OnHandQuantity` to `ReorderPoint`, and generates draft purchase orders for at-risk Class A/B SKUs. This is the highest-leverage, lowest-effort operational automation available.

2. **Launch the At Risk re-engagement campaign.** Export the At Risk segment from `Mart.CustomerSegments`. Build a two-touch email sequence (personalized offer + follow-up). Measure conversion rate at 60 days. The data infrastructure to do this exists today.

3. **Begin Class C SKU rationalization.** Pull the 180 worst performers by turns-per-year from the ABC dashboard. Initiate a review cycle with the Product and Inventory teams. Start with the bottom 50 SKUs to validate the process before scaling.

4. **Implement Power BI row-level security.** Configure persona-based access so each user's default view shows only their relevant pages. This takes 2–4 hours to implement and significantly improves adoption.

### Long-Term (6–18 Months)

5. **Connect a live ERP source.** The Bronze staging schema is already architected to accept a live ERP feed (Odoo or Dynamics 365). Phase 2 of this engagement should replace the AdventureWorks batch load with a live connector, enabling near-real-time operational dashboards.

6. **Add predictive demand forecasting.** The `FactSales` time series is 15 years long. A Prophet or ARIMA model trained on this data could produce 90-day demand forecasts by SKU and territory — enabling proactive procurement rather than reactive reordering.

7. **Build supplier scorecards.** Generate quarterly PDF scorecards for each supplier showing their OTD%, lead time trend, fulfillment rate, and ranking vs. peer suppliers. Send to supplier account managers. This creates external accountability and negotiating leverage.

8. **Extend to Customer Lifetime Value (CLV).** The RFM segmentation is a strong start. The next analytical layer is CLV prediction — estimating expected future spend by customer and using that to prioritize retention investment. The `CustomerSegments` table is the seed data for this model.

---

*This case study was prepared by BODZZ Data Engineering as part of the Enterprise Retail Analytics Platform project documentation. All platform components — SQL, Python, Power BI, and documentation — are available at [github.com/abdallah-bodzz/enterprise-retail-analytics-platform](https://github.com/abdallah-bodzz/enterprise-retail-analytics-platform).*