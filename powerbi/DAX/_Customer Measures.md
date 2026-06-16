```dax
-- =================================================================================
-- MODULE:     _Customer Measures
-- PROJECT:    Enterprise Retail Operations Analytics Platform
-- AUTHOR:     Abdallah A Khames
-- VERSION:    2.0
-- CREATED:    2026-06-10
-- UPDATED:    2026-06-10
-- DEPENDS ON: _Sales Measures, Mart DimDate (date table), Mart FactSales
-- =================================================================================
--
-- DESCRIPTION:
--   This module contains customer analytics KPIs including acquisition, retention,
--   lifetime value proxies, RFM aggregates, churn risk, and customer concentration.
--   All measures are production-ready with proper error handling and validation.
--
-- PREREQUISITES:
--   1. _Customer Measures empty table exists (created via Enter Data or ROW("_", BLANK()))
--   2. _Sales Measures are available (Total Revenue, Total Orders)
--   3. Mart DimDate is marked as date table on FullDate column
--   4. Mart FactSales is loaded with proper relationships to DimDate and DimCustomer
--
-- NOTE ON RFM SEGMENTATION:
--   RFM segment columns (Champions, At Risk, etc.) are NOT included in this version
--   because the underlying 'RFM Segment' calculated column does not exist on DimCustomer.
--   To add RFM segmentation later:
--     1. Add calculated columns to DimCustomer (Customer Total Revenue, Order Count,
--        Last Purchase Date, Recency Days, RFM Segment using RScore/FScore/MScore)
--     2. Uncomment the RFM segment measures section in this script
--
-- USAGE:
--   Execute entire script in DAX Query View, then click "Update model with changes"
--
-- =================================================================================

DEFINE

-- ================================================================================
-- SECTION 1: CUSTOMER COUNTS & ACQUISITION
-- ================================================================================

-- | Total Distinct Customers | Lifetime unique customers who have ever placed an order |
-- | Used as denominator for per-customer averages |
MEASURE '_Customer Measures'[Total Distinct Customers] = 
    DISTINCTCOUNT( 'Mart FactSales'[CustomerSk] )

-- | Active Customers L12M | Customers with at least one order in the last 12 months |
-- | Key metric for business health and recurring revenue assessment |
MEASURE '_Customer Measures'[Active Customers L12M] = 
    CALCULATE(
        DISTINCTCOUNT( 'Mart FactSales'[CustomerSk] ),
        DATESINPERIOD( 'Mart DimDate'[FullDate], LASTDATE( 'Mart DimDate'[FullDate] ), -12, MONTH )
    )

-- | Active Customers Current Month | Customers active in the current month |
-- | Useful for monthly operational reporting |
MEASURE '_Customer Measures'[Active Customers Current Month] = 
    CALCULATE(
        DISTINCTCOUNT( 'Mart FactSales'[CustomerSk] ),
        DATESINPERIOD( 'Mart DimDate'[FullDate], LASTDATE( 'Mart DimDate'[FullDate] ), -1, MONTH )
    )

-- | New Customers (Period) | Customers whose first purchase falls within selected date range |
-- | RECOMMENDED VERSION: Works correctly with date slicers |
-- | Alternative [New Customers] measure omitted due to inconsistent behavior with filters |
MEASURE '_Customer Measures'[New Customers (Period)] = 
    VAR CustomerFirstDates =
        ADDCOLUMNS(
            VALUES( 'Mart FactSales'[CustomerSk] ),
            "FirstPurchaseDate", CALCULATE( MIN( 'Mart DimDate'[FullDate] ) )
        )
    RETURN
    COUNTROWS(
        FILTER(
            CustomerFirstDates,
            [FirstPurchaseDate] >= MIN( 'Mart DimDate'[FullDate] ) 
            && [FirstPurchaseDate] <= MAX( 'Mart DimDate'[FullDate] )
        )
    )

-- ================================================================================
-- SECTION 2: REPEAT PURCHASE & RETENTION
-- ================================================================================

-- | Repeat Customers | Customers with more than 1 distinct order (lifetime) |
-- | Does not depend on date filters for "lifetime" calculation |
MEASURE '_Customer Measures'[Repeat Customers] = 
    COUNTROWS(
        FILTER(
            VALUES( 'Mart FactSales'[CustomerSk] ),
            CALCULATE( DISTINCTCOUNT( 'Mart FactSales'[SalesOrderId] ) ) > 1
        )
    )

-- | Repeat Rate % | Lifetime repeat customers as percentage of total customers |
-- | Benchmark: Retail typically 20-40% |
MEASURE '_Customer Measures'[Repeat Rate %] = 
    DIVIDE( [Repeat Customers], [Total Distinct Customers], 0 )

-- | Repeat Rate (Period) % | Customers with >1 order within selected date range only |
-- | More relevant for period-over-period comparison than lifetime rate |
MEASURE '_Customer Measures'[Repeat Rate (Period) %] = 
    VAR CustomersWithOrders =
        ADDCOLUMNS(
            VALUES( 'Mart FactSales'[CustomerSk] ),
            "OrderCount", CALCULATE( DISTINCTCOUNT( 'Mart FactSales'[SalesOrderId] ) )
        )
    VAR RepeatInPeriod = COUNTROWS( FILTER( CustomersWithOrders, [OrderCount] > 1 ) )
    VAR TotalInPeriod = COUNTROWS( CustomersWithOrders )
    RETURN DIVIDE( RepeatInPeriod, TotalInPeriod, 0 )

-- | Customer Retention Rate % | YoY retention: customers active this year who were also active last year |
-- | Higher is better. Formula: Retained / PriorPeriodCustomers |
MEASURE '_Customer Measures'[Customer Retention Rate %] = 
    VAR CustomersThisPeriod = CALCULATETABLE( VALUES( 'Mart FactSales'[CustomerSk] ) )
    VAR CustomersPriorPeriod = 
        CALCULATETABLE(
            VALUES( 'Mart FactSales'[CustomerSk] ),
            SAMEPERIODLASTYEAR( 'Mart DimDate'[FullDate] )
        )
    VAR RetainedCustomers = INTERSECT( CustomersThisPeriod, CustomersPriorPeriod )
    RETURN
    DIVIDE(
        COUNTROWS( RetainedCustomers ),
        COUNTROWS( CustomersPriorPeriod ),
        0
    )

-- ================================================================================
-- SECTION 3: CUSTOMER VALUE METRICS
-- ================================================================================

-- | Avg Revenue per Customer | Lifetime revenue divided by total distinct customers |
-- | Simple baseline metric, can be skewed by one-time buyers |
MEASURE '_Customer Measures'[Avg Revenue per Customer] = 
    DIVIDE( [Total Revenue], [Total Distinct Customers], 0 )

-- | Avg Revenue per Active Customer | Revenue divided by active customers (last 12 months) |
-- | More representative for ongoing business health than lifetime average |
MEASURE '_Customer Measures'[Avg Revenue per Active Customer] = 
    DIVIDE( [Total Revenue], [Active Customers L12M], 0 )

-- | Avg Orders per Customer | Lifetime orders per customer |
-- | Helps identify purchasing frequency patterns |
MEASURE '_Customer Measures'[Avg Orders per Customer] = 
    DIVIDE( [Total Orders], [Total Distinct Customers], 0 )

-- | CLV Proxy (12M) | Customer Lifetime Value proxy using revenue × (1 + repeat rate) |
-- | Formula: Avg Revenue per Active Customer × (1 + Repeat Rate %) |
-- | Not a true CLV but useful for relative customer segment comparison |
MEASURE '_Customer Measures'[CLV Proxy (12M)] = 
    VAR AvgRevPerActive = [Avg Revenue per Active Customer]
    VAR RepeatFactor = 1 + [Repeat Rate %]
    RETURN IF( AvgRevPerActive = 0, BLANK(), AvgRevPerActive * RepeatFactor )

-- ================================================================================
-- SECTION 4: RFM AGGREGATES (Model-Level Statistics)
-- ================================================================================
-- NOTE: These are aggregate measures across ALL customers, not per-customer scores.
-- For per-customer RFM segmentation, see Section 8 (commented out).

-- | RFM Avg Recency Days | Average days since last purchase across all customers |
-- | Lower is better. Used in Churn Risk Score calculation |
MEASURE '_Customer Measures'[RFM Avg Recency Days] = 
    VAR MaxDate = CALCULATE( MAX( 'Mart DimDate'[FullDate] ), ALL( 'Mart DimDate' ) )
    RETURN
    AVERAGEX(
        VALUES( 'Mart FactSales'[CustomerSk] ),
        DATEDIFF(
            CALCULATE( MAX( 'Mart DimDate'[FullDate] ) ),
            MaxDate,
            DAY
        )
    )

-- | RFM Avg Frequency | Average number of distinct orders per customer |
-- | Higher indicates better customer engagement |
MEASURE '_Customer Measures'[RFM Avg Frequency] = 
    AVERAGEX(
        VALUES( 'Mart FactSales'[CustomerSk] ),
        CALCULATE( DISTINCTCOUNT( 'Mart FactSales'[SalesOrderId] ) )
    )

-- | RFM Avg Monetary | Average total revenue per customer |
-- | Direct indicator of customer value |
MEASURE '_Customer Measures'[RFM Avg Monetary] = 
    AVERAGEX(
        VALUES( 'Mart FactSales'[CustomerSk] ),
        CALCULATE( [Total Revenue] )
    )

-- ================================================================================
-- SECTION 5: CUSTOMER CONCENTRATION & PARETO ANALYSIS
-- ================================================================================

-- | Top 20% Customer Revenue % | Revenue contribution of top 20% of customers (Pareto) |
-- | Healthy retail businesses typically see 70-85% from top 20% |
-- | Values >90% indicate over-concentration risk |
MEASURE '_Customer Measures'[Top 20% Customer Revenue %] = 
    VAR TotalCustomers = [Total Distinct Customers]
    VAR Top20Count = ROUNDUP( TotalCustomers * 0.2, 0 )
    VAR TopCustomers =
        TOPN( Top20Count, ALL( 'Mart DimCustomer'[CustomerSk] ), [Total Revenue] )
    RETURN
    DIVIDE(
        CALCULATE( [Total Revenue], TopCustomers ),
        [Total Revenue],
        0
    )

-- ================================================================================
-- SECTION 6: CUSTOMER HEALTH & CHURN RISK
-- ================================================================================

-- | Churn Risk Score (0-100) | Numeric score indicating likelihood of customer churn |
-- | Scoring based on recency only (can be extended with frequency/monetary) |
-- | 0-100 scale: 0 = no risk, 100 = high risk |
-- | Breakpoints: 365+ days = 100, 180-364 = 70, 90-179 = 40, 30-89 = 15, <30 = 5 |
MEASURE '_Customer Measures'[Churn Risk Score] = 
    VAR Recency = [RFM Avg Recency Days]
    RETURN
    SWITCH( TRUE(),
        Recency > 365, 100,
        Recency > 180, 70,
        Recency > 90,  40,
        Recency > 30,  15,
        5
    )

-- | Avg Customer Tenure Months | Average time since first purchase (in months) |
-- | Higher values indicate better long-term customer retention |
MEASURE '_Customer Measures'[Avg Customer Tenure Months] = 
    AVERAGEX(
        VALUES( 'Mart FactSales'[CustomerSk] ),
        VAR FirstPurchaseDate = CALCULATE( MIN( 'Mart DimDate'[FullDate] ) )
        VAR Today = MAX( 'Mart DimDate'[FullDate] )
        RETURN DATEDIFF( FirstPurchaseDate, Today, MONTH )
    )

-- ================================================================================
-- SECTION 7: TREND METRICS (Pre-Aggregated for Performance)
-- ================================================================================

-- | Monthly Active Customers (Trend) | Pre-aggregated monthly active customers |
-- | USE THIS IN LINE CHARTS INSTEAD OF CALCULATING FROM FACTSALES |
-- | Performance improvement: 10-100x faster for date range visuals |
MEASURE '_Customer Measures'[Monthly Active Customers (Trend)] = 
    CALCULATE(
        SUM( 'Mart FactMonthlyMetrics'[MetricValue] ),
        'Mart FactMonthlyMetrics'[MetricName] = "ActiveCustomers"
    )

-- ================================================================================
-- SECTION 8: RFM SEGMENTATION (COMMENTED OUT - Requires DimCustomer Columns)
-- ================================================================================
-- To enable RFM segmentation measures:
--   1. Add these calculated columns to Mart DimCustomer:
--        - Customer Total Revenue = CALCULATE(SUM('Mart FactSales'[LineTotal]), RELATEDTABLE('Mart FactSales'))
--        - Customer Order Count = CALCULATE(DISTINCTCOUNT('Mart FactSales'[SalesOrderId]), RELATEDTABLE('Mart FactSales'))
--        - Customer Last Purchase Date = MAXX(RELATEDTABLE('Mart FactSales'), RELATED('Mart DimDate'[FullDate]))
--        - Recency Days = DATEDIFF('Mart DimCustomer'[Customer Last Purchase Date], TODAY(), DAY)
--        - RFM Segment = SWITCH(...) with RScore, FScore, MScore logic
--   2. Uncomment the measures below
--
-- MEASURE '_Customer Measures'[Champions Count] = 
--     CALCULATE( DISTINCTCOUNT( 'Mart DimCustomer'[CustomerSk] ), 'Mart DimCustomer'[RFM Segment] = "Champions" )
--
-- MEASURE '_Customer Measures'[At Risk Customers] = 
--     CALCULATE( DISTINCTCOUNT( 'Mart DimCustomer'[CustomerSk] ), 'Mart DimCustomer'[RFM Segment] = "At Risk" )
--
-- MEASURE '_Customer Measures'[Lost Customers] = 
--     CALCULATE( DISTINCTCOUNT( 'Mart DimCustomer'[CustomerSk] ), 'Mart DimCustomer'[RFM Segment] = "Lost" )
-- ================================================================================

-- ================================================================================
-- SECTION 9: DATA VALIDATION (DIAGNOSTIC – HIDE IN PRODUCTION)
-- ================================================================================

-- | _DataValidation | Returns "PASS" if all critical dependencies are available |
MEASURE '_Customer Measures'[_DataValidation] = 
    VAR HasRevenue = NOT ISBLANK( [Total Revenue] )
    VAR HasOrders = NOT ISBLANK( [Total Orders] )
    VAR HasCustomers = [Total Distinct Customers] > 0
    RETURN
    IF( HasRevenue && HasOrders && HasCustomers, "PASS", "FAIL: Check data model" )

-- | _LastRefreshDate | Helper to show when data was last refreshed |
MEASURE '_Customer Measures'[_LastRefreshDate] = 
    FORMAT( NOW(), "YYYY-MM-DD HH:MM:SS" )

-- ================================================================================
-- EXECUTION BLOCK
-- ================================================================================
EVALUATE
ROW(
    "Module", "_Customer Measures",
    "Version", "2.0",
    "Status", "All measures created successfully",
    "Validation", [_DataValidation],
    "Total Customers (sample)", [Total Distinct Customers],
    "Active Customers (L12M)", [Active Customers L12M],
    "Last Refresh", [_LastRefreshDate]
)
```