# Power BI Dashboard — Click-by-Click Implementation Guide
**Project:** Enterprise Retail Analytics Platform  
**Author reference:** Abdallah A Khames  
**Data model:** 12 Mart tables + 6 measure tables, star schema, 13 relationships  
**Guide version:** 1.0 — June 2026

---

## HOW TO USE THIS GUIDE

Every section follows this structure:

1. PRE-CONDITIONS — what must be true before you start this step
2. EXACT STEPS — what to click, drag, and configure in order
3. FIELD DROPS — exact table name + column/measure name to drop on each well
4. FORMAT SETTINGS — the critical format panel changes (everything not listed stays default)
5. INTERACTION RULES — cross-filter, drill-through, tooltip settings
6. VALIDATION — how to confirm the visual is working correctly

Column references use the format: `TableName[ColumnName]`  
Measure references use the format: `_MeasureTable[Measure Name]`

---

## PART 0 — PRE-BUILD CHECKLIST (do this before touching Page 1)

These are hard blockers. If any of these are not done, your visuals will silently break or show wrong numbers.

### 0.1 Mark DimDate as Date Table
- In the Data panel (right side), right-click `Mart DimDate`
- Select "Mark as date table"
- In the dialog, set the date column to `Mart DimDate[FullDate]`
- Click OK
- WHY: Without this, all YTD, YoY, MTD, and rolling window measures return BLANK. Every time measure depends on this.

### 0.2 Confirm All 13 Relationships Are Active
- Go to Model view (left rail, third icon)
- Count the relationship lines. You should have 13 lines total.
- Look for dashed lines — a dashed line = inactive relationship. Inactive relationships do NOT filter automatically.
- If any relationship line is dashed, double-click it, check "Make this relationship active", click OK.
- The relationship between `Mart BridgeProductWarehouse[ProductSk]` and `Mart DimProduct[ProductSk]` has cross-filter direction = Both. Confirm this by double-clicking that line and checking the cross-filter dropdown.

### 0.3 Confirm Measure Tables Are Populated
- In the Data panel, expand each of the 6 measure tables:
  - `_Sales Measures`
  - `_Time Measures`
  - `_Customer Measures`
  - `_Inventory Measures`
  - `_Supplier Measures`
  - `_Finance Measures`
- Each should have multiple measures listed inside. If a measure table shows only the `_` column, your DAX scripts did not run yet — go back to DAX Query View and run them.

