```dax
-- =================================================================================
-- MODULE:     _Inventory Measures (No ABC Dependencies)
-- PROJECT:    Enterprise Retail Operations Analytics Platform
-- AUTHOR:     Abdallah A Khames
-- VERSION:    1.0
-- CREATED:    2026-06-10
-- =================================================================================
--
-- DESCRIPTION: Core inventory KPIs without ABC classification requirements.
--              Add ABC measures later after adding columns to DimProduct.
--
-- PREREQUISITES:
--   1. _Inventory Measures empty table exists
--   2. Mart FactInventorySnapshot loaded
--   3. Mart FactMonthlyMetrics loaded with MetricName = "InventoryTurnover"
--   4. Mart DimDate marked as date table on FullDate
--
-- =================================================================================

DEFINE

-- ================================================================================
-- SECTION 1: BASE STOCK LEVELS
-- ================================================================================

MEASURE '_Inventory Measures'[Total On Hand Qty] = 
    SUM( 'Mart FactInventorySnapshot'[OnHandQuantity] )

MEASURE '_Inventory Measures'[Total Safety Stock Level] = 
    SUM( 'Mart FactInventorySnapshot'[SafetyStockLevel] )

MEASURE '_Inventory Measures'[Total Reorder Point] = 
    SUM( 'Mart FactInventorySnapshot'[ReorderPoint] )

-- ================================================================================
-- SECTION 2: STOCK HEALTH & RISK
-- ================================================================================

MEASURE '_Inventory Measures'[Below Safety Stock Count] = 
    COUNTROWS(
        FILTER(
            'Mart FactInventorySnapshot',
            'Mart FactInventorySnapshot'[OnHandQuantity] < 'Mart FactInventorySnapshot'[SafetyStockLevel]
        )
    )

MEASURE '_Inventory Measures'[Stockout Risk Count] = 
    COUNTROWS(
        FILTER(
            'Mart FactInventorySnapshot',
            'Mart FactInventorySnapshot'[OnHandQuantity] <= 'Mart FactInventorySnapshot'[ReorderPoint]
        )
    )

MEASURE '_Inventory Measures'[Stockout Risk %] = 
    DIVIDE( [Stockout Risk Count], COUNTROWS( 'Mart FactInventorySnapshot' ), 0 )

MEASURE '_Inventory Measures'[Inventory Coverage Ratio] = 
    DIVIDE( [Total On Hand Qty], [Total Safety Stock Level], 0 )

-- ================================================================================
-- SECTION 3: INVENTORY TURNOVER & DIO (DATE-AWARE)
-- ================================================================================

MEASURE '_Inventory Measures'[Inventory Turnover] = 
    VAR SelectedMonths =
        CALCULATETABLE(
            VALUES( 'Mart FactMonthlyMetrics'[MonthDateKey] ),
            'Mart FactMonthlyMetrics'[MetricName] = "InventoryTurnover"
        )
    VAR AvgTurnoverInPeriod =
        AVERAGEX(
            SelectedMonths,
            CALCULATE(
                SUM( 'Mart FactMonthlyMetrics'[MetricValue] ),
                'Mart FactMonthlyMetrics'[MetricName] = "InventoryTurnover"
            )
        )
    RETURN
    IF(
        ISBLANK( AvgTurnoverInPeriod ),
        CALCULATE(
            LASTNONBLANK( 'Mart FactMonthlyMetrics'[MetricValue], 1 ),
            'Mart FactMonthlyMetrics'[MetricName] = "InventoryTurnover",
            ALL( 'Mart DimDate' )
        ),
        AvgTurnoverInPeriod
    )

MEASURE '_Inventory Measures'[Days Inventory Outstanding] = 
    VAR Turnover = [Inventory Turnover]
    RETURN IF( Turnover = 0, BLANK(), DIVIDE( 365, Turnover, 0 ) )

MEASURE '_Inventory Measures'[Inventory Turnover Current Month] = 
    CALCULATE(
        SUM( 'Mart FactMonthlyMetrics'[MetricValue] ),
        'Mart FactMonthlyMetrics'[MetricName] = "InventoryTurnover",
        'Mart DimDate'[Month] = MONTH( TODAY() ),
        'Mart DimDate'[Year] = YEAR( TODAY() )
    )

-- ================================================================================
-- SECTION 4: TREND METRICS (Pre-Aggregated)
-- ================================================================================

MEASURE '_Inventory Measures'[Monthly Inventory Turnover (Trend)] = 
    CALCULATE(
        SUM( 'Mart FactMonthlyMetrics'[MetricValue] ),
        'Mart FactMonthlyMetrics'[MetricName] = "InventoryTurnover"
    )

-- ================================================================================
-- SECTION 5: DIAGNOSTIC (HIDE IN PRODUCTION)
-- ================================================================================

MEASURE '_Inventory Measures'[_SnapshotFreshness] = 
    FORMAT( MAX( 'Mart DimDate'[FullDate] ), "YYYY-MM-DD" )

-- ================================================================================
-- EXECUTION
-- ================================================================================
EVALUATE
ROW(
    "Module", "_Inventory Measures",
    "Status", "All measures created successfully",
    "Stockout Risk %", [Stockout Risk %],
    "Inventory Turnover", [Inventory Turnover],
    "Snapshot Date", [_SnapshotFreshness]
)
```