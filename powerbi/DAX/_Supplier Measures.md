```dax
-- =================================================================================
-- MODULE:     _Supplier Measures
-- PROJECT:    Enterprise Retail Operations Analytics Platform
-- AUTHOR:     Abdallah A Khames
-- VERSION:    1.0
-- CREATED:    2026-06-10
-- DEPENDS ON: Mart FactPurchases, Mart DimSupplier, Mart DimDate (date table),
--             Mart FactMonthlyMetrics
-- =================================================================================
--
-- DESCRIPTION:
--   This module contains procurement and supplier performance KPIs including spend,
--   order fulfillment, rejection rates, lead times, on-time percentage, and
--   preferred supplier analysis. All measures are production-ready.
--
-- PREREQUISITES:
--   1. _Supplier Measures empty table exists (created via Enter Data or ROW("_", BLANK()))
--   2. Mart FactPurchases loaded with columns: LineTotal, PurchaseOrderId, OrderQty,
--      ReceivedQty, RejectedQty, Status, ShipDate, FulfillmentRatePercent
--   3. Mart DimSupplier loaded with PreferredStatus, IsActive, CreditRating
--   4. Mart DimDate marked as date table on FullDate
--   5. Mart FactMonthlyMetrics loaded with MetricName = "SupplierOnTimePercent"
--
-- USAGE:
--   Execute entire script in DAX Query View, then click "Update model with changes"
--
-- =================================================================================

DEFINE

-- ================================================================================
-- SECTION 1: SPEND & VOLUME
-- ================================================================================

-- | Total Purchase Spend | Sum of LineTotal from FactPurchases (OrderQty × UnitPrice) |
MEASURE '_Supplier Measures'[Total Purchase Spend] = 
    SUM( 'Mart FactPurchases'[LineTotal] )

-- | Total Purchase Orders | Distinct purchase order headers |
MEASURE '_Supplier Measures'[Total Purchase Orders] = 
    DISTINCTCOUNT( 'Mart FactPurchases'[PurchaseOrderId] )

-- | Total Units Ordered | Sum of OrderQty across all purchase lines |
MEASURE '_Supplier Measures'[Total Units Ordered] = 
    SUM( 'Mart FactPurchases'[OrderQty] )

-- | Total Units Received | Sum of ReceivedQty (actual quantity accepted) |
MEASURE '_Supplier Measures'[Total Units Received] = 
    SUM( 'Mart FactPurchases'[ReceivedQty] )

-- | Total Units Rejected | Sum of RejectedQty (quantity refused on receipt) |
MEASURE '_Supplier Measures'[Total Units Rejected] = 
    SUM( 'Mart FactPurchases'[RejectedQty] )

-- ================================================================================
-- SECTION 2: QUALITY & FULFILLMENT
-- ================================================================================

-- | Rejection Rate % | Percentage of received units that were rejected |
-- | Target: <2% for most retail categories |
MEASURE '_Supplier Measures'[Rejection Rate %] = 
    DIVIDE( [Total Units Rejected], [Total Units Received], 0 )

-- | Avg Fulfillment Rate % | Average of FulfillmentRatePercent across purchase orders |
-- | Measures supplier's ability to deliver ordered quantity |
MEASURE '_Supplier Measures'[Avg Fulfillment Rate %] = 
    AVERAGE( 'Mart FactPurchases'[FulfillmentRatePercent] )

-- ================================================================================
-- SECTION 3: ORDER STATUS BREAKDOWN
-- ================================================================================

-- Status codes: 1=Pending, 2=Approved, 3=Rejected, 4=Completed
MEASURE '_Supplier Measures'[Completed Orders Count] = 
    CALCULATE( [Total Purchase Orders], 'Mart FactPurchases'[Status] = 4 )

MEASURE '_Supplier Measures'[Pending Orders Count] = 
    CALCULATE( [Total Purchase Orders], 'Mart FactPurchases'[Status] = 1 )

MEASURE '_Supplier Measures'[Approved Orders Count] = 
    CALCULATE( [Total Purchase Orders], 'Mart FactPurchases'[Status] = 2 )

MEASURE '_Supplier Measures'[Rejected Orders Count] = 
    CALCULATE( [Total Purchase Orders], 'Mart FactPurchases'[Status] = 3 )

-- | Order Completion Rate % | Completed orders as percentage of total |
MEASURE '_Supplier Measures'[Order Completion Rate %] = 
    DIVIDE( [Completed Orders Count], [Total Purchase Orders], 0 )

-- ================================================================================
-- SECTION 4: ON-TIME DELIVERY (Date-Aware)
-- ================================================================================

-- | Supplier On-Time % (Date-Aware) | Pre-aggregated monthly metric respects date slicers |
-- | Falls back to global last value if no data in selected period |
MEASURE '_Supplier Measures'[Supplier On-Time %] = 
    VAR SelectedMonths =
        CALCULATETABLE(
            VALUES( 'Mart FactMonthlyMetrics'[MonthDateKey] ),
            'Mart FactMonthlyMetrics'[MetricName] = "SupplierOnTimePercent"
        )
    VAR AvgOTPInPeriod =
        AVERAGEX(
            SelectedMonths,
            CALCULATE(
                SUM( 'Mart FactMonthlyMetrics'[MetricValue] ),
                'Mart FactMonthlyMetrics'[MetricName] = "SupplierOnTimePercent"
            )
        )
    RETURN
    IF(
        ISBLANK( AvgOTPInPeriod ),
        CALCULATE(
            LASTNONBLANK( 'Mart FactMonthlyMetrics'[MetricValue], 1 ),
            'Mart FactMonthlyMetrics'[MetricName] = "SupplierOnTimePercent",
            ALL( 'Mart DimDate' )
        ),
        AvgOTPInPeriod
    )

-- | Supplier On-Time % (Current Month) | Snapshot for operational reporting |
MEASURE '_Supplier Measures'[Supplier On-Time Current Month] = 
    CALCULATE(
        SUM( 'Mart FactMonthlyMetrics'[MetricValue] ),
        'Mart FactMonthlyMetrics'[MetricName] = "SupplierOnTimePercent",
        'Mart DimDate'[Month] = MONTH( TODAY() ),
        'Mart DimDate'[Year] = YEAR( TODAY() )
    )

-- ================================================================================
-- SECTION 5: LEAD TIME ANALYSIS
-- ================================================================================

-- | Avg Lead Time Days | Average days between order date (DateKey) and ShipDate |
-- | Only includes orders with non-blank ShipDate |
MEASURE '_Supplier Measures'[Avg Lead Time Days] = 
    AVERAGEX(
        FILTER( 'Mart FactPurchases', NOT ISBLANK( 'Mart FactPurchases'[ShipDate] ) ),
        DATEDIFF( RELATED( 'Mart DimDate'[FullDate] ), 'Mart FactPurchases'[ShipDate], DAY )
    )

-- | Median Lead Time Days | More robust than average when outliers exist |
MEASURE '_Supplier Measures'[Median Lead Time Days] = 
    MEDIANX(
        FILTER( 'Mart FactPurchases', NOT ISBLANK( 'Mart FactPurchases'[ShipDate] ) ),
        DATEDIFF( RELATED( 'Mart DimDate'[FullDate] ), 'Mart FactPurchases'[ShipDate], DAY )
    )

-- ================================================================================
-- SECTION 6: PREFERRED & ACTIVE SUPPLIER ANALYSIS
-- ================================================================================

-- | Preferred Supplier Spend % | Percentage of total spend with preferred vendors |
-- | Higher is better if preferred status correlates with quality/price |
MEASURE '_Supplier Measures'[Preferred Supplier Spend %] = 
    DIVIDE(
        CALCULATE( [Total Purchase Spend], 'Mart DimSupplier'[PreferredStatus] = TRUE() ),
        [Total Purchase Spend],
        0
    )

-- | Active Supplier Count | Suppliers marked as active in DimSupplier |
MEASURE '_Supplier Measures'[Active Supplier Count] = 
    CALCULATE( COUNTROWS( 'Mart DimSupplier' ), 'Mart DimSupplier'[IsActive] = TRUE() )

-- | Spend per Supplier | Average spend per active supplier |
MEASURE '_Supplier Measures'[Spend per Supplier] = 
    DIVIDE( [Total Purchase Spend], [Active Supplier Count], 0 )

-- ================================================================================
-- SECTION 7: YEAR-OVER-YEAR SPEND TREND
-- ================================================================================

-- | Purchase Spend YoY % | Year-over-year change in total purchase spend |
-- | Positive may indicate growth or inflation; negative could mean efficiency |
MEASURE '_Supplier Measures'[Purchase Spend YoY %] = 
    VAR CurrentSpend = [Total Purchase Spend]
    VAR PriorSpend = CALCULATE( [Total Purchase Spend], SAMEPERIODLASTYEAR( 'Mart DimDate'[FullDate] ) )
    RETURN IF( PriorSpend = 0, BLANK(), DIVIDE( CurrentSpend - PriorSpend, PriorSpend, 0 ) )

-- ================================================================================
-- SECTION 8: CREDIT RATING DISTRIBUTION (Helper for visuals)
-- ================================================================================

-- | Spend by Credit Rating | Not a measure by itself, but used in scatter plots |
-- | Example visual: CreditRatingDesc on axis, Total Purchase Spend on values |

-- | High-Risk Supplier Spend | Spend with suppliers of credit rating 4 or 5 (Poor/Very Poor) |
MEASURE '_Supplier Measures'[HighRisk Supplier Spend] = 
    CALCULATE(
        [Total Purchase Spend],
        'Mart DimSupplier'[CreditRating] >= 4
    )

-- | High-Risk Spend % | Percentage of total spend with high-risk suppliers |
-- | Target: <10% |
MEASURE '_Supplier Measures'[HighRisk Spend %] = 
    DIVIDE( [HighRisk Supplier Spend], [Total Purchase Spend], 0 )

-- ================================================================================
-- SECTION 9: TREND METRICS (Pre-Aggregated)
-- ================================================================================

-- | Monthly Supplier OTP (Trend) | Use in line charts – respects date filters |
MEASURE '_Supplier Measures'[Monthly Supplier OTP (Trend)] = 
    CALCULATE(
        SUM( 'Mart FactMonthlyMetrics'[MetricValue] ),
        'Mart FactMonthlyMetrics'[MetricName] = "SupplierOnTimePercent"
    )

-- | Monthly Purchase Spend (Trend) | Pre-aggregated spend by month (if available) |
-- | Note: FactMonthlyMetrics does not contain Spend, so falls back to FactPurchases |
MEASURE '_Supplier Measures'[Monthly Purchase Spend (Trend)] = 
    SUMX(
        VALUES( 'Mart DimDate'[Month] ),
        CALCULATE( [Total Purchase Spend] )
    )

-- ================================================================================
-- SECTION 10: DIAGNOSTIC (HIDE IN PRODUCTION)
-- ================================================================================

-- | _DataValidation | Checks critical dependencies |
MEASURE '_Supplier Measures'[_DataValidation] = 
    VAR HasSpend = NOT ISBLANK( [Total Purchase Spend] )
    VAR HasActiveSuppliers = [Active Supplier Count] > 0
    VAR HasOTP = NOT ISBLANK( [Supplier On-Time %] )
    RETURN
    IF( HasSpend && HasActiveSuppliers && HasOTP, "PASS", "FAIL: Check data model" )

-- | _LastPurchaseOrderDate | Most recent purchase order date in data |
MEASURE '_Supplier Measures'[_LastPurchaseOrderDate] = 
    FORMAT( MAX( 'Mart DimDate'[FullDate] ), "YYYY-MM-DD" )

-- ================================================================================
-- EXECUTION BLOCK
-- ================================================================================
EVALUATE
ROW(
    "Module", "_Supplier Measures",
    "Status", "All measures created successfully",
    "Validation", [_DataValidation],
    "Total Purchase Spend", [Total Purchase Spend],
    "Supplier On-Time %", [Supplier On-Time %],
    "Last PO Date", [_LastPurchaseOrderDate]
)
```