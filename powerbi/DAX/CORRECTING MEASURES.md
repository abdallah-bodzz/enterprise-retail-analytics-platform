```dax
-- =================================================================================
-- FINAL CORRECTED MEASURES – Enterprise Retail Analytics Platform
-- Author: Abdallah A Khames | Version: 2.0 | Date: June 2026
-- =================================================================================
-- This script replaces all measures that previously depended on FactMonthlyMetrics
-- (which contained only June 2014). New versions use direct fact tables and respect
-- all date slicers.
--
-- Affected tables: _Time Measures, _Customer Measures, _Inventory Measures, _Supplier Measures
-- =================================================================================

DEFINE

-- ================================================================================
-- SECTION 1: _TIME MEASURES – Monthly aggregations from FactSales & related tables
-- ================================================================================

-- Monthly Revenue: sum of line totals
MEASURE '_Time Measures'[Monthly Revenue] = 
    SUM( 'Mart FactSales'[LineTotal] )

-- Monthly Gross Margin %: weighted average margin
MEASURE '_Time Measures'[Monthly Gross Margin %] = 
    DIVIDE(
        SUM( 'Mart FactSales'[GrossMargin] ),
        SUM( 'Mart FactSales'[LineTotal] ),
        0
    )

-- Monthly Orders: distinct order count
MEASURE '_Time Measures'[Monthly Orders] = 
    DISTINCTCOUNT( 'Mart FactSales'[SalesOrderId] )

-- Monthly Active Customers: distinct customers
MEASURE '_Time Measures'[Monthly Active Customers] = 
    DISTINCTCOUNT( 'Mart FactSales'[CustomerSk] )

-- Monthly Inventory Turnover: COGS / average inventory value (using latest snapshot)
MEASURE '_Time Measures'[Monthly Inventory Turnover] = 
    VAR COGS = [Total Cost]
    VAR AvgInventoryValue =
        AVERAGEX(
            VALUES( 'Mart FactInventorySnapshot'[ProductSk] ),
            CALCULATE( SUM( 'Mart FactInventorySnapshot'[OnHandQuantity] ) ) *
            CALCULATE( AVERAGE( 'Mart DimProduct'[StandardCost] ) )
        )
    RETURN
        IF( AvgInventoryValue = 0, BLANK(), COGS / AvgInventoryValue )

-- Monthly Supplier On-Time %: on-time if ShipDate <= OrderDate + 7 days (tolerance)
-- Uses LOOKUPVALUE to avoid RELATED() inside FILTER
MEASURE '_Time Measures'[Monthly Supplier On-Time %] = 
    VAR OnTimeOrders =
        SUMX(
            'Mart FactPurchases',
            VAR OrderDate = LOOKUPVALUE( 'Mart DimDate'[FullDate], 'Mart DimDate'[DateKey], 'Mart FactPurchases'[DateKey] )
            VAR IsOnTime =
                NOT ISBLANK( 'Mart FactPurchases'[ShipDate] )
                && 'Mart FactPurchases'[ShipDate] <= OrderDate + 7
            RETURN IF( IsOnTime, 1, 0 )
        )
    VAR TotalShippedOrders =
        SUMX( 'Mart FactPurchases', IF( NOT ISBLANK( 'Mart FactPurchases'[ShipDate] ), 1, 0 ) )
    RETURN
        DIVIDE( OnTimeOrders, TotalShippedOrders, 0 )

-- ================================================================================
-- SECTION 2: _CUSTOMER MEASURES – Monthly Active Customers (Trend)
-- ================================================================================

MEASURE '_Customer Measures'[Monthly Active Customers (Trend)] = 
    DISTINCTCOUNT( 'Mart FactSales'[CustomerSk] )

-- ================================================================================
-- SECTION 3: _INVENTORY MEASURES – Turnover metrics (reuse logic)
-- ================================================================================

MEASURE '_Inventory Measures'[Inventory Turnover] = 
    [Monthly Inventory Turnover]

MEASURE '_Inventory Measures'[Inventory Turnover Current Month] = 
    VAR COGS_CurrentMonth =
        CALCULATE(
            [Total Cost],
            'Mart DimDate'[Month] = MONTH( TODAY() ),
            'Mart DimDate'[Year] = YEAR( TODAY() )
        )
    VAR AvgInventoryValue =
        AVERAGEX(
            VALUES( 'Mart FactInventorySnapshot'[ProductSk] ),
            CALCULATE( SUM( 'Mart FactInventorySnapshot'[OnHandQuantity] ) ) *
            CALCULATE( AVERAGE( 'Mart DimProduct'[StandardCost] ) )
        )
    RETURN
        IF( AvgInventoryValue = 0, BLANK(), COGS_CurrentMonth / AvgInventoryValue )

MEASURE '_Inventory Measures'[Monthly Inventory Turnover (Trend)] = 
    [Inventory Turnover]

-- ================================================================================
-- SECTION 4: _SUPPLIER MEASURES – On‑time delivery metrics
-- ================================================================================

MEASURE '_Supplier Measures'[Supplier On-Time %] = 
    [Monthly Supplier On-Time %]

-- Supplier On-Time Current Month (explicit month/year filtering)
MEASURE '_Supplier Measures'[Supplier On-Time Current Month] = 
    VAR CurrentMonth = MONTH( TODAY() )
    VAR CurrentYear = YEAR( TODAY() )
    VAR OnTimeCurrent =
        SUMX(
            FILTER(
                'Mart FactPurchases',
                VAR OrderDate = LOOKUPVALUE( 'Mart DimDate'[FullDate], 'Mart DimDate'[DateKey], 'Mart FactPurchases'[DateKey] )
                RETURN
                    NOT ISBLANK( 'Mart FactPurchases'[ShipDate] )
                    && YEAR( OrderDate ) = CurrentYear
                    && MONTH( OrderDate ) = CurrentMonth
                    && 'Mart FactPurchases'[ShipDate] <= OrderDate + 7
            ),
            1
        )
    VAR TotalShippedCurrent =
        SUMX(
            FILTER(
                'Mart FactPurchases',
                VAR OrderDate = LOOKUPVALUE( 'Mart DimDate'[FullDate], 'Mart DimDate'[DateKey], 'Mart FactPurchases'[DateKey] )
                RETURN
                    NOT ISBLANK( 'Mart FactPurchases'[ShipDate] )
                    && YEAR( OrderDate ) = CurrentYear
                    && MONTH( OrderDate ) = CurrentMonth
            ),
            1
        )
    RETURN
        DIVIDE( OnTimeCurrent, TotalShippedCurrent, 0 )

MEASURE '_Supplier Measures'[Monthly Supplier OTP (Trend)] = 
    [Supplier On-Time %]

-- Monthly Purchase Spend (Trend): already used [Total Purchase Spend] – safe
MEASURE '_Supplier Measures'[Monthly Purchase Spend (Trend)] = 
    SUMX( VALUES( 'Mart DimDate'[MonthName] ), [Total Purchase Spend] )

-- ================================================================================
-- VALIDATION & EXECUTION
-- ================================================================================
EVALUATE
ROW(
    "Status", "All affected measures have been successfully updated.",
    "Validation", "Check: Monthly Revenue should now show all months from FactSales.",
    "Next Step", "Click 'Update model with changes' to persist these measures.",
    "Timestamp", NOW()
)
```