### 0.4 Run Diagnostic Measures
- Create a blank table visual anywhere (you'll delete it after)
- Drop these measures into it one at a time:
  - `_Time Measures[_DateTableValidated]` — must return 1
  - `_Sales Measures[_DQ_NullCustomerCount]` — ideally 0
  - `_Sales Measures[_DQ_NegativeRevenueCount]` — note the number, do not panic if nonzero (it's source data reality)
  - `_Inventory Measures[_SnapshotFreshness]` — should return a recent date
- Delete the diagnostic table when done.

### 0.5 Hide Diagnostic Measures from Report View
- In the Data panel, right-click any measure that starts with `_` (underscore prefix)
- Select "Hide in report view"
- Do this for ALL underscore-prefixed measures across all 6 measure tables
- Also hide the `_` column inside each measure table (right-click the column → Hide in report view)

### 0.6 Set Up Page Structure
- At the bottom of the canvas, you currently have "Page 1"
- Right-click "Page 1" → Rename → type: `Executive Summary`
- Click the `+` button to add new pages. Rename them in order:
  - Page 2: `Sales Performance`
  - Page 3: `Inventory Intelligence`
  - Page 4: `Procurement`
  - Page 5: `Customer Analytics`
  - Page 6: `Financial Overview`
- Add two more pages and name them:
  - Page 7: `_Product Detail` (this is a hidden drill-through page)
  - Page 8: `_Supplier Detail` (this is a hidden drill-through page)
- To hide Pages 7 and 8: right-click each tab → "Hide page". They remain functional for drill-through but don't appear in the navigation.

### 0.7 Canvas Size Setting (apply to ALL pages)
- Go to View menu → Page view → Actual size
- Then go to Format panel (when no visual is selected) → Canvas settings
- Type: Custom, Width: 1280, Height: 720
- Apply this setting on every page before building anything on it.

---

## PART 1 — PAGE 1: EXECUTIVE SUMMARY

**Persona:** CEO  
**Primary data source:** `Mart FactMonthlyMetrics` (pre-aggregated, sub-second)  
**Rule:** NO slicers on this page. NO cross-filter interactions. Read-only executive view.

---

### 1.1 Header Bar

**Visual type:** Text box  
**Steps:**
- Insert → Text box
- Type the report title: `Enterprise Retail Analytics — Executive Summary`
- Font size: 18pt, Bold
- Resize to a strip across the full top of the canvas: approximately X=0, Y=0, Width=1280, Height=50
- Below the title text box, add a second smaller text box:
  - Insert → Text box
  - Type: `Data as of: ` then from the formula bar concept — just type a static date initially, e.g. `Data as of: June 2026`
  - Font size: 10pt, color: gray
  - Place it just below the title, right-aligned
- Add a thin horizontal line separator (Insert → Shapes → Line) across the full canvas width at Y=55

---

### 1.2 KPI Cards — Row of 6

These 6 cards go in a horizontal row immediately below the header, spanning the full canvas width.  
Each card is approximately Width=190, Height=80, spaced 10px apart.

**Card 1 — Total Revenue**
- In the Visualizations panel, click the Card visual icon (it looks like a rectangle with a number inside)
- From the Data panel, drag `_Sales Measures[Total Revenue]` into the Fields well
- In Format panel → Callout value → Display units: Millions, Decimal places: 1
- In Format panel → Category label → Text: `Total Revenue`
- In Format panel → Data label → Font size: 20pt

**Card 2 — Gross Margin %**
- New Card visual
- Field: `_Sales Measures[Gross Margin %]`
- Format → Callout value → Format: Percentage, Decimal places: 1
- Category label text: `Gross Margin %`

**Card 3 — Total Orders**
- New Card visual
- Field: `_Sales Measures[Total Orders]`
- Format → Callout value → Display units: None (show exact number with comma), Decimal places: 0
- Category label text: `Total Orders`

**Card 4 — Average Order Value**
- New Card visual
- Field: `_Sales Measures[Average Order Value]`
- Format → Callout value → Display units: None, Decimal places: 2, prefix: $
- Category label text: `Avg Order Value`

**Card 5 — Supplier On-Time %**
- New Card visual
- Field: `_Supplier Measures[Supplier On-Time %]`
- Format → Callout value → Format: Percentage, Decimal places: 1
- Category label text: `Supplier On-Time %`

**Card 6 — Monthly Active Customers**
- New Card visual
- Field: `_Customer Measures[Monthly Active Customers (Trend)]`
- Format → Callout value → Display units: None, Decimal places: 0
- Category label text: `Active Customers`

**Conditional color on Card 5 (OTP %):**
- Select Card 5
- Format panel → Callout value → Conditional formatting → ON
- Rules: if value >= 0.90 → color green (#1D9E75). If value >= 0.75 and < 0.90 → color orange (#BA7517). If value < 0.75 → color red (#E24B4A)

---

### 1.3 Revenue Trend Line Chart (left side, main visual)

**Visual type:** Line chart  
**Position:** Below KPI row, left 2/3 of canvas. Approximately Width=820, Height=250.

**Steps:**
- Click Line chart in the Visualizations panel
- X-axis well: drag `Mart DimDate[MonthName]` — but this alone will not sort correctly. Also add `Mart DimDate[Year]` to the X-axis well AFTER MonthName so Power BI creates a hierarchy. Then right-click the X-axis in the visual → expand to "Year, Month" level.
  - BETTER APPROACH: Create a calculated column in DimDate called `YearMonth` = FORMAT(DimDate[FullDate], "YYYY-MM") — this sorts correctly alphabetically. Use this as X-axis instead.
  - If you cannot add calculated columns now, use `Mart DimDate[FiscalYearLabel]` as the X-axis legend field and `Mart DimDate[FiscalMonth]` as the X-axis field — this gives fiscal year grouping.
- Y-axis (Values) well: drag `_Time Measures[Monthly Revenue]`
- Secondary Y-axis: drag `_Sales Measures[Gross Margin %]` — this adds a second line. In the Format panel → Y-axis → enable Secondary Y-axis so this line uses its own scale (0-100%).
- Legend well: leave empty (only two lines, color differentiates them)

**Format settings:**
- Format → Lines → Line 1 (Monthly Revenue) → color: #1D9E75 (teal green), Line style: Solid, Width: 2.5px
- Format → Lines → Line 2 (Gross Margin %) → color: #D85A30 (coral), Line style: Dashed, Width: 2px
- Format → X-axis → Title: OFF (it's obvious)
- Format → Y-axis → Display units: Millions
- Format → Data labels → OFF (too cluttered for a trend line)
- Format → Title → text: `Revenue & Gross Margin Trend (Monthly)`

**IMPORTANT — Performance note:** You are using `_Time Measures[Monthly Revenue]` here, which reads from `FactMonthlyMetrics`. This is pre-aggregated. Do NOT use `_Sales Measures[Total Revenue]` in this line chart — that forces Power BI to aggregate 121,000 rows of FactSales across every month point, which is 10-30x slower.

**Add Prior Year line:**
- In the Values well, also drag `_Time Measures[Revenue PY]`
- Format → Lines → find the Revenue PY line → color: #B4B2A9 (light gray), Line style: Dashed, Width: 1.5px
- This creates the current vs prior year comparison without any slicer needed.

---

### 1.4 KPI Scorecard Table (right side)

**Visual type:** Table  
**Position:** Right 1/3 of canvas, same row as the trend chart. Approximately Width=380, Height=250.

**Steps:**
- Click Table visual in Visualizations panel
- In the Data panel, expand `Mart FactMonthlyMetrics`
- Drag `Mart FactMonthlyMetrics[KPIName]` into the Columns well
- Drag `Mart FactMonthlyMetrics[KPIValue]` into the Columns well
- Drag `Mart FactMonthlyMetrics[KPITarget]` into the Columns well
- Drag `Mart FactMonthlyMetrics[YoYChangePct]` into the Columns well
- Drag `Mart FactMonthlyMetrics[KPIStatus]` into the Columns well

**Add a visual-level filter to show only the most recent month:**
- In the Filters pane (right side), under "Filters on this visual"
- Add `Mart FactMonthlyMetrics[KPIYear]` and `Mart FactMonthlyMetrics[KPIMonth]`
- Set them to the latest available year and month in your data
- OR: use Top N filter on KPIMonth — Top 1 by KPIYear descending, then KPIMonth descending. This auto-updates as data refreshes.

**Conditional formatting on KPIStatus column:**
- Select the table visual → Format panel → Cell elements → KPIStatus column → Background color → ON
- Rules: if KPIStatus equals "Above Target" → background #EAF3DE. If "On Track" → background #FAEEDA. If "Below Target" → background #FCEBEB.
- Also apply Font color rules with matching dark text colors.

**Format settings:**
- Format → Column headers → Font size: 11pt, Bold: ON
- Format → Values → Font size: 11pt
- Format → Grid → Vertical gridlines: OFF, Horizontal gridlines: ON, color: light gray
- Format → Title → text: `KPI Scorecard — Current Month`
- Rename columns by clicking the column header in the visual: KPIName → "KPI", KPIValue → "Actual", YoYChangePct → "YoY %", KPIStatus → "Status"

---

### 1.5 Revenue by Territory Bar Chart

**Visual type:** Clustered bar chart (horizontal bars)  
**Position:** Bottom-left third of canvas. Width=380, Height=200.

**Steps:**
- Click Clustered bar chart in Visualizations panel
- Y-axis well: drag `Mart DimTerritory[TerritoryName]`
- X-axis well: drag `_Sales Measures[Total Revenue]`
- Sort: click the "..." on the visual → Sort by → Total Revenue → Descending

**Format settings:**
- Format → X-axis → Display units: Millions, Title: OFF
- Format → Data labels → ON, Display units: Millions, Decimal places: 1
- Format → Title → text: `Revenue by Territory`
- Format → Bars → color: #378ADD (blue)

**Interaction rule:**  
- Go to Format menu (top ribbon) → Edit interactions
- Click this bar chart visual
- On all other visuals on the page, click the "None" icon (circle with line) — this means clicking a bar does NOT filter other visuals
- This is critical — executive page must stay static

---

### 1.6 Gross Margin % by Product Category Bar Chart

**Visual type:** Clustered bar chart (horizontal)  
**Position:** Bottom-center. Width=380, Height=200.

**Steps:**
- Click Clustered bar chart
- Y-axis well: `Mart DimProduct[ProductCategory]`
- X-axis well: `_Sales Measures[Gross Margin %]`
- Sort descending by Gross Margin %

**Conditional bar colors:**
- Format panel → Bars → Conditional formatting → ON
- Rules: if value >= 0.40 → color #1D9E75. If value >= 0.20 and < 0.40 → color #BA7517. If value < 0.20 → color #E24B4A

**Format settings:**
- Format → X-axis → Format: Percentage, Decimal places: 1
- Format → Data labels → ON, Format: Percentage, Decimal places: 1
- Format → Title → text: `Gross Margin % by Product Category`
- Add a constant reference line at 20%: Format panel → Reference lines → Add line → Value: 0.20, color: red dashed, label: "20% threshold"

---

### 1.7 Three Strategic Insight Text Cards

**Visual type:** Card visual (text measure) — 3 cards  
**Position:** Bottom-right. Width=380, Height=200 total, stacked vertically.

For each card, you need a DAX text measure. These are already in your measure tables:
- `_Time Measures[Current Period Label]` — shows current month label like "May 2025"
- `_Sales Measures[Top Product Name]` — shows name of highest revenue product
- `_Finance Measures[Profitability Status]` — shows "Excellent / Good / Fair / Poor / Critical"

Create three Card visuals stacked vertically:
- Card 1: Field = `_Time Measures[Current Period Label]`, Category label: `Reporting Period`
- Card 2: Field = `_Sales Measures[Top Product Name]`, Category label: `Top Product by Revenue`
- Card 3: Field = `_Finance Measures[Profitability Status]`, Category label: `Profitability Status`

Format all three cards consistently: background color = `#F1EFE8` (light gray), no border, font size 16pt for value, 10pt for label.

---

### 1.8 Page 1 Drill-Through Setup

- Select the Territory bar chart
- Format menu → Edit interactions → set every other visual to "None" (as described above)
- Right-click the Territory bar chart → Add drill-through → navigate to page `Sales Performance`
  - This means: right-click a bar on the Territory chart → Drill through → Sales Performance → Sales Performance page opens pre-filtered to that territory

---

### 1.9 Page 1 Validation

- The KPI cards should show numbers. If they show BLANK, your FactMonthlyMetrics may have a date filter applied. Check Filters pane.
- The trend line should show 12+ monthly data points. If it shows one dot, your X-axis is not at the right hierarchy level — expand the date hierarchy.
- The KPI table should show exactly 6 rows (one per KPI metric). If it shows more, your KPIYear/KPIMonth filter is not applied.
- Clicking any visual should NOT change anything on the page (all interactions are set to None).

---

## PART 2 — PAGE 2: SALES PERFORMANCE

**Persona:** Sales Director  
**Primary data source:** `Mart FactSales` (~121,000 rows) + `Mart DimProduct`, `Mart DimDate`, `Mart DimTerritory`, `Mart DimPromotion`  
**Rule:** Full cross-filter enabled between most visuals. Slicers in top strip.

---

### 2.1 Slicer Strip (Top of Page)

Build 4 slicers in a horizontal strip at the top of the canvas, height ~50px.

**Slicer 1 — Date Range**
- Click Slicer visual
- Field well: `Mart DimDate[FullDate]`
- Format panel → Slicer settings → Style: Between (gives a date range picker with start and end date inputs)
- Format → Title → text: `Date Range`
- Default value: Set to last 12 months. To do this: Format panel → Slicer settings → Default value → Relative date → Last 12 months (relative date slicer only available if you switch style to "Relative" — choose either Between for custom range or Relative for always-rolling)
- Recommended: use "Relative" style, set to "Last 1 Year"

**Slicer 2 — Territory**
- Click Slicer visual
- Field well: `Mart DimTerritory[TerritoryName]`
- Format → Slicer settings → Style: Dropdown
- Format → Title → text: `Territory`

**Slicer 3 — Product Category**
- Click Slicer visual
- Field well: `Mart DimProduct[ProductCategory]`
- Format → Slicer settings → Style: Dropdown
- Format → Title → text: `Category`

**Slicer 4 — Promotion**
- Click Slicer visual
- Field well: `Mart DimPromotion[PromotionName]` (this column should exist on DimPromotion)
- If PromotionName does not exist, use `Mart FactSales[PromotionId]` — but note NULL will appear for non-promoted orders
- Format → Slicer settings → Style: Dropdown
- Check "Show Select All" option in Format panel

**Add Reset Filters button:**
- Insert → Buttons → Reset
- Label: ↺ Reset Filters
- In Format panel → Action → Type: Reset to default
- Place top-right corner of canvas

---

### 2.2 KPI Cards Row — 6 Cards

Same approach as Page 1 but these cards ARE affected by slicers (default behavior — do not set interactions to None).

**Card 1:** Field = `_Sales Measures[Total Revenue]`  
**Card 2:** Field = `_Sales Measures[Gross Margin %]`  
**Card 3:** Field = `_Sales Measures[Total Orders]`  
**Card 4:** Field = `_Sales Measures[Average Order Value]`  
**Card 5:** Field = `_Sales Measures[Total Units Sold]`  
**Card 6:** Field = `_Time Measures[Revenue YoY %]`  

For Card 6 (YoY %):
- Conditional formatting on the value: green if positive, red if negative
- Format → Callout value → Conditional formatting → Color scale: min color red, midpoint white at 0, max color green

Place all 6 cards in a row below the slicer strip. Each card ~180px wide, height ~80px.

---

### 2.3 Revenue + Gross Margin % Trend — Combo Chart

**Visual type:** Line and clustered column chart (combo chart)  
**Position:** Left ~55% of canvas, below KPI cards. Height ~240px.

**Steps:**
- In Visualizations panel, find the "Line and clustered column chart" icon (has both bars and a line)
- X-axis well: `Mart DimDate[FiscalYearLabel]` and `Mart DimDate[FiscalMonth]` — this creates a fiscal hierarchy. Expand to the Month level in the visual.
  - ALTERNATIVELY: use a calculated column `MonthYear` = FORMAT([FullDate], "MMM YYYY") on DimDate, and sort it by a numeric Month column. This is cleaner.
- Column Y-axis well (left axis, bars): `_Time Measures[Monthly Revenue]`
- Line Y-axis well (right axis, line): `_Sales Measures[Gross Margin %]`

**Format settings:**
- Format → Columns → color: #1D9E75
- Format → Lines → Line color: #D85A30, Line width: 2.5px
- Format → Y-axis (left) → Display units: Millions, Title: "Revenue ($M)"
- Format → Y-axis (right) → Format: Percentage, Title: "Gross Margin %"
- Format → X-axis → Title: OFF, Concatenate labels: OFF
- Format → Title → text: `Monthly Revenue & Margin Trend`
- Format → Data labels → OFF (too cluttered)
- Format → Reference lines → Add at Gross Margin % = 0.30 (30% reference), dashed gray

---

### 2.4 Revenue by Territory — Horizontal Bar Chart

**Visual type:** Clustered bar chart (horizontal)  
**Position:** Right ~40% of canvas, same row as trend chart. Height ~240px.

**Steps:**
- Click Clustered bar chart
- Y-axis well: `Mart DimTerritory[TerritoryName]`
- X-axis well: `_Sales Measures[Total Revenue]`
- Sort descending by Total Revenue

**Format settings:**
- Format → X-axis → Display units: Millions
- Format → Data labels → ON, Display units: Millions, Position: Outside end
- Format → Title → text: `Revenue by Territory`
- Bars color: #378ADD

**Drill-through on this visual:**
- Right-click a bar → Drill through → Sales Performance (self — same page, pre-filtered by territory)
- This lets users click a territory and immediately filter all other visuals on the page to that territory

**Tooltip page setup:**
- Format panel → Tooltip → Type: Report page
- Page: create a tooltip page later (see Part 9 — Tooltip Pages)
- For now, leave tooltip as Default

---

### 2.5 Top 10 Products by Revenue — Horizontal Bar Chart

**Visual type:** Clustered bar chart (horizontal)  
**Position:** Bottom-left third of canvas. Height ~200px.

**Steps:**
- Click Clustered bar chart
- Y-axis well: `Mart DimProduct[ProductName]`
- X-axis well: `_Sales Measures[Total Revenue]`
- Add a visual-level top N filter:
  - In Filters pane → "Filters on this visual" → drag `Mart DimProduct[ProductName]`
  - Filter type: Top N → Show top: 10 → By value: `_Sales Measures[Total Revenue]`
  - Click Apply filter
- Sort descending by Total Revenue
- Add secondary axis: Values well → also add `_Sales Measures[Gross Margin %]` → in Format panel → enable secondary Y-axis for this measure → change it to a line. This requires switching to Line and Clustered Column visual type.

**Format settings:**
- Format → Title → text: `Top 10 Products by Revenue`
- Format → X-axis → Display units: Thousands
- Format → Data labels → ON

**Drill-through:**
- Right-click any product bar → Drill through → `_Product Detail` page (you will build this in Part 8)

---

### 2.6 Revenue by Category — Treemap

**Visual type:** Treemap  
**Position:** Bottom-center. Height ~200px.

**Steps:**
- Click Treemap in Visualizations panel
- Category well: `Mart DimProduct[ProductCategory]`
- Details well: `Mart DimProduct[ProductSubcategory]`
- Values well: `_Sales Measures[Total Revenue]`

The treemap automatically creates a two-level hierarchy. Clicking a category shows its subcategories.

**Color by Gross Margin %:**
- In the Color saturation well (if available in treemap), drag `_Sales Measures[Gross Margin %]`
- Format → Colors → Diverging: ON, min color red (low margin), max color green (high margin)

**Format settings:**
- Format → Data labels → ON, Font size: 9pt (keep small — tiles can be narrow)
- Format → Title → text: `Revenue by Category & Subcategory`

**Interaction:** Clicking a category tile cross-filters the Top 10 Products bar chart and the trend chart. This is default behavior — no changes needed.

---

### 2.7 Promotion Analysis — Clustered Column Chart

**Visual type:** Clustered column chart  
**Position:** Bottom-right. Height ~200px.

**Steps:**
- Click Clustered column chart
- X-axis well: add a static grouping. You need to compare Promoted vs Non-Promoted.
  - APPROACH: Create a calculated table or use a "What-if parameter" — simplest approach is to build two Card visuals instead for promoted vs non-promoted, and make a simple table.
  - PRACTICAL APPROACH for a column chart: Create a disconnected table with two rows ("Promoted", "Non-Promoted"). Then use SWITCH measures. Since this is complex, do this instead:

**Alternative — simpler and more readable:**
- Use a **Matrix** visual instead
- Rows well: `Mart DimPromotion[PromotionName]` (use "No Promotion" for blank PromotionIds — this requires a handling note)
- Values well: `_Sales Measures[Promoted Sales Revenue]`, `_Sales Measures[Promoted Margin %]`, `_Sales Measures[Promotion Attach Rate %]`
- Show subtotals: ON
- Format → Conditional formatting on Promoted Margin %: green if > Non-Promoted Margin %

**Note on PromotionId NULLs:** FactSales[PromotionId] is NULL for non-promoted orders. Power BI shows these as "(Blank)" in the matrix row. Rename this row: in the matrix visual, right-click the (Blank) row → Rename → type "No Promotion".

---

### 2.8 YoY Comparison Bookmark

**Steps:**
- Set the Date slicer to "This fiscal year"
- View menu → Bookmarks → Add bookmark → name it "Current Year View"
- Change Date slicer to "Last fiscal year"
- Add bookmark → name it "Prior Year View"
- Now add two buttons:
  - Insert → Buttons → Blank → label: `This Year` → Action: Bookmark → Current Year View
  - Insert → Buttons → Blank → label: `Prior Year` → Action: Bookmark → Prior Year View
- Place both buttons near the top-right, below the Reset button

---

### 2.9 Page 2 Validation

- Revenue card should change when you select a territory in the slicer
- Top 10 products list should update when you select a category from the treemap
- Clicking a treemap tile should update the bar chart and trend line (cross-filter working)
- The YoY % card should go red if the selected period has lower revenue than prior year

---

## PART 3 — PAGE 3: INVENTORY INTELLIGENCE

**Persona:** Operations Manager  
**Primary data sources:** `Mart FactInventorySnapshot` (504 rows — fast), `Mart FactMonthlyMetrics` (for turnover trend)  
**Rule:** Note that FactInventorySnapshot is a point-in-time snapshot, not historical inventory movement. Add a disclaimer text box on this page.

---

### 3.1 Slicers

**Slicer 1 — Product Category**
- Field: `Mart DimProduct[ProductCategory]`
- Style: Dropdown

**Slicer 2 — Product Subcategory**
- Field: `Mart DimProduct[ProductSubcategory]`
- Style: Dropdown
- Make this slicer dependent on Category slicer — it will filter automatically via the DimProduct relationship

**Slicer 3 — Warehouse**
- Field: `Mart DimWarehouse[WarehouseName]`
- Style: Dropdown
- IMPORTANT NOTE: This slicer filters via the BridgeProductWarehouse → DimProduct → FactInventorySnapshot path. Confirm this path works by checking that selecting a warehouse changes the Total On Hand Qty card. If it does not filter, the bridge relationship cross-filter direction may not be set to Both. Go to Model view → double-click the BridgeProductWarehouse → DimProduct relationship → set Cross filter direction to Both.

**Disclaimer Text Box:**
- Insert → Text box
- Text: `⚠ Inventory values reflect the latest snapshot date. Turnover trend is sourced from pre-aggregated monthly metrics.`
- Font size: 9pt, color: #BA7517 (amber)
- Place in top-right corner of page, small

---

### 3.2 KPI Cards Row — 5 Cards

**Card 1:** Field = `_Inventory Measures[Total On Hand Qty]`  
Category label: `Total Stock (Units)`

**Card 2:** Field = `_Inventory Measures[Inventory Turnover]`  
Category label: `Avg Inventory Turnover`  
Format: 1 decimal place

**Card 3:** Field = `_Inventory Measures[Stockout Risk Count]`  
Category label: `Stockout Risk Products`  
Conditional color: red if > 0

**Card 4:** Field = `_Inventory Measures[Below Safety Stock Count]`  
Category label: `Below Safety Stock`  
Conditional color: red if > 0

**Card 5:** Field = `_Inventory Measures[Inventory Coverage Ratio]`  
Category label: `Coverage Ratio`  
Format: 1 decimal place  
Conditional color: green if >= 1.5, amber if 1.0-1.5, red if < 1.0

---

### 3.3 Product Inventory Detail Table (main visual)

**Visual type:** Table  
**Position:** Left ~60% of canvas, takes up most vertical space. Height ~320px.

**Steps:**
- Click Table visual
- Columns well — drag these fields in this order:
  1. `Mart DimProduct[ProductName]`
  2. `Mart DimProduct[ProductCategory]`
  3. `Mart FactInventorySnapshot[OnHandQuantity]`
  4. `Mart FactInventorySnapshot[SafetyStockLevel]`
  5. `Mart FactInventorySnapshot[ReorderPoint]`
  6. `_Inventory Measures[Inventory Turnover]`
  7. `_Inventory Measures[Days Inventory Outstanding]`
  8. `_Inventory Measures[Stockout Risk %]`

**Rename columns in the visual:**
- Double-click each column header: OnHandQuantity → "On Hand", SafetyStockLevel → "Safety Stock", ReorderPoint → "Reorder Pt", Inventory Turnover → "Turnover", Days Inventory Outstanding → "DIO (days)"

**Conditional formatting:**
- Select table → Format panel → Cell elements
- On "On Hand" column: Background color → Rules: if value <= Reorder Point → red. (Note: you cannot directly compare two columns in conditional formatting rules. Use a fixed threshold approach: if value <= 50 → red, or create a calculated column `StockStatus` = IF([OnHandQuantity] <= [ReorderPoint], "Risk", "OK") in FactInventorySnapshot, then color-code that column.)
- Recommended approach: Add the calculated column `StockStatus` to FactInventorySnapshot: go to FactInventorySnapshot in Data view → New column → `StockStatus = IF(FactInventorySnapshot[OnHandQuantity] <= FactInventorySnapshot[ReorderPoint], "Risk", IF(FactInventorySnapshot[OnHandQuantity] <= FactInventorySnapshot[SafetyStockLevel], "Low", "OK"))`
- Then add StockStatus to the table and apply conditional formatting: "Risk" → red background, "Low" → amber, "OK" → green

**Sorting:** Default sort by Inventory Turnover ascending (lowest turnover = most at risk, see first)

**Drill-through:** Right-click any row → Drill through → `_Product Detail` page

**Format settings:**
- Format → Values → Font size: 11pt
- Format → Column headers → Font size: 11pt, Bold: ON
- Format → Grid → Horizontal gridlines: ON, Vertical: OFF
- Format → Title → text: `Product Stock Detail`

---

### 3.4 Inventory Turnover Trend Line Chart

**Visual type:** Line chart  
**Position:** Top-right quadrant. Width ~380px, Height ~170px.

**Steps:**
- Click Line chart
- X-axis well: `Mart DimDate[FiscalYearLabel]` and `Mart DimDate[FiscalMonth]`
- Values well: `_Inventory Measures[Monthly Inventory Turnover (Trend)]`
- Add reference line: Format panel → Reference lines → Add → Value: 4 (or whatever your target turnover is) → color red dashed → Label: "Target"

**Format settings:**
- Format → Lines → color: #7F77DD (purple), Width: 2.5px
- Format → X-axis → Title: OFF
- Format → Title → text: `Inventory Turnover Trend (Monthly)`
- Format → Data labels → OFF

**IMPORTANT:** This line chart uses `_Inventory Measures[Monthly Inventory Turnover (Trend)]` which reads from `FactMonthlyMetrics` filtered to MetricName = "InventoryTurnover". If the line is flat or shows only one point, confirm the DAX measure has the correct FILTER condition on FactMonthlyMetrics[MetricName].

---

### 3.5 ABC Class Distribution — Donut Chart

**Visual type:** Donut chart  
**Position:** Bottom-right, beside turnover chart. Width ~200px, Height ~170px.

**IMPORTANT PREREQUISITE:** This donut requires an `ABCClass` column on DimProduct. Check if it exists: expand `Mart DimProduct` in Data panel and look for an ABCClass column.

**If ABCClass column exists:**
- Click Donut chart
- Legend well: `Mart DimProduct[ABCClass]`
- Values well: `_Sales Measures[Total Revenue]`
- Format → Colors: A = #1D9E75 (green/high value), B = #BA7517 (amber/medium), C = #E24B4A (red/low)
- Format → Detail labels → ON
- Format → Title → text: `Revenue by ABC Class`

**If ABCClass column does NOT exist yet** (per the dev doc, this is a future enhancement):
- Replace this visual with a clustered column chart showing Revenue by ProductCategory
- Add a note in a text box: `ABC classification pending — replace with ABC column when available`
- Y-axis: `Mart DimProduct[ProductCategory]`, X-axis: `_Sales Measures[Total Revenue]`

---

### 3.6 Stock Risk Scatter Chart

**Visual type:** Scatter chart  
**Position:** Bottom-left, below the main table. Width ~380px, Height ~200px.

This is the most actionable visual on this page. Four quadrants identify: healthy stock, dead stock, stockout risk, and overstock.

**Steps:**
- Click Scatter chart in Visualizations panel
- Details well (this defines each dot): `Mart DimProduct[ProductName]`
- X-axis well: `_Inventory Measures[Inventory Turnover]`
- Y-axis well: `Mart FactInventorySnapshot[OnHandQuantity]`
- Size well: leave empty or add `_Sales Measures[Total Revenue]` (makes high-revenue products more visible)
- Color saturation/Play Axis: If ABCClass exists, drag `Mart DimProduct[ABCClass]` to the Legend well for color coding

**Add reference lines to create quadrants:**
- Format panel → X-axis → Reference line → Value: 4 → color: gray dashed, label: "Turnover threshold"
- Format panel → Y-axis → Reference line → Value: 100 → color: gray dashed, label: "Stock threshold"
- Adjust the 100 threshold based on your actual average stock levels

**Quadrant interpretation (add text boxes near each quadrant):**
- High turnover + Low stock (top-right): Stockout risk — watch these
- Low turnover + High stock (top-left): Dead stock — action required
- High turnover + Low stock (bottom-right): Healthy
- Low turnover + Low stock (bottom-left): Discontinue candidates

Add four small text boxes on the canvas (not inside the visual) labeling each quadrant.

**Format settings:**
- Format → X-axis → Title: "Turnover Rate (higher = faster moving)"
- Format → Y-axis → Title: "Units On Hand"
- Format → Title → text: `Turnover vs Stock Level — Risk Quadrant`
- Format → Bubbles → Size: 8 (medium, not too big)

---

### 3.7 Top 15 Products by DIO (Slowest Moving)

**Visual type:** Clustered bar chart (horizontal)  
**Position:** Below the risk scatter. Width ~380px, Height ~200px.

**Steps:**
- Click Clustered bar chart
- Y-axis well: `Mart DimProduct[ProductName]`
- X-axis well: `_Inventory Measures[Days Inventory Outstanding]`
- Top N filter: In Filters pane → Filters on this visual → add ProductName → Top N → Top 15 → By value: Days Inventory Outstanding
- Sort descending (highest DIO first)

**Format settings:**
- Format → Bars → color: #D85A30 (coral/orange — slow movement = warning)
- Format → Data labels → ON, Decimal places: 0
- Format → Title → text: `Top 15 Products by Days on Hand (Slowest Moving)`
- Format → X-axis → Title: "Days Inventory Outstanding"

---

## PART 4 — PAGE 4: PROCUREMENT

**Persona:** Procurement Manager  
**Primary data sources:** `Mart FactPurchases` (~8,800 rows), `Mart DimSupplier`, `Mart FactMonthlyMetrics`  
**Note:** On-time delivery is simulated (expected delivery = OrderDate + 7 days). Add a disclaimer.

---

### 4.1 Slicers

**Slicer 1 — Date Range:** `Mart DimDate[FullDate]`, style: Relative, Last 12 months  
**Slicer 2 — Supplier:** `Mart DimSupplier[SupplierName]`, style: Dropdown, Show "Select All"  
**Slicer 3 — Purchase Status:** `Mart FactPurchases[StatusDesc]`, style: Dropdown  
  - Note: StatusDesc should be a calculated column on FactPurchases: `StatusDesc = SWITCH(FactPurchases[Status], 1, "Pending", 2, "Approved", 3, "Rejected", 4, "Completed", "Unknown")`  
  - If this column doesn't exist yet, use `Mart FactPurchases[Status]` and accept numeric values, or create the calculated column now in Data view.
  
**Slicer 4 — Credit Rating:** `Mart DimSupplier[CreditRatingDesc]`, style: Dropdown  

**Disclaimer text box:**  
`⚠ On-time delivery is simulated. Expected delivery = Order Date + 7 days.`  
Font size 9pt, color amber. Place top-right.

---

### 4.2 KPI Cards Row — 5 Cards

**Card 1:** `_Supplier Measures[Total Purchase Spend]`  
Format: Display units = Millions, Decimal places: 1, prefix: $  
Category label: `Total Procurement Spend`

**Card 2:** `_Supplier Measures[Supplier On-Time %]`  
Format: Percentage, 1 decimal  
Category label: `On-Time Delivery %`  
Conditional color: green >= 90%, amber 75-89%, red < 75%

**Card 3:** `_Supplier Measures[Avg Lead Time Days]`  
Format: 1 decimal, suffix: " days"  
Category label: `Avg Lead Time`

**Card 4:** `_Supplier Measures[HighRisk Spend %]`  
Format: Percentage, 1 decimal  
Category label: `High-Risk Supplier Spend`  
Conditional color: red if > 20%

**Card 5:** `_Supplier Measures[Active Supplier Count]`  
Format: Whole number  
Category label: `Active Suppliers`

---

### 4.3 Supplier Scorecard Table (main visual)

**Visual type:** Table  
**Position:** Left ~55%, spanning most of the vertical canvas. Height ~300px.

**Columns well — drag in this order:**
1. `Mart DimSupplier[SupplierName]`
2. `_Supplier Measures[Total Purchase Spend]`
3. `_Supplier Measures[Supplier On-Time %]`
4. `_Supplier Measures[Avg Lead Time Days]`
5. `_Supplier Measures[Avg Fulfillment Rate %]`
6. `_Supplier Measures[Rejection Rate %]`
7. `Mart DimSupplier[CreditRatingDesc]`

**Add PerformanceTier column:**
- You need a DAX measure or calculated column for PerformanceTier. If not in your measure tables, add a calculated column to DimSupplier:
  - In Data view, select DimSupplier → New column
  - This depends on OTP % which is a measure, not a column — you cannot use a measure in a calculated column directly
  - WORKAROUND: Create a measure `Supplier Performance Tier = SWITCH(TRUE(), [Supplier On-Time %] >= 0.90, "Excellent", [Supplier On-Time %] >= 0.75, "Good", [Supplier On-Time %] >= 0.50, "Fair", "Poor")`
  - Add this measure to the table's Columns well
  - Apply conditional formatting: Excellent → green, Good → teal, Fair → amber, Poor → red

**Format settings:**
- Format → Values → Font size: 11pt
- Format → Column headers → Bold: ON, Font size: 11pt
- Format → Title → text: `Supplier Scorecard`
- Sort by Total Purchase Spend descending by default

**Drill-through:** Right-click supplier name → Drill through → `_Supplier Detail` page

**Rename columns:**
- SupplierName → "Supplier"
- Total Purchase Spend → "Spend ($)"
- Supplier On-Time % → "OTP %"
- Avg Lead Time Days → "Lead Time (d)"
- Avg Fulfillment Rate % → "Fulfillment %"
- Rejection Rate % → "Rejection %"
- CreditRatingDesc → "Credit Rating"

---

### 4.4 Top Suppliers by Spend — Combo Bar + Line

**Visual type:** Line and clustered column chart  
**Position:** Right side, top half. Width ~380px, Height ~240px.

**Steps:**
- Click Line and clustered column chart
- X-axis well: `Mart DimSupplier[SupplierName]`
- Column Y-axis well: `_Supplier Measures[Total Purchase Spend]`
- Line Y-axis well: `_Supplier Measures[Supplier On-Time %]`
- Add Top N filter: Top 15 by Total Purchase Spend in Filters pane
- Sort descending by spend

**Format settings:**
- Format → Columns → color: #378ADD (blue)
- Format → Lines → color: #1D9E75 (green), width: 2.5px
- Format → Y-axis (left) → Display units: Thousands, title: "Spend ($K)"
- Format → Y-axis (right) → Format: Percentage, Min: 0, Max: 1, title: "OTP %"
- Format → X-axis → Concatenate labels: OFF, text angle: -45 degrees (for long supplier names)
- Format → Title → text: `Top 15 Suppliers: Spend vs On-Time %`

---

### 4.5 Monthly OTP % Trend — Line Chart

**Visual type:** Line chart  
**Position:** Right side, bottom-left. Width ~190px, Height ~180px.

**Steps:**
- Click Line chart
- X-axis well: `Mart DimDate[FiscalYearLabel]` + `Mart DimDate[FiscalMonth]`
- Values well: `_Supplier Measures[Monthly Supplier OTP (Trend)]`
- Add reference line: Value = 0.90, color red dashed, label "90% target"

**Format settings:**
- Format → Lines → color: #1D9E75, width: 2px
- Format → Y-axis → Format: Percentage, Min: 0.5 (don't start at 0 — makes variation more visible)
- Format → Title → text: `Monthly OTP % Trend`

---

### 4.6 Lead Time Distribution — Column Chart

**Visual type:** Clustered column chart  
**Position:** Right side, bottom-center. Width ~190px, Height ~180px.

**You need a LeadTimeBin calculated column on FactPurchases.** If not yet created:
- Data view → FactPurchases → New column:
  - `LeadTimeBin = IF(ISBLANK(FactPurchases[ShipDate]) || ISBLANK(FactPurchases[OrderDate]), "Unknown", SWITCH(TRUE(), DATEDIFF(FactPurchases[OrderDate], FactPurchases[ShipDate], DAY) <= 3, "1-3 days", DATEDIFF(FactPurchases[OrderDate], FactPurchases[ShipDate], DAY) <= 6, "4-6 days", DATEDIFF(FactPurchases[OrderDate], FactPurchases[ShipDate], DAY) <= 10, "7-10 days", DATEDIFF(FactPurchases[OrderDate], FactPurchases[ShipDate], DAY) <= 14, "11-14 days", "15+ days"))`
  - Then create a sort column: `LeadTimeBinSort = SWITCH(FactPurchases[LeadTimeBin], "1-3 days", 1, "4-6 days", 2, "7-10 days", 3, "11-14 days", 4, "15+ days", 5, 6)`
  - In Data view, select LeadTimeBin column → Sort by column → LeadTimeBinSort

**Visual setup:**
- X-axis well: `Mart FactPurchases[LeadTimeBin]`
- Y-axis well: `_Supplier Measures[Total Purchase Orders]`
- Sort by the sort column (auto-sorted if sort-by-column is set correctly)

**Format settings:**
- Format → Bars → color: #7F77DD (purple)
- Format → Title → text: `Lead Time Distribution (Days)`

---

### 4.7 Spend by Credit Rating — Donut Chart

**Visual type:** Donut chart  
**Position:** Right side, bottom-right. Width ~190px, Height ~180px.

**Steps:**
- Click Donut chart
- Legend well: `Mart DimSupplier[CreditRatingDesc]`
- Values well: `_Supplier Measures[Total Purchase Spend]`
- Format → Colors: manually set each credit rating to a color gradient:
  - Excellent (1) → #1D9E75 (green)
  - Good (2) → #639922
  - Average (3) → #BA7517 (amber)
  - Poor (4) → #D85A30 (orange)
  - Very Poor (5) → #E24B4A (red)
- Format → Detail labels → ON, show both value and percentage
- Format → Title → text: `Spend by Supplier Credit Rating`

---

## PART 5 — PAGE 5: CUSTOMER ANALYTICS

**Persona:** Sales Director  
**Primary data sources:** `Mart FactSales`, `Mart DimCustomer`, `Mart FactMonthlyMetrics`  
**Note:** RFM segments in this page come from DAX measures in `_Customer Measures`. No Python dependency.

---

### 5.1 Slicers

**Slicer 1 — Date:** `Mart DimDate[FullDate]`, style: Relative, Last 12 months  
**Slicer 2 — Territory:** `Mart DimTerritory[TerritoryName]`, style: Dropdown  
**Slicer 3 — Customer Type:** `Mart DimCustomer[CustomerType]`, style: Tile (two tiles: "Person" and "Store")  
  - Style Tile shows both options as clickable buttons — more readable than a dropdown for a two-value field

---

### 5.2 KPI Cards Row — 5 Cards

**Card 1:** `_Customer Measures[Monthly Active Customers (Trend)]`  
Category label: `Active Customers (This Month)`

**Card 2:** `_Customer Measures[Avg Revenue per Active Customer]`  
Format: $, Decimal places: 0  
Category label: `Revenue per Customer`

**Card 3:** `_Customer Measures[Avg Orders per Customer]`  
Format: 1 decimal  
Category label: `Orders per Customer`

**Card 4:** `_Customer Measures[New Customers (Period)]`  
Format: whole number  
Category label: `New Customers`

**Card 5:** `_Customer Measures[Customer Retention Rate %]`  
Format: Percentage, 1 decimal  
Category label: `Retention Rate`  
Conditional color: green >= 80%, amber 60-79%, red < 60%

---

### 5.3 RFM Segment Distribution — Stacked Bar Chart

**Visual type:** Clustered column chart (or stacked if adding Customer Type split)  
**Position:** Left ~50%, top half. Height ~220px.

**IMPORTANT NOTE on RFM segments:** The `_Customer Measures` table has aggregate RFM measures (Avg Recency, Avg Frequency, Avg Monetary) but the actual customer-level segment labels (Champions, Loyal, At Risk, Lost) require either:
- The `Mart CustomerSegments` table (Python-generated) — if this table is in your model, use it
- Or a calculated column on DimCustomer that assigns segment labels based on CustomerSk

**If CustomerSegments table is loaded:**
- X-axis well: `Mart CustomerSegments[SegmentLabel]` (values: Champions, Loyal, At Risk, Lost)
- Y-axis well: COUNT of CustomerSk (drag `Mart DimCustomer[CustomerSk]` and aggregate as Count)
- Legend well (for stacked): `Mart DimCustomer[CustomerType]`
- Add secondary axis: Total Revenue per segment → drag `_Sales Measures[Total Revenue]` → switch to line type

**If CustomerSegments is NOT loaded (use vw_CustomerRFM fallback approach):**
- Since views are not imported per your dev doc, you need a DAX-based approach
- Create a calculated column on DimCustomer in the Data view:
  - `RFMSegment = VAR LastPurchase = CALCULATE(MAX(FactSales[OrderDate]), RELATEDTABLE(FactSales)) VAR RecencyDays = DATEDIFF(LastPurchase, TODAY(), DAY) VAR OrderCount = CALCULATE(DISTINCTCOUNT(FactSales[SalesOrderId]), RELATEDTABLE(FactSales)) RETURN SWITCH(TRUE(), RecencyDays <= 90 && OrderCount >= 5, "Champions", RecencyDays <= 180 && OrderCount >= 2, "Loyal", RecencyDays <= 365, "At Risk", "Lost")`
- This calculated column writes the segment into DimCustomer at model refresh time
- Then use `Mart DimCustomer[RFMSegment]` as the X-axis

**Format settings:**
- Format → Colors: Champions = #1D9E75, Loyal = #378ADD, At Risk = #BA7517, Lost = #E24B4A
- Format → Data labels → ON
- Format → Title → text: `Customers by RFM Segment`

---

### 5.4 Monthly Active Customers Trend — Line Chart

**Visual type:** Line chart  
**Position:** Right ~45%, top half. Height ~220px.

**Steps:**
- X-axis: `Mart DimDate[FiscalYearLabel]` + `Mart DimDate[FiscalMonth]`
- Values: `_Customer Measures[Monthly Active Customers (Trend)]`
- Add second line: `_Time Measures[Revenue PY]` — actually add `_Customer Measures[Monthly Active Customers (Trend)]` and separately use a calculation for PY active customers if you have one. If not, just show the current trend.

**Format settings:**
- Format → Lines → color: #D4537E (pink), width: 2.5px
- Format → Title → text: `Monthly Active Customers Trend`
- Format → Y-axis → Display units: None (customer counts are in hundreds/thousands, show exact)

---

### 5.5 Revenue + AOV by Customer Type — Clustered Column Chart

**Visual type:** Clustered column chart  
**Position:** Bottom-left. Height ~200px.

**Steps:**
- X-axis well: `Mart DimCustomer[CustomerType]` (two values: "Person", "Store")
- Y-axis well: `_Sales Measures[Total Revenue]`
- Add second series: `_Sales Measures[Average Order Value]` → enable secondary Y-axis for this measure
- This creates a side-by-side view of total revenue vs AOV per customer type

**Format settings:**
- Format → Columns → Series 1 (Revenue) color: #378ADD, Series 2 (AOV) color: #D85A30
- Format → Title → text: `Revenue & AOV by Customer Type`

---

### 5.6 Customer Cohort Matrix

**Visual type:** Matrix  
**Position:** Bottom-center. Height ~200px.

This matrix shows ordering behavior by customer tenure.

**You need a TenureBand calculated column on DimCustomer:**
- Data view → DimCustomer → New column:
  - `TenureBand = VAR FirstOrder = CALCULATE(MIN(FactSales[OrderDate]), RELATEDTABLE(FactSales)) VAR TenureMonths = DATEDIFF(FirstOrder, TODAY(), MONTH) RETURN SWITCH(TRUE(), TenureMonths <= 6, "0-6 months", TenureMonths <= 12, "6-12 months", TenureMonths <= 24, "12-24 months", "24+ months")`
  - Add sort column: `TenureBandSort = SWITCH(DimCustomer[TenureBand], "0-6 months", 1, "6-12 months", 2, "12-24 months", 3, "24+ months", 4)`
  - Set TenureBand to sort by TenureBandSort

**Matrix setup:**
- Rows well: `Mart DimCustomer[TenureBand]`
- Columns well: `Mart DimCustomer[RFMSegment]` (if calculated column was created in 5.3)
- Values well: `_Customer Measures[Avg Orders per Customer]`
- Enable conditional formatting heatmap on the values: Format → Cell elements → Background color → Color scale → min white, max: #378ADD

**Format settings:**
- Format → Row headers → Font size: 11pt
- Format → Column headers → Font size: 11pt, Bold: ON
- Format → Values → Font size: 11pt, Decimal places: 1
- Format → Title → text: `Avg Orders per Customer — Tenure × Segment`

---

### 5.7 Top Territories by Customer Concentration — Bar Chart

**Visual type:** Clustered bar chart (horizontal)  
**Position:** Bottom-right. Height ~200px.

**Steps:**
- Y-axis well: `Mart DimTerritory[TerritoryName]`
- X-axis well: `_Customer Measures[Total Distinct Customers]`
- Add second measure to X-axis: `_Sales Measures[Average Order Value]` → enable secondary axis

**Format settings:**
- Format → Bars → color: #7F77DD (purple)
- Format → Title → text: `Customer Count & AOV by Territory`
- Sort descending by customer count

---

## PART 6 — PAGE 6: FINANCIAL OVERVIEW

**Persona:** CEO / CFO  
**Primary data sources:** `_Finance Measures`, `_Sales Measures`, `Mart FactMonthlyMetrics`, `Mart DimProduct`  
**This page tells the P&L story — Revenue to Gross Profit, margin trends, Pareto analysis.**

---

### 6.1 Slicers

**Slicer 1 — Fiscal Year:** `Mart DimDate[FiscalYearLabel]`, style: Dropdown  
**Slicer 2 — Product Category:** `Mart DimProduct[ProductCategory]`, style: Dropdown  
**Slicer 3 — Margin Tier:** `Mart DimProduct[MarginTier]`, style: Tile (three tiles: High / Mid / Low)  
  - MarginTier already exists on DimProduct per the data dictionary

---

### 6.2 KPI Cards Row — 5 Cards

**Card 1:** `_Finance Measures[Net Revenue]`  
Format: Display units Millions, 1 decimal, prefix $  
Category label: `Net Revenue`

**Card 2:** `_Finance Measures[COGS]`  
Format: Display units Millions, 1 decimal, prefix $  
Category label: `Cost of Goods Sold`

**Card 3:** `_Finance Measures[Gross Profit]`  
Format: Display units Millions, 1 decimal, prefix $  
Category label: `Gross Profit`  
Conditional color: green if positive, red if negative

**Card 4:** `_Finance Measures[Gross Profit Margin %]`  
Format: Percentage, 1 decimal  
Category label: `GP Margin %`

**Card 5:** `_Finance Measures[Gross Profit YoY %]`  
Format: Percentage, 1 decimal  
Category label: `Gross Profit YoY`  
Conditional color: green if positive, red if negative

---

### 6.3 Waterfall Chart — Revenue to Gross Profit by Category

**Visual type:** Waterfall chart  
**Position:** Left ~50% of canvas, below KPI cards. Height ~260px.

This is the signature visual of this page. It shows how each product category contributes to or reduces gross profit.

**Steps:**
- Click Waterfall chart in Visualizations panel
- Category well: `Mart DimProduct[ProductCategory]`
- Y-axis well (Breakdown): `_Sales Measures[Gross Margin $]`
- Sentiment well: the waterfall automatically shows increase vs decrease. Set:
  - Format → Sentiment colors → Increase: #1D9E75, Decrease: #E24B4A, Total: #378ADD

**FORMAT CRITICAL SETTINGS:**
- Format → Breakdown → Max breakdowns: all categories (set high, e.g. 20)
- Format → Data labels → ON, Display units: Millions, Decimal places: 1
- Format → Connector → color: gray, width: 1px
- Format → Title → text: `Gross Profit Contribution by Product Category`
- Format → Y-axis → Display units: Millions

**Reading this chart:** The leftmost bar is the starting total Revenue. Each colored bar shows how much gross profit each category contributes (green = adds profit, red = erodes margin, which can happen with negative-margin products). The rightmost bar is the total Gross Profit.

**KNOWN ISSUE:** Power BI waterfall chart shows the Y-axis field as both the "amount" and the breakdown. For a proper Revenue → COGS → Gross Profit waterfall, you would need to create a calculated table with manual row ordering. The approach above (Gross Margin $ broken down by category) is a practical alternative that tells the same story for operational use.

---

### 6.4 Monthly Gross Profit Trend — Line + Area Combo

**Visual type:** Line and stacked area chart  
**Position:** Right ~45%, below KPI cards. Height ~260px.

**Steps:**
- Click Line and stacked area chart
- X-axis well: `Mart DimDate[FiscalYearLabel]` + `Mart DimDate[FiscalMonth]`
- Y-axis (Area) well: `_Time Measures[Monthly Revenue]` — this makes the filled area
- Line well: add `_Sales Measures[Gross Margin %]` using the secondary Y-axis

**ALTERNATIVE simpler approach:** Use a simple line chart with two lines:
- Values: `_Time Measures[Monthly Revenue]` + `_Sales Measures[Gross Margin %]`
- Secondary Y-axis enabled for Gross Margin %

**Format settings:**
- Format → Lines → Revenue line color: #1D9E75, area fill: same color at 20% opacity
- Format → Lines → Margin line color: #D85A30
- Format → Y-axis (right) → Format: Percentage, min: 0
- Format → Title → text: `Monthly Gross Profit & Margin Trend`

---

### 6.5 Pareto Chart — Revenue Concentration by Product

**Visual type:** Line and clustered column chart (to simulate Pareto)  
**Position:** Bottom-left. Height ~220px.

A true Pareto chart is not a native Power BI visual, but you can simulate it with a combo chart.

**Steps:**
- Click Line and clustered column chart
- X-axis well: `Mart DimProduct[ProductName]`
- Column Y-axis well: `_Sales Measures[Total Revenue]`
- Line Y-axis well: You need a "Cumulative Revenue %" measure. Create this:
  - In `_Finance Measures`, add: `Cumulative Revenue % = DIVIDE( CALCULATE([Total Revenue], FILTER( ALLSELECTED(DimProduct), [Total Revenue] >= CALCULATE([Total Revenue], VALUES(DimProduct[ProductName])) ) ), CALCULATE([Total Revenue], ALL(DimProduct)) )`
  - This computes the cumulative share as you move from highest to lowest revenue product
- Apply Top N filter: Top 50 products by Total Revenue (showing all 504 is too cluttered for a Pareto)
- Sort bars descending by Total Revenue (columns descend left to right)
- The line should rise from near 0% on the left to ~100% on the right

**Format settings:**
- Format → Columns → color: #378ADD
- Format → Lines → color: #E24B4A, width: 2px
- Format → Y-axis (right) → Format: Percentage, Min: 0, Max: 1, Title: "Cumulative %"
- Add reference line on the secondary Y-axis at 80%: "80% revenue threshold"
- Format → Title → text: `Revenue Pareto — Product Concentration`
- Format → Bars → Data labels: OFF (too many bars)

**Read this chart:** The point where the red line crosses 80% on the right Y-axis tells you how many products generate 80% of your revenue. That point on the X-axis is your Pareto cutoff.

---

### 6.6 Gross Profit by Category — Stacked Bar Chart

**Visual type:** Clustered bar chart (horizontal) with two measures  
**Position:** Bottom-center. Height ~220px.

**Steps:**
- Click Clustered bar chart
- Y-axis well: `Mart DimProduct[ProductCategory]`
- X-axis well (first bar): `_Sales Measures[Total Revenue]`
- X-axis well (second bar): `_Finance Measures[Gross Profit]`
- Sort descending by Total Revenue

**Format settings:**
- Format → Bars → Revenue bar color: #378ADD, Gross Profit bar color: #1D9E75
- Format → Title → text: `Revenue vs Gross Profit by Category`
- Format → X-axis → Display units: Millions
- Format → Data labels → ON, Display units: Millions

**Add Gross Profit Margin % as tooltip:** Format panel → Tooltip → add `_Finance Measures[Gross Profit Margin %]` as a tooltip field. Now hovering over any bar shows the margin %.

---

### 6.7 Margin Tier Revenue Breakdown

**Visual type:** Donut chart + bar chart side by side  
**Position:** Bottom-right. Width ~350px, Height ~220px.

**Donut:**
- Legend well: `Mart DimProduct[MarginTier]`
- Values well: `_Sales Measures[Total Revenue]`
- Format → Colors: High = #1D9E75, Mid = #BA7517, Low = #E24B4A
- Format → Inner radius: 50% (gives the donut hole)
- Format → Detail labels → display: percentage
- Format → Title → text: `Revenue by Margin Tier`

**Bar chart beside the donut (product count per tier):**
- X-axis: `Mart DimProduct[MarginTier]`
- Y-axis: `_Finance Measures[Active Product Count]` filtered by each tier
  - Simpler: just use COUNT of DimProduct[ProductSk], the slicer on MarginTier will filter it
- Format → Title → text: `Products per Margin Tier`

---

## PART 7 — DRILL-THROUGH PAGES (Hidden)

These pages live behind right-click menus. They are already hidden (you set them to hidden in Part 0.6). Build them now.

---

### 7.1 Page 7: _Product Detail

**Purpose:** Full product profile. Triggered by right-clicking any ProductName in Pages 2, 3, or 6.

**Setup drill-through field:**
- Go to page `_Product Detail`
- In the Filters pane → Drill through → drag `Mart DimProduct[ProductName]` into the "Drill through" well
- This makes this page the target when users right-click a product name anywhere in the report

**Layout:**

**Top section — Product header card:**
- Text box: size 20pt, bold — bind to measure: `_Sales Measures[Top Product Name]` — actually, the drill-through filter context passes in the selected ProductName, so you can use a Card visual with `Mart DimProduct[ProductName]` in it. It will show just the filtered product name.
- Card: `Mart DimProduct[ProductCategory]`, label: "Category"
- Card: `Mart DimProduct[MarginTier]`, label: "Margin Tier"
- Card: `Mart DimProduct[PriceBand]`, label: "Price Band"

**KPI cards:**
- `_Sales Measures[Total Revenue]` — label: "Product Revenue"
- `_Sales Measures[Gross Margin %]` — label: "Gross Margin %"
- `_Sales Measures[Total Units Sold]` — label: "Units Sold"
- `_Inventory Measures[Total On Hand Qty]` — label: "Units On Hand"
- `_Inventory Measures[Days Inventory Outstanding]` — label: "DIO (days)"

**Revenue trend line:**
- X-axis: `Mart DimDate[FiscalYearLabel]` + `Mart DimDate[FiscalMonth]`
- Values: `_Sales Measures[Total Revenue]`
- Title: "Revenue Trend — [Product Name]"

**Revenue by territory bar:**
- Y-axis: `Mart DimTerritory[TerritoryName]`
- X-axis: `_Sales Measures[Total Revenue]`
- Title: "Revenue by Territory"

**Back button:**
- Insert → Buttons → Back
- Label: "← Back"
- Place top-left of page
- This button automatically navigates back to whichever page triggered the drill-through

---

### 7.2 Page 8: _Supplier Detail

**Setup drill-through field:**
- Filters pane → Drill through → drag `Mart DimSupplier[SupplierName]`

**Layout:**

**Supplier info cards:**
- Card: `Mart DimSupplier[SupplierName]`, Font size 20pt
- Card: `Mart DimSupplier[CreditRatingDesc]`, label: "Credit Rating"
- Card: `Mart DimSupplier[PreferredStatus]`, label: "Preferred Supplier"

**KPI cards:**
- `_Supplier Measures[Total Purchase Spend]` — label: "Total Spend"
- `_Supplier Measures[Supplier On-Time %]` — label: "OTP %"
- `_Supplier Measures[Avg Lead Time Days]` — label: "Avg Lead Time"
- `_Supplier Measures[Total Purchase Orders]` — label: "Total POs"
- `_Supplier Measures[Rejection Rate %]` — label: "Rejection Rate"

**Order status bar chart:**
- X-axis: `Mart FactPurchases[StatusDesc]` (calculated column — see Part 4.1)
- Y-axis: `_Supplier Measures[Total Purchase Orders]`
- Colors: Completed = green, Approved = blue, Pending = amber, Rejected = red
- Title: "Purchase Orders by Status"

**Monthly spend trend:**
- X-axis: `Mart DimDate[FiscalYearLabel]` + `Mart DimDate[FiscalMonth]`
- Values: `_Supplier Measures[Monthly Purchase Spend (Trend)]`
- Title: "Monthly Spend Trend"

**Back button:** Insert → Buttons → Back

---

## PART 8 — BOOKMARKS

Three essential bookmarks. Build them after all pages are complete.

**Bookmark 1 — Reset Filters (build on each page):**
- Set all slicers to their default values (clear selections, set date to Last 12 months)
- View → Bookmarks → Add → name: "Reset — [Page Name]"
- Select the Reset button on that page → Format → Action → Bookmark → select the reset bookmark
- Repeat for each page (Pages 2-6 each need their own reset bookmark)

**Bookmark 2 — CY vs PY Toggle (Pages 2 and 6):**
- Set Date slicer to last full fiscal year → Add bookmark: "Prior Year"
- Set Date slicer to current fiscal year → Add bookmark: "Current Year"
- Create two buttons labeled "This Year" and "Prior Year"
- Assign bookmarks to buttons via Format → Action → Bookmark

**Bookmark 3 — Slicer Panel Show/Hide (Pages 2-6):**
- Create a dedicated slicer panel (group your 3-4 slicers in a rectangle shape container)
- View → Bookmarks → Add → name: "Slicers Visible" — make sure slicer panel is visible
- Click the slicer panel background rectangle → right-click → Group (this is in the Selection pane — View → Selection)
- In the Selection pane, toggle the group's eye icon off → Bookmarks → Add → "Slicers Hidden"
- Create a toggle button (chevron icon) → Action → type: Bookmark → assign alternating bookmarks using "Bookmark navigator" component

---

## PART 9 — GLOBAL FORMAT STANDARDS

Apply these to every visual on every page for visual consistency.

**Number formatting:**
- Revenue / Spend: `$#,##0.0,,` — shows as "$5.2M". Set via Format → Callout value / Y-axis → Custom format string
- Percentages: `0.0%` — one decimal
- Units / Counts: `#,##0` — whole number with comma separator
- Lead time / DIO: `#,##0.0 "days"` — one decimal

**Color conventions (apply globally):**
- Revenue bars / positive trend: `#1D9E75` (teal green)
- Cost bars / negative: `#E24B4A` (red)
- Gross Profit / margin: `#D85A30` (coral)
- Time series primary: `#378ADD` (blue)
- Secondary / comparison lines: `#B4B2A9` (gray dashed)
- Warning / amber: `#BA7517`

**Title format (every visual):**
- Turn ON title on every visual
- Font size: 12pt, Bold: ON
- Alignment: Left
- Background: OFF

**Status pill colors (for all status/tier columns):**
- Excellent / Above Target / Champions: background `#EAF3DE`, text `#27500A`
- Good / On Track / Loyal: background `#E1F5EE`, text `#085041`
- Fair / At Risk: background `#FAEEDA`, text `#633806`
- Poor / Below Target / Lost: background `#FCEBEB`, text `#791F1F`

**Tooltip settings:**
- Every visual: Format → Tooltip → Text size: 11pt
- Background: white or auto-theme

---

## PART 10 — BUILD SEQUENCE

Follow this order. Each page validates the previous one.

1. Page 1 (Executive Summary) — builds first, validates all measure tables work. Fast page, only touches FactMonthlyMetrics. If cards show BLANK here, your measures are broken — fix before moving on.

2. Page 6 (Financial Overview) — second, because the waterfall and Pareto charts validate that DimProduct[MarginTier], [ProductCategory], [PriceBand] all exist and are connected. Also validates Finance Measures.

3. Page 2 (Sales Performance) — third. Most complex cross-filtering. Test the treemap → bar chart cross-filter. Test the territory drill-through. This page has the most visuals and most interactions.

4. Page 4 (Procurement) — fourth. Straightforward. Validates DimSupplier and FactPurchases. The LeadTimeBin calculated column may need to be added here.

5. Page 3 (Inventory Intelligence) — fifth. Validates FactInventorySnapshot + the bridge table path to DimWarehouse. The scatter chart setup is the most complex step.

6. Page 5 (Customer Analytics) — sixth. Most DAX-dependent. The RFMSegment calculated column and TenureBand calculated column must be created before this page works. Build these calculated columns first, then build the visuals.

7. Pages 7 and 8 (drill-through) — after all main pages pass validation.

8. Bookmarks — very last step, after all pages are confirmed working.

---

## PART 11 — VALIDATION CHECKLIST

Run through these after building each page before moving to the next.

**Page 1:**
- [ ] 6 KPI cards all show non-BLANK values
- [ ] Trend line shows at least 6 monthly data points
- [ ] KPI table shows exactly 6 rows (one per metric)
- [ ] Clicking any visual does NOT change anything else (interactions = None)

**Page 2:**
- [ ] Revenue card changes when territory slicer is applied
- [ ] Clicking a treemap tile filters the Top 10 products bar chart
- [ ] YoY % card turns red when selecting a period with lower revenue than prior year
- [ ] Reset button clears all slicers

**Page 3:**
- [ ] Stockout Risk Count changes when Category slicer is applied
- [ ] Scatter chart shows individual product dots (not one aggregated dot)
- [ ] Warehouse slicer filters the table (confirms bridge relationship is bidirectional)
- [ ] DIO bar chart is sorted descending (slowest-moving first)

**Page 4:**
- [ ] OTP % card matches the monthly trend line value for the most recent month
- [ ] LeadTimeBin column exists and shows 5 bins in the distribution chart
- [ ] Clicking a supplier name in the scorecard table triggers the drill-through correctly
- [ ] The spend donut segments add up to 100%

**Page 5:**
- [ ] RFM segment bar shows 4 segments (Champions, Loyal, At Risk, Lost)
- [ ] Cohort matrix shows tenure bands in correct order (0-6 months → 24+ months)
- [ ] Customer type slicer (Person vs Store) changes all visuals on the page

**Page 6:**
- [ ] Waterfall chart shows the correct categories with colored bars
- [ ] Pareto line rises from left to right reaching ~100% on the right
- [ ] MarginTier slicer (High/Mid/Low tiles) filters all visuals
- [ ] Gross Profit YoY card shows conditional color (green/red)

**All pages:**
- [ ] Reset button works on every page
- [ ] All card values use correct number formatting (no raw decimals like 0.4271)
- [ ] No visual titles are blank
- [ ] Drill-through pages open with Back button visible

---

*End of Implementation Guide*  
*Document version: 1.0 — June 2026*  
*Reference: Power BI Development Reference Document v2.0, Mart Layer Reference v1.0, Power BI Relationship Reference v1.0*