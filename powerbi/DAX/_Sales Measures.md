```dax
-- ======================================================================================
-- TITLE:       _Sales Measures – Production Suite
-- PROJECT:     Enterprise Retail Operations Analytics Platform
-- AUTHOR:      Abdallah A Khames
-- VERSION:     1.0
-- DATE:        June 2026
-- DESCRIPTION: Complete sales KPI library. Execute once, then click "Update model".
-- DEPENDS ON:  Mart FactSales, Mart DimProduct, Mart DimCustomer, Mart DimPromotion
-- ======================================================================================

DEFINE

-- ======================================================================================
-- SECTION 1: CORE FINANCIAL METRICS
-- Purpose: Base revenue, cost, and margin calculations used by all other measures
-- ======================================================================================

MEASURE '_Sales Measures'[Total Revenue] = 
    -- Sum of line totals after discounts. The single source of truth for top-line sales.
    SUM( 'Mart FactSales'[LineTotal] )

MEASURE '_Sales Measures'[Total Cost] = 
    -- Total cost of goods sold at time of sale (standard cost × quantity)
    SUM( 'Mart FactSales'[CostTotal] )

MEASURE '_Sales Measures'[Gross Margin $] = 
    -- Gross profit dollars: Revenue - COGS. Pre-computed in fact table for performance.
    SUM( 'Mart FactSales'[GrossMargin] )

MEASURE '_Sales Measures'[Gross Margin %] = 
    -- Gross margin as percentage of revenue. Protected against division by zero.
    DIVIDE( [Gross Margin $], [Total Revenue], 0 )

-- ======================================================================================
-- SECTION 2: ORDER VOLUME METRICS
-- Purpose: Count of orders, units, and associated averages
-- ======================================================================================

MEASURE '_Sales Measures'[Total Orders] = 
    -- Distinct sales order headers. One order may contain multiple line items.
    DISTINCTCOUNT( 'Mart FactSales'[SalesOrderId] )

MEASURE '_Sales Measures'[Total Units Sold] = 
    -- Sum of quantities across all order line items.
    SUM( 'Mart FactSales'[OrderQty] )

MEASURE '_Sales Measures'[Average Order Value] = 
    -- Average revenue per order. Key metric for customer spending behavior.
    DIVIDE( [Total Revenue], [Total Orders], 0 )

MEASURE '_Sales Measures'[Average Selling Price] = 
    -- Average price per unit sold. Tracks pricing strategy effectiveness.
    DIVIDE( [Total Revenue], [Total Units Sold], 0 )

MEASURE '_Sales Measures'[Avg Items per Order] = 
    -- Average basket size in units. Helps identify bulk vs. single-item purchases.
    DIVIDE( [Total Units Sold], [Total Orders], 0 )

-- ======================================================================================
-- SECTION 3: MARGIN PER UNIT / PER ORDER
-- Purpose: Granular profitability metrics for operational analysis
-- ======================================================================================

MEASURE '_Sales Measures'[Gross Margin per Order] = 
    -- Average gross profit dollars per order. Helps identify high-value order segments.
    DIVIDE( [Gross Margin $], [Total Orders], 0 )

MEASURE '_Sales Measures'[Gross Margin per Unit] = 
    -- Average gross profit per unit sold. Useful for product-level profitability analysis.
    DIVIDE( [Gross Margin $], [Total Units Sold], 0 )

-- ======================================================================================
-- SECTION 4: DISCOUNT & PROMOTION ANALYSIS
-- Purpose: Quantify the financial impact of discounts and promotions
-- ======================================================================================

MEASURE '_Sales Measures'[Discount Impact] = 
    -- Total discount dollars given to customers (quantity × unit discount amount).
    -- Uses SUMX for row-level accuracy (prevents sum-of-products errors).
    SUMX( 'Mart FactSales', 'Mart FactSales'[OrderQty] * 'Mart FactSales'[UnitPriceDiscount] )

MEASURE '_Sales Measures'[Discount Rate %] = 
    -- Discount dollars as percentage of total revenue. Tracks pricing erosion.
    DIVIDE( [Discount Impact], [Total Revenue], 0 )

MEASURE '_Sales Measures'[Promoted Sales Revenue] = 
    -- Revenue from orders that had any promotion applied (PromotionId is not blank).
    CALCULATE( [Total Revenue], NOT ISBLANK( 'Mart FactSales'[PromotionId] ) )

MEASURE '_Sales Measures'[Non-Promoted Sales Revenue] = 
    -- Revenue from orders with no promotion (PromotionId is blank).
    CALCULATE( [Total Revenue], ISBLANK( 'Mart FactSales'[PromotionId] ) )

MEASURE '_Sales Measures'[Promotion Attach Rate %] = 
    -- Percentage of total revenue that came from promoted orders.
    DIVIDE( [Promoted Sales Revenue], [Total Revenue], 0 )

MEASURE '_Sales Measures'[Promoted Margin %] = 
    -- Gross margin percentage specifically for promoted orders.
    -- Compares to Non-Promoted Margin % to evaluate discount effectiveness.
    DIVIDE(
        CALCULATE( [Gross Margin $], NOT ISBLANK( 'Mart FactSales'[PromotionId] ) ),
        [Promoted Sales Revenue],
        0
    )

MEASURE '_Sales Measures'[Non-Promoted Margin %] = 
    -- Gross margin percentage for non-promoted orders (full-price sales).
    DIVIDE(
        CALCULATE( [Gross Margin $], ISBLANK( 'Mart FactSales'[PromotionId] ) ),
        [Non-Promoted Sales Revenue],
        0
    )

MEASURE '_Sales Measures'[Promo Margin Impact Pts] = 
    -- Margin lift (positive) or drag (negative) from promotions in percentage points.
    -- Positive = Promoted orders have higher margin than non-promoted.
    -- Negative = Promotions are eroding margin (typical for discounts).
    [Promoted Margin %] - [Non-Promoted Margin %]

-- ======================================================================================
-- SECTION 5: CUSTOMER & PRODUCT EFFICIENCY
-- Purpose: Per-customer and per-product metrics for segmentation and benchmarking
-- ======================================================================================

MEASURE '_Sales Measures'[Total Customers] = 
    -- Distinct customers who have made at least one purchase.
    DISTINCTCOUNT( 'Mart FactSales'[CustomerSk] )

MEASURE '_Sales Measures'[Revenue per Customer] = 
    -- Average revenue generated per customer. Used for customer lifetime value estimation.
    DIVIDE( [Total Revenue], [Total Customers], 0 )

MEASURE '_Sales Measures'[Orders per Customer] = 
    -- Average purchase frequency per customer. Key retention metric.
    DIVIDE( [Total Orders], [Total Customers], 0 )

MEASURE '_Sales Measures'[Revenue per Product] = 
    -- Average revenue per product sold. Helps identify SKU efficiency.
    DIVIDE( [Total Revenue], DISTINCTCOUNT( 'Mart FactSales'[ProductSk] ), 0 )

-- ======================================================================================
-- SECTION 6: TOP / BOTTOM PRODUCT INSIGHTS
-- Purpose: At-a-glance identification of best and worst performers (for KPI cards)
-- ======================================================================================

MEASURE '_Sales Measures'[Top 10 Products Revenue] = 
    -- Total revenue contributed by the top 10 products by revenue.
    -- Used to show concentration risk in executive dashboards.
    CALCULATE(
        [Total Revenue],
        TOPN( 10, ALL( 'Mart DimProduct'[ProductName] ), [Total Revenue] )
    )

MEASURE '_Sales Measures'[Bottom 10 Products Revenue] = 
    -- Total revenue from the lowest 10 products by revenue.
    -- Used to identify candidates for phase-out or discounting.
    CALCULATE(
        [Total Revenue],
        TOPN( 10, ALL( 'Mart DimProduct'[ProductName] ), [Total Revenue], ASC )
    )

MEASURE '_Sales Measures'[Top Product Name] = 
    -- Dynamic text field showing the highest-revenue product name.
    -- For use in KPI cards with conditional formatting.
    VAR TopProduct = TOPN( 1, ALL( 'Mart DimProduct'[ProductName] ), [Total Revenue] )
    RETURN CONCATENATEX( TopProduct, [ProductName], ", " )

MEASURE '_Sales Measures'[Top Product Revenue] = 
    -- Revenue value of the highest-revenue product.
    MAXX( TOPN( 1, ALL( 'Mart DimProduct'[ProductName] ), [Total Revenue] ), [Total Revenue] )

-- ======================================================================================
-- SECTION 7: DATA QUALITY DIAGNOSTICS (HIDDEN IN PRODUCTION)
-- Purpose: Internal validation. Hide these from end users via "Hide in report view".
-- Naming convention: leading underscore indicates diagnostic/hidden measure.
-- ======================================================================================

MEASURE '_Sales Measures'[_DQ_NullCustomerCount] = 
    -- Count of sales records with missing customer key. Should be zero.
    COUNTROWS( FILTER( 'Mart FactSales', ISBLANK( 'Mart FactSales'[CustomerSk] ) ) )

MEASURE '_Sales Measures'[_DQ_NullProductCount] = 
    -- Count of sales records with missing product key. Should be zero.
    COUNTROWS( FILTER( 'Mart FactSales', ISBLANK( 'Mart FactSales'[ProductSk] ) ) )

MEASURE '_Sales Measures'[_DQ_NegativeRevenueCount] = 
    -- Count of line items with negative LineTotal (data anomaly). Investigate if >0.
    COUNTROWS( FILTER( 'Mart FactSales', 'Mart FactSales'[LineTotal] < 0 ) )

MEASURE '_Sales Measures'[_DQ_ZeroPriceCount] = 
    -- Count of line items sold at zero unit price. May indicate giveaway or data error.
    COUNTROWS( FILTER( 'Mart FactSales', 'Mart FactSales'[UnitPrice] <= 0 ) )

MEASURE '_Sales Measures'[_DQ_ActivePromotionCount] = 
    -- Number of distinct promotion IDs used in sales (excluding NULL).
    -- Quick check: if this is 0 but promotions exist in DimPromotion, investigate.
    DISTINCTCOUNT( 'Mart FactSales'[PromotionId] ) - 1

-- ======================================================================================
-- EXECUTION ANCHOR (REQUIRED FOR DAX QUERY VIEW)
-- ======================================================================================
EVALUATE
ROW(
    "Status", "SUCCESS",
    "Measures Created", "All _Sales Measures deployed",
    "Timestamp", NOW(),
    "Action Required", "Click 'Update model with changes' to persist"
)
```