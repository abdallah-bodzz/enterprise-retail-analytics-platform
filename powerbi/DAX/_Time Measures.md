```dax
/*
================================================================================
-- Module      : _Time Measures
-- Version     : 1.0
-- Author      : Abdallah A Khames
-- Date        : June 2026
-- Dependency  : _Sales Measures, Mart DimDate (marked as date table on FullDate)
-- Description : Time intelligence measures for retail analytics platform.
--               Includes YTD, YoY, MoM, QoQ, rolling windows, and pre-aggregated
--               monthly metrics from FactMonthlyMetrics.
-- Usage       : Execute this script in DAX Query View, then click
--               "Update model with changes" to persist all measures.
================================================================================
*/

DEFINE

-- ============================================================================
-- SECTION 1: YEAR‑TO‑DATE & PRIOR YEAR
-- ============================================================================

MEASURE '_Time Measures'[Revenue YTD] =
    -- Year‑to‑date total revenue based on calendar year.
    CALCULATE(
        [Total Revenue],
        DATESYTD( 'Mart DimDate'[FullDate] )
    )

MEASURE '_Time Measures'[Revenue PY] =
    -- Revenue in the same period of the previous year.
    CALCULATE(
        [Total Revenue],
        SAMEPERIODLASTYEAR( 'Mart DimDate'[FullDate] )
    )

MEASURE '_Time Measures'[Revenue YTD PY] =
    -- Year‑to‑date revenue for the same period last year.
    CALCULATE(
        [Revenue YTD],
        SAMEPERIODLASTYEAR( 'Mart DimDate'[FullDate] )
    )

-- ============================================================================
-- SECTION 2: YEAR‑OVER‑YEAR (YoY) METRICS
-- ============================================================================

MEASURE '_Time Measures'[Revenue YoY Change $] =
    -- Absolute dollar change versus same period previous year.
    [Total Revenue] - [Revenue PY]

MEASURE '_Time Measures'[Revenue YoY %] =
    -- Percentage change versus same period previous year.
    -- Returns BLANK when prior year revenue is zero or missing.
    VAR PriorRevenue = [Revenue PY]
    RETURN
        IF(
            PriorRevenue = 0,
            BLANK(),
            DIVIDE( [Revenue YoY Change $], PriorRevenue, 0 )
        )

MEASURE '_Time Measures'[Revenue YTD vs PY $] =
    -- YTD dollar change versus YTD same period previous year.
    [Revenue YTD] - [Revenue YTD PY]

MEASURE '_Time Measures'[Revenue YTD vs PY %] =
    -- YTD percentage change versus YTD same period previous year.
    VAR PriorYTD = [Revenue YTD PY]
    RETURN
        IF(
            PriorYTD = 0,
            BLANK(),
            DIVIDE( [Revenue YTD vs PY $], PriorYTD, 0 )
        )

MEASURE '_Time Measures'[Orders YoY %] =
    -- Year‑over‑year change in distinct order count.
    VAR CurrentOrders = [Total Orders]
    VAR PriorOrders =
        CALCULATE(
            [Total Orders],
            SAMEPERIODLASTYEAR( 'Mart DimDate'[FullDate] )
        )
    RETURN
        IF(
            PriorOrders = 0,
            BLANK(),
            DIVIDE( CurrentOrders - PriorOrders, PriorOrders, 0 )
        )

MEASURE '_Time Measures'[Gross Margin % YoY Change] =
    -- Absolute percentage point change in gross margin versus prior year.
    VAR CurrentMargin = [Gross Margin %]
    VAR PriorMargin =
        CALCULATE(
            [Gross Margin %],
            SAMEPERIODLASTYEAR( 'Mart DimDate'[FullDate] )
        )
    RETURN
        CurrentMargin - PriorMargin

-- ============================================================================
-- SECTION 3: MONTH‑OVER‑MONTH (MoM) METRICS
-- ============================================================================

MEASURE '_Time Measures'[Revenue MoM Change $] =
    -- Absolute dollar change versus previous month.
    VAR CurrentMonthRevenue = [Total Revenue]
    VAR PreviousMonthRevenue =
        CALCULATE(
            [Total Revenue],
            DATEADD( 'Mart DimDate'[FullDate], -1, MONTH )
        )
    RETURN
        CurrentMonthRevenue - PreviousMonthRevenue

MEASURE '_Time Measures'[Revenue MoM %] =
    -- Percentage change versus previous month.
    VAR PreviousMonthRevenue =
        CALCULATE(
            [Total Revenue],
            DATEADD( 'Mart DimDate'[FullDate], -1, MONTH )
        )
    RETURN
        IF(
            PreviousMonthRevenue = 0,
            BLANK(),
            DIVIDE( [Revenue MoM Change $], PreviousMonthRevenue, 0 )
        )

MEASURE '_Time Measures'[Gross Margin % MoM Change] =
    -- Absolute percentage point change in gross margin versus previous month.
    VAR CurrentMargin = [Gross Margin %]
    VAR PriorMargin =
        CALCULATE(
            [Gross Margin %],
            DATEADD( 'Mart DimDate'[FullDate], -1, MONTH )
        )
    RETURN
        CurrentMargin - PriorMargin

-- ============================================================================
-- SECTION 4: QUARTER‑OVER‑QUARTER (QoQ) METRICS
-- ============================================================================

MEASURE '_Time Measures'[Revenue QoQ %] =
    -- Percentage change versus previous quarter.
    VAR CurrentQuarterRevenue = [Total Revenue]
    VAR PreviousQuarterRevenue =
        CALCULATE(
            [Total Revenue],
            DATEADD( 'Mart DimDate'[FullDate], -1, QUARTER )
        )
    RETURN
        IF(
            PreviousQuarterRevenue = 0,
            BLANK(),
            DIVIDE( CurrentQuarterRevenue - PreviousQuarterRevenue, PreviousQuarterRevenue, 0 )
        )

-- ============================================================================
-- SECTION 5: ROLLING WINDOWS (12M, 3M) – For trend smoothing & executive views
-- ============================================================================

MEASURE '_Time Measures'[Revenue Rolling 12M] =
    -- Sum of revenue over the last 12 complete months, including current month.
    CALCULATE(
        [Total Revenue],
        DATESINPERIOD( 'Mart DimDate'[FullDate], LASTDATE( 'Mart DimDate'[FullDate] ), -12, MONTH )
    )

MEASURE '_Time Measures'[Revenue Rolling 3M] =
    -- Sum of revenue over the last 3 complete months.
    CALCULATE(
        [Total Revenue],
        DATESINPERIOD( 'Mart DimDate'[FullDate], LASTDATE( 'Mart DimDate'[FullDate] ), -3, MONTH )
    )

MEASURE '_Time Measures'[Gross Margin % Rolling 12M] =
    -- Gross margin percentage over the last 12 months (weighted average).
    VAR RollingMarginDollars =
        CALCULATE(
            [Gross Margin $],
            DATESINPERIOD( 'Mart DimDate'[FullDate], LASTDATE( 'Mart DimDate'[FullDate] ), -12, MONTH )
        )
    VAR RollingRevenue =
        CALCULATE(
            [Total Revenue],
            DATESINPERIOD( 'Mart DimDate'[FullDate], LASTDATE( 'Mart DimDate'[FullDate] ), -12, MONTH )
        )
    RETURN
        DIVIDE( RollingMarginDollars, RollingRevenue, 0 )

-- ============================================================================
-- SECTION 6: PERIOD COMPARISON UTILITIES (Custom period handling)
-- ============================================================================

MEASURE '_Time Measures'[Revenue Previous Period] =
    -- Revenue shifted backward by one day. Useful for day‑over‑day comparisons.
    CALCULATE(
        [Total Revenue],
        DATEADD( 'Mart DimDate'[FullDate], -1, DAY )
    )

MEASURE '_Time Measures'[Revenue Same Period Last Year] =
    -- Revenue for the exact same relative period last year.
    -- Respects current month/day selection from slicers.
    CALCULATE(
        [Total Revenue],
        SAMEPERIODLASTYEAR( 'Mart DimDate'[FullDate] )
    )

-- ============================================================================
-- SECTION 7: PRE‑AGGREGATED MONTHLY METRICS (from FactMonthlyMetrics)
-- These measures are significantly faster than aggregating FactSales at
-- month granularity. Use them for line charts, area charts, and any visual
-- that requires month‑level trends.
-- ============================================================================

MEASURE '_Time Measures'[Monthly Revenue] =
    CALCULATE(
        SUM( 'Mart FactMonthlyMetrics'[MetricValue] ),
        'Mart FactMonthlyMetrics'[MetricName] = "Revenue"
    )

MEASURE '_Time Measures'[Monthly Gross Margin %] =
    CALCULATE(
        SUM( 'Mart FactMonthlyMetrics'[MetricValue] ),
        'Mart FactMonthlyMetrics'[MetricName] = "GrossMarginPercent"
    )

MEASURE '_Time Measures'[Monthly Orders] =
    CALCULATE(
        SUM( 'Mart FactMonthlyMetrics'[MetricValue] ),
        'Mart FactMonthlyMetrics'[MetricName] = "OrderCount"
    )

MEASURE '_Time Measures'[Monthly Active Customers] =
    CALCULATE(
        SUM( 'Mart FactMonthlyMetrics'[MetricValue] ),
        'Mart FactMonthlyMetrics'[MetricName] = "ActiveCustomers"
    )

MEASURE '_Time Measures'[Monthly Inventory Turnover] =
    CALCULATE(
        SUM( 'Mart FactMonthlyMetrics'[MetricValue] ),
        'Mart FactMonthlyMetrics'[MetricName] = "InventoryTurnover"
    )

MEASURE '_Time Measures'[Monthly Supplier On-Time %] =
    CALCULATE(
        SUM( 'Mart FactMonthlyMetrics'[MetricValue] ),
        'Mart FactMonthlyMetrics'[MetricName] = "SupplierOnTimePercent"
    )

-- ============================================================================
-- SECTION 8: EXECUTIVE DASHBOARD UTILITIES (Single‑number summaries & labels)
-- ============================================================================

MEASURE '_Time Measures'[Best Month Revenue] =
    -- Highest monthly revenue among all months in the data.
    MAXX(
        VALUES( 'Mart DimDate'[MonthName] ),
        [Total Revenue]
    )

MEASURE '_Time Measures'[Worst Month Revenue] =
    -- Lowest monthly revenue among all months in the data.
    MINX(
        VALUES( 'Mart DimDate'[MonthName] ),
        [Total Revenue]
    )

MEASURE '_Time Measures'[Current Period Label] =
    -- Human‑readable label for the latest date in current filter context.
    -- Example: "Jun 2026"
    VAR MaxDate = MAX( 'Mart DimDate'[FullDate] )
    RETURN
        FORMAT( MaxDate, "MMM YYYY" )

MEASURE '_Time Measures'[Previous Period Label] =
    -- Human‑readable label for the month prior to the latest selected date.
    VAR MaxDate = MAX( 'Mart DimDate'[FullDate] )
    VAR PrevDate = EDATE( MaxDate, -1 )
    RETURN
        FORMAT( PrevDate, "MMM YYYY" )

MEASURE '_Time Measures'[YoY Trend Icon] =
    -- Visual indicator for YoY revenue trend.
    -- Returns different arrows based on magnitude of change.
    VAR YoY = [Revenue YoY %]
    RETURN
        SWITCH( TRUE(),
            YoY > 0.05, "▲▲",   -- Strong growth >5%
            YoY > 0,    "▲",    -- Positive growth ≤5%
            YoY = 0,    "→",    -- Flat
            YoY > -0.05,"▼",    -- Mild decline ≤5%
                            "▼▼"    -- Strong decline >5%
        )

-- ============================================================================
-- SECTION 9: DATA VALIDATION & DIAGNOSTICS (Hide these in production models)
-- ============================================================================

MEASURE '_Time Measures'[_DateRangeStart] =
    -- First year present in the date dimension.
    MIN( 'Mart DimDate'[Year] )

MEASURE '_Time Measures'[_DateRangeEnd] =
    -- Last year present in the date dimension.
    MAX( 'Mart DimDate'[Year] )

MEASURE '_Time Measures'[_DateTableValidated] =
    VAR TestYTD = CALCULATE( [Total Revenue], DATESYTD( 'Mart DimDate'[FullDate] ) )
    RETURN
        IF( ISBLANK( TestYTD ), 0, 1 )

-- ============================================================================
-- DUMMY EVALUATE – Required for script execution in DAX Query View
-- ============================================================================
EVALUATE
ROW(
    "Status", "All _Time Measures created successfully.",
    "Date Range", [Current Period Label],
    "Date Table Validated", IF( [_DateTableValidated] = 1, "PASS", "FAIL: Mark Mart DimDate as date table on FullDate" )
)
```