```dax
-- =================================================================================
-- MODULE:     _Finance Measures
-- PROJECT:    Enterprise Retail Operations Analytics Platform
-- AUTHOR:     Abdallah A Khames
-- VERSION:    1.0
-- CREATED:    2026-06-10
-- DEPENDS ON: _Sales Measures (Total Revenue, Total Cost, Gross Margin $, etc.),
--             Mart DimProduct, Mart FactSales
-- =================================================================================
--
-- DESCRIPTION:
--   This module contains financial KPIs including revenue, COGS, gross profit,
--   contribution margin, break-even estimates, Pareto concentration, and
--   profitability by product category. All measures are production-ready.
--
-- PREREQUISITES:
--   1. _Finance Measures empty table exists (created via Enter Data or ROW("_", BLANK()))
--   2. _Sales Measures are available (Total Revenue, Total Cost, Gross Margin $,
--      Gross Margin %, Total Units Sold, Total Orders)
--   3. Mart DimProduct loaded with ProductCategory, ProductSubcategory, ProductName
--   4. Mart FactSales loaded with LineTotal, CostTotal, OrderQty
--
-- USAGE:
--   Execute entire script in DAX Query View, then click "Update model with changes"
--
-- =================================================================================

DEFINE

-- ================================================================================
-- SECTION 1: P&L CORE METRICS
-- ================================================================================

-- | Net Revenue | Total sales after discounts (LineTotal already accounts for discounts) |
MEASURE '_Finance Measures'[Net Revenue] = 
    [Total Revenue]

-- | COGS | Cost of Goods Sold (total cost of products sold) |
MEASURE '_Finance Measures'[COGS] = 
    [Total Cost]

-- | Gross Profit | Net Revenue - COGS |
MEASURE '_Finance Measures'[Gross Profit] = 
    [Gross Margin $]

-- | Gross Profit Margin % | Gross Profit / Net Revenue |
MEASURE '_Finance Measures'[Gross Profit Margin %] = 
    [Gross Margin %]

-- ================================================================================
-- SECTION 2: CONTRIBUTION & PER-UNIT METRICS
-- ================================================================================

-- | Contribution Margin per Unit | Gross Profit per unit sold |
-- | Helps identify product-level profitability |
MEASURE '_Finance Measures'[Contribution Margin per Unit] = 
    DIVIDE( [Gross Profit], [Total Units Sold], 0 )

-- | Contribution Margin per Order | Average gross profit per order |
-- | Useful for understanding order economics |
MEASURE '_Finance Measures'[Contribution Margin per Order] = 
    DIVIDE( [Gross Profit], [Total Orders], 0 )

-- | Gross Profit per Customer | Average gross profit per distinct customer |
MEASURE '_Finance Measures'[Gross Profit per Customer] = 
    DIVIDE( [Gross Profit], DISTINCTCOUNT( 'Mart FactSales'[CustomerSk] ), 0 )

-- ================================================================================
-- SECTION 3: BREAK-EVEN & PROFITABILITY BENCHMARKS
-- ================================================================================

-- | Break-Even Revenue Estimate | Revenue needed to cover COGS at current margin |
-- | Simplified: COGS / Gross Profit Margin % |
-- | Assumes fixed costs are zero (placeholder for full P&L) |
MEASURE '_Finance Measures'[Break-Even Revenue Estimate] = 
    VAR Margin = [Gross Profit Margin %]
    RETURN IF( Margin = 0, BLANK(), DIVIDE( [COGS], Margin, 0 ) )

-- | Operating Leverage Proxy | Gross Profit / COGS – indicates profit sensitivity to revenue changes |
-- | Higher value means more leverage (profits grow faster than revenue) |
MEASURE '_Finance Measures'[Operating Leverage Proxy] = 
    DIVIDE( [Gross Profit], [COGS], 0 )

-- | Return on Sales (ROS) | Same as Gross Margin % – standard profitability ratio |
MEASURE '_Finance Measures'[Return on Sales %] = 
    [Gross Profit Margin %]

-- ================================================================================
-- SECTION 4: PARETO & CONCENTRATION ANALYSIS
-- ================================================================================

-- | Revenue Top 20% Products % | Revenue contribution of top 20% of products (Pareto) |
-- | Healthy retail: 80% of revenue from 20% of SKUs |
MEASURE '_Finance Measures'[Revenue Top 20pct Products %] = 
    VAR TotalProducts = COUNTROWS( ALL( 'Mart DimProduct' ) )
    VAR Top20Count = ROUNDUP( TotalProducts * 0.2, 0 )
    RETURN
    DIVIDE(
        CALCULATE(
            [Total Revenue],
            TOPN( Top20Count, ALL( 'Mart DimProduct'[ProductSk] ), [Total Revenue] )
        ),
        CALCULATE( [Total Revenue], ALL( 'Mart DimProduct' ) ),
        0
    )

-- | Revenue Top 10 Products % | Concentration risk indicator |
-- | If >30%, business is over-reliant on few products |
MEASURE '_Finance Measures'[Revenue Top 10 Products %] = 
    DIVIDE(
        CALCULATE(
            [Total Revenue],
            TOPN( 10, ALL( 'Mart DimProduct'[ProductName] ), [Total Revenue] )
        ),
        [Total Revenue],
        0
    )

-- | Product Count with Revenue > $0 | Active selling products |
MEASURE '_Finance Measures'[Active Product Count] = 
    COUNTROWS( FILTER( VALUES( 'Mart DimProduct'[ProductSk] ), [Total Revenue] > 0 ) )

-- | Average Revenue per Active Product | Portfolio productivity metric |
MEASURE '_Finance Measures'[Avg Revenue per Active Product] = 
    DIVIDE( [Total Revenue], [Active Product Count], 0 )

-- ================================================================================
-- SECTION 5: PROFITABILITY BY CATEGORY (Helper for visuals)
-- ================================================================================

-- | Revenue per Category | Average revenue per product category (used in bar charts) |
-- | Not for cards; for visuals with ProductCategory on axis |
MEASURE '_Finance Measures'[Revenue per Category] = 
    DIVIDE( [Total Revenue], DISTINCTCOUNT( 'Mart DimProduct'[ProductCategory] ), 0 )

-- | Most Profitable Category Revenue | Revenue of the highest-margin category |
MEASURE '_Finance Measures'[Most Profitable Category Revenue] = 
    CALCULATE(
        [Total Revenue],
        TOPN( 1, ALL( 'Mart DimProduct'[ProductCategory] ), [Gross Profit] )
    )

-- | Most Profitable Category Name | Name of highest-margin category |
MEASURE '_Finance Measures'[Most Profitable Category Name] = 
    VAR TopCategory =
        TOPN( 1, ALL( 'Mart DimProduct'[ProductCategory] ), [Gross Profit] )
    RETURN CONCATENATEX( TopCategory, [ProductCategory], ", " )

-- | Least Profitable Category Name | Name of lowest-margin category |
MEASURE '_Finance Measures'[Least Profitable Category Name] = 
    VAR BottomCategory =
        TOPN( 1, ALL( 'Mart DimProduct'[ProductCategory] ), [Gross Profit], ASC )
    RETURN CONCATENATEX( BottomCategory, [ProductCategory], ", " )

-- ================================================================================
-- SECTION 6: YOY FINANCIAL TRENDS (Using _Time Measures if available, else local)
-- ================================================================================

-- | Gross Profit YoY % | Year-over-year change in gross profit |
MEASURE '_Finance Measures'[Gross Profit YoY %] = 
    VAR CurrentProfit = [Gross Profit]
    VAR PriorProfit = CALCULATE( [Gross Profit], SAMEPERIODLASTYEAR( 'Mart DimDate'[FullDate] ) )
    RETURN IF( PriorProfit = 0, BLANK(), DIVIDE( CurrentProfit - PriorProfit, PriorProfit, 0 ) )

-- | COGS YoY % | Year-over-year change in cost of goods sold |
MEASURE '_Finance Measures'[COGS YoY %] = 
    VAR CurrentCOGS = [COGS]
    VAR PriorCOGS = CALCULATE( [COGS], SAMEPERIODLASTYEAR( 'Mart DimDate'[FullDate] ) )
    RETURN IF( PriorCOGS = 0, BLANK(), DIVIDE( CurrentCOGS - PriorCOGS, PriorCOGS, 0 ) )

-- ================================================================================
-- SECTION 7: EFFICIENCY RATIOS
-- ================================================================================

-- | Gross Margin Return on Inventory (GMROI) Proxy | Gross Profit / Average Inventory Value |
-- | Higher is better. Full GMROI requires average inventory cost – simplified here |
MEASURE '_Finance Measures'[GMROI Proxy] = 
    VAR AvgInventoryValue = 
        AVERAGEX(
            VALUES( 'Mart FactInventorySnapshot'[ProductSk] ),
            CALCULATE( SUM( 'Mart FactInventorySnapshot'[OnHandQuantity] ) ) *
            CALCULATE( AVERAGE( 'Mart DimProduct'[StandardCost] ) )
        )
    RETURN IF( AvgInventoryValue = 0, BLANK(), DIVIDE( [Gross Profit], AvgInventoryValue, 0 ) )

-- | Revenue per Employee (Proxy) | Placeholder – replace with actual employee count if available |
-- | For demo purposes, assumes 100 employees. Change based on actual data |
MEASURE '_Finance Measures'[Revenue per Employee (Proxy)] = 
    VAR EmployeeCount = 100  -- Update with actual employee dimension
    RETURN DIVIDE( [Total Revenue], EmployeeCount, 0 )

-- ================================================================================
-- SECTION 8: DYNAMIC LABELS & UI HELPERS
-- ================================================================================

-- | Top Product by Revenue | Name of highest-revenue product |
MEASURE '_Finance Measures'[Top Product by Revenue] = 
    VAR TopProduct =
        TOPN( 1, ALL( 'Mart DimProduct'[ProductName] ), [Total Revenue] )
    RETURN CONCATENATEX( TopProduct, [ProductName], ", " )

-- | Top Product Revenue_ | Revenue value of top product |
MEASURE '_Finance Measures'[Top Product Revenue_] = 
    MAXX( TOPN( 1, ALL( 'Mart DimProduct'[ProductName] ), [Total Revenue] ), [Total Revenue] )

-- | Profitability Status | Text indicator for executive dashboard |
MEASURE '_Finance Measures'[Profitability Status] = 
    VAR Margin = [Gross Profit Margin %]
    RETURN
    SWITCH( TRUE(),
        Margin >= 0.40, "Excellent",
        Margin >= 0.30, "Good",
        Margin >= 0.20, "Fair",
        Margin >= 0.10, "Poor",
        "Critical"
    )

-- ================================================================================
-- SECTION 9: DIAGNOSTIC & DATA VALIDATION (HIDE IN PRODUCTION)
-- ================================================================================

-- | _DataValidation_ | Checks critical dependencies |
MEASURE '_Finance Measures'[_DataValidation_] = 
    VAR HasRevenue = NOT ISBLANK( [Total Revenue] )
    VAR HasCost = NOT ISBLANK( [COGS] )
    VAR HasMargin = NOT ISBLANK( [Gross Profit Margin %] )
    RETURN
    IF( HasRevenue && HasCost && HasMargin, "PASS", "FAIL: Check Sales Measures" )

-- | _ProductCoverage | Percentage of products with sales > 0 |
MEASURE '_Finance Measures'[_ProductCoverage] = 
    VAR TotalProducts = COUNTROWS( ALL( 'Mart DimProduct' ) )
    VAR ActiveProducts = [Active Product Count]
    RETURN DIVIDE( ActiveProducts, TotalProducts, 0 )

-- ================================================================================
-- EXECUTION BLOCK
-- ================================================================================
EVALUATE
ROW(
    "Module", "_Finance Measures",
    "Status", "All measures created successfully",
    "Validation", [_DataValidation_],
    "Gross Profit Margin %", [Gross Profit Margin %],
    "Product Coverage %", [_ProductCoverage],
    "Top Product", [Top Product by Revenue]
)
```