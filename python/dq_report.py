"""
dq_report.py — Data Quality Validation Framework.

This module performs comprehensive data quality checks across the Mart schema
and generates a self-contained HTML report.

Checks performed:
    1. Row counts vs expected minimum thresholds
    2. Null percentage on critical columns
    3. Referential integrity (orphaned fact rows)
    4. Date range validation (no future dates)
    5. Revenue consistency (Mart vs Staging cross-check)

Output:
    - reports/dq_report.html: Human-readable quality report
"""

from datetime import datetime
from pathlib import Path
from typing import Optional
import pandas as pd

from utils import fetch_dataframe, scalar_query, logger, table_exists
from config import (
    REPORTS_DIR,
    DQ_THRESHOLDS,
    EXPECTED_MIN_ROWS,
    FAIL_ON_DQ_FAIL,
)


# ============================================================================
# Individual Checks
# ============================================================================

def check_row_counts() -> pd.DataFrame:
    """
    Verify each critical table meets minimum row count expectations.
    
    Returns:
        DataFrame with columns: Table, RowCount, ExpectedMin, Status
    """
    logger.info("  Checking row counts...")
    
    results = []
    
    for table, expected in EXPECTED_MIN_ROWS.items():
        if not table_exists("Mart", table):
            results.append({
                "Table": table,
                "RowCount": "N/A (missing)",
                "ExpectedMin": f"{expected:,}",
                "Status": "FAIL"
            })
            continue
        
        count = scalar_query(f"SELECT COUNT(*) FROM Mart.{table}") or 0
        status = "PASS" if count >= expected else "FAIL"
        
        results.append({
            "Table": table,
            "RowCount": f"{count:,}",
            "ExpectedMin": f"{expected:,}",
            "Status": status
        })
    
    return pd.DataFrame(results)


def check_null_percentages() -> pd.DataFrame:
    """
    Check null rates on critical columns across fact and dimension tables.
    
    Returns:
        DataFrame with columns: Table, Column, NullCount, TotalRows, NullPercent, Status
    """
    logger.info("  Checking null percentages...")
    
    checks = [
        ("FactSales", "CustomerSk"),
        ("FactSales", "ProductSk"),
        ("FactSales", "DateKey"),
        ("FactSales", "LineTotal"),
        ("FactPurchases", "SupplierSk"),
        ("FactPurchases", "DateKey"),
        ("DimCustomer", "CustomerName"),
        ("DimProduct", "ProductName"),
    ]
    
    results = []
    warn_pct = DQ_THRESHOLDS["null_warn_pct"]
    fail_pct = DQ_THRESHOLDS["null_fail_pct"]
    
    for table, column in checks:
        if not table_exists("Mart", table):
            results.append({
                "Table": table,
                "Column": column,
                "NullCount": "N/A",
                "TotalRows": "N/A",
                "NullPercent": "N/A",
                "Status": "SKIP"
            })
            continue
        
        total = scalar_query(f"SELECT COUNT(*) FROM Mart.{table}") or 1
        nulls = scalar_query(f"SELECT COUNT(*) FROM Mart.{table} WHERE {column} IS NULL") or 0
        pct = round(100.0 * nulls / total, 2) if total > 0 else 0.0
        
        if pct > fail_pct:
            status = "FAIL"
        elif pct > warn_pct:
            status = "WARN"
        else:
            status = "PASS"
        
        results.append({
            "Table": table,
            "Column": column,
            "NullCount": f"{nulls:,}",
            "TotalRows": f"{total:,}",
            "NullPercent": f"{pct}%",
            "Status": status
        })
    
    return pd.DataFrame(results)


def check_orphaned_rows() -> pd.DataFrame:
    """
    Detect fact rows with no matching dimension record (broken foreign keys).
    
    Returns:
        DataFrame with columns: Relationship, OrphanCount, Status
    """
    logger.info("  Checking referential integrity...")
    
    checks = [
        ("FactSales", "CustomerSk", "DimCustomer", "CustomerSk"),
        ("FactSales", "ProductSk", "DimProduct", "ProductSk"),
        ("FactSales", "DateKey", "DimDate", "DateKey"),
        ("FactPurchases", "SupplierSk", "DimSupplier", "SupplierSk"),
        ("FactPurchases", "DateKey", "DimDate", "DateKey"),
    ]
    
    results = []
    fail_threshold = DQ_THRESHOLDS["orphan_fail"]
    
    for fact, fk_col, dim, pk_col in checks:
        if not table_exists("Mart", fact) or not table_exists("Mart", dim):
            results.append({
                "Relationship": f"{fact}.{fk_col} → {dim}.{pk_col}",
                "OrphanCount": "N/A (table missing)",
                "Status": "SKIP"
            })
            continue
        
        sql = f"""
        SELECT COUNT(*) AS OrphanCount
        FROM Mart.{fact} f
        LEFT JOIN Mart.{dim} d ON f.{fk_col} = d.{pk_col}
        WHERE d.{pk_col} IS NULL
        """
        orphans = scalar_query(sql) or 0
        
        status = "PASS" if orphans <= fail_threshold else "FAIL"
        
        results.append({
            "Relationship": f"{fact}.{fk_col} → {dim}.{pk_col}",
            "OrphanCount": f"{orphans:,}",
            "Status": status
        })
    
    return pd.DataFrame(results)


def check_date_range() -> dict:
    """
    Validate that sales data has no future dates and reasonable coverage.
    
    Returns:
        Dictionary with min_date, max_date, future_dates, years_covered, status
    """
    logger.info("  Checking date range...")
    
    sql = """
    SELECT 
        MIN(dd.FullDate) AS MinDate,
        MAX(dd.FullDate) AS MaxDate,
        SUM(CASE WHEN dd.FullDate > GETDATE() THEN 1 ELSE 0 END) AS FutureDates,
        COUNT(DISTINCT dd.Year) AS YearsCovered
    FROM Mart.FactSales fs
    INNER JOIN Mart.DimDate dd ON fs.DateKey = dd.DateKey
    """
    
    df = fetch_dataframe(sql)
    
    if df.empty:
        return {
            "min_date": "N/A",
            "max_date": "N/A",
            "future_dates": 0,
            "years_covered": 0,
            "status": "FAIL"
        }
    
    row = df.iloc[0]
    future = int(row["FutureDates"]) if row["FutureDates"] is not None else 0
    
    return {
        "min_date": str(row["MinDate"])[:10] if row["MinDate"] else "N/A",
        "max_date": str(row["MaxDate"])[:10] if row["MaxDate"] else "N/A",
        "future_dates": future,
        "years_covered": int(row["YearsCovered"]) if row["YearsCovered"] else 0,
        "status": "PASS" if future == 0 else "FAIL"
    }


def check_revenue_consistency() -> dict:
    """
    Cross-check Mart revenue against Staging source for consistency.
    
    Returns:
        Dictionary with mart_revenue, staging_revenue, diff_percent, status
    """
    logger.info("  Checking revenue consistency...")
    
    mart_rev = scalar_query("SELECT SUM(LineTotal) FROM Mart.FactSales") or 0
    staging_rev = scalar_query("SELECT SUM(SubTotal) FROM Staging.SalesOrderHeader") or 0
    
    if staging_rev == 0:
        return {
            "mart_revenue": f"${mart_rev:,.0f}",
            "staging_revenue": "$0",
            "diff_percent": "N/A",
            "status": "WARN",
            "note": "Staging table has zero revenue"
        }
    
    diff_pct = abs(mart_rev - staging_rev) / staging_rev * 100
    warn_threshold = DQ_THRESHOLDS["revenue_diff_warn_pct"]
    
    status = "PASS" if diff_pct <= warn_threshold else "WARN"
    
    return {
        "mart_revenue": f"${mart_rev:,.0f}",
        "staging_revenue": f"${staging_rev:,.0f}",
        "diff_percent": f"{diff_pct:.2f}%",
        "status": status,
        "note": "Small variance expected due to rounding" if status == "PASS" else "Investigate discrepancy"
    }


# ============================================================================
# HTML Report Generation
# ============================================================================

def _status_badge(status: str) -> str:
    """Generate HTML badge for a status value."""
    colors = {
        "PASS": "#10b981",
        "WARN": "#f59e0b",
        "FAIL": "#ef4444",
        "SKIP": "#6b7280"
    }
    color = colors.get(status, "#6b7280")
    return f'<span style="background:{color}; color:white; padding:2px 8px; border-radius:12px; font-size:11px; font-weight:bold;">{status}</span>'


def _df_to_html(df: pd.DataFrame) -> str:
    """Convert DataFrame to HTML table with status badges."""
    if df.empty:
        return "<p>No data available.</p>"
    
    # Check if Status column exists
    has_status = "Status" in df.columns
    
    rows = []
    for _, row in df.iterrows():
        cells = []
        for col, val in row.items():
            if col == "Status" and has_status:
                cells.append(f"<td>{_status_badge(str(val))}</td>")
            else:
                cells.append(f"<td>{val}</td>")
        rows.append(f"<tr>{''.join(cells)}</tr>")
    
    headers = "".join(f"<th>{col}</th>" for col in df.columns)
    return f'<table><thead><tr>{headers}</tr></thead><tbody>{"".join(rows)}</tbody></table>'


def generate_html_report(results: dict) -> str:
    """
    Generate self-contained HTML report from DQ check results.
    
    Args:
        results: Dictionary containing all check results
        
    Returns:
        HTML string
    """
    rc = results["row_counts"]
    nulls = results["null_percentages"]
    orphans = results["orphaned_rows"]
    dr = results["date_range"]
    rev = results["revenue"]
    
    # Calculate overall statistics
    all_statuses = (
        list(rc["Status"]) if "Status" in rc.columns else []
        + list(nulls["Status"]) if "Status" in nulls.columns else []
        + list(orphans["Status"]) if "Status" in orphans.columns else []
        + [dr["status"], rev["status"]]
    )
    
    pass_count = sum(1 for s in all_statuses if s == "PASS")
    warn_count = sum(1 for s in all_statuses if s == "WARN")
    fail_count = sum(1 for s in all_statuses if s == "FAIL")
    
    overall = "FAIL" if fail_count > 0 else ("WARN" if warn_count > 0 else "PASS")
    overall_color = "#ef4444" if fail_count > 0 else ("#f59e0b" if warn_count > 0 else "#10b981")
    
    return f"""<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Data Quality Report — Retail Analytics</title>
    <style>
        * {{ margin: 0; padding: 0; box-sizing: border-box; }}
        body {{
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, 'Helvetica Neue', sans-serif;
            background: #f0f2f5;
            color: #1a1a2e;
            line-height: 1.5;
            padding: 40px 20px;
        }}
        .container {{
            max-width: 1200px;
            margin: 0 auto;
            background: white;
            border-radius: 12px;
            box-shadow: 0 4px 20px rgba(0,0,0,0.08);
            overflow: hidden;
        }}
        .header {{
            background: linear-gradient(135deg, #1a1a2e 0%, #16213e 100%);
            color: white;
            padding: 32px 40px;
        }}
        .header h1 {{ font-size: 24px; font-weight: 600; margin-bottom: 8px; }}
        .header .meta {{ color: #a0a0c0; font-size: 13px; }}
        .scorecard {{
            display: grid;
            grid-template-columns: repeat(4, 1fr);
            gap: 16px;
            padding: 24px 40px;
            background: #f8f9fa;
            border-bottom: 1px solid #e0e0e0;
        }}
        .score {{
            text-align: center;
            padding: 16px;
            background: white;
            border-radius: 8px;
            box-shadow: 0 1px 3px rgba(0,0,0,0.05);
        }}
        .score .value {{
            font-size: 32px;
            font-weight: 700;
        }}
        .score .label {{ font-size: 12px; color: #666; margin-top: 4px; text-transform: uppercase; letter-spacing: 0.5px; }}
        .score.pass .value {{ color: #10b981; }}
        .score.warn .value {{ color: #f59e0b; }}
        .score.fail .value {{ color: #ef4444; }}
        .content {{ padding: 32px 40px; }}
        .section {{
            margin-bottom: 40px;
        }}
        .section h2 {{
            font-size: 18px;
            font-weight: 600;
            margin-bottom: 16px;
            padding-bottom: 8px;
            border-bottom: 2px solid #e0e0e0;
        }}
        table {{
            width: 100%;
            border-collapse: collapse;
            font-size: 13px;
        }}
        th {{
            text-align: left;
            padding: 12px;
            background: #f8f9fa;
            font-weight: 600;
            border-bottom: 1px solid #e0e0e0;
        }}
        td {{
            padding: 10px 12px;
            border-bottom: 1px solid #f0f0f0;
        }}
        tr:hover {{ background: #f8f9fa; }}
        .summary-box {{
            background: #f8f9fa;
            border-radius: 8px;
            padding: 16px 20px;
            margin-bottom: 24px;
        }}
        .summary-grid {{
            display: grid;
            grid-template-columns: repeat(3, 1fr);
            gap: 20px;
        }}
        .summary-item {{
            text-align: center;
        }}
        .summary-item .label {{ font-size: 11px; color: #666; text-transform: uppercase; margin-bottom: 4px; }}
        .summary-item .value {{ font-size: 18px; font-weight: 600; }}
        .footer {{
            background: #f8f9fa;
            padding: 20px 40px;
            text-align: center;
            font-size: 11px;
            color: #999;
            border-top: 1px solid #e0e0e0;
        }}
        @media (max-width: 768px) {{
            .scorecard {{ grid-template-columns: repeat(2, 1fr); }}
            .summary-grid {{ grid-template-columns: 1fr; }}
            .content, .header, .scorecard {{ padding-left: 20px; padding-right: 20px; }}
        }}
    </style>
</head>
<body>
<div class="container">
    <div class="header">
        <h1>Data Quality Report</h1>
        <div class="meta">Retail Analytics Platform — Mart Schema Validation</div>
        <div class="meta">Generated: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}</div>
    </div>
    
    <div class="scorecard">
        <div class="score {overall.lower()}">
            <div class="value">{overall}</div>
            <div class="label">Overall Status</div>
        </div>
        <div class="score pass">
            <div class="value">{pass_count}</div>
            <div class="label">Passed</div>
        </div>
        <div class="score warn">
            <div class="value">{warn_count}</div>
            <div class="label">Warnings</div>
        </div>
        <div class="score fail">
            <div class="value">{fail_count}</div>
            <div class="label">Failed</div>
        </div>
    </div>
    
    <div class="content">
        <div class="summary-box">
            <div class="summary-grid">
                <div class="summary-item">
                    <div class="label">Sales Date Range</div>
                    <div class="value">{dr['min_date']} → {dr['max_date']}</div>
                </div>
                <div class="summary-item">
                    <div class="label">Years Covered</div>
                    <div class="value">{dr['years_covered']}</div>
                </div>
                <div class="summary-item">
                    <div class="label">Future Dates</div>
                    <div class="value">{dr['future_dates']}</div>
                </div>
            </div>
        </div>
        
        <div class="section">
            <h2>📊 Row Counts</h2>
            {_df_to_html(rc)}
        </div>
        
        <div class="section">
            <h2>🔍 Null Percentages</h2>
            {_df_to_html(nulls)}
        </div>
        
        <div class="section">
            <h2>🔗 Referential Integrity</h2>
            {_df_to_html(orphans)}
        </div>
        
        <div class="section">
            <h2>💰 Revenue Cross-Check</h2>
            <table>
                <thead><tr><th>Metric</th><th>Value</th></tr></thead>
                <tbody>
                    <tr><td>Mart Revenue (FactSales)</td><td>{rev['mart_revenue']}</td></tr>
                    <tr><td>Staging Revenue (SalesOrderHeader)</td><td>{rev['staging_revenue']}</td></tr>
                    <tr><td>Difference</td><td>{rev['diff_percent']}</td></tr>
                    <tr><td>Status</td><td>{_status_badge(rev['status'])}</td></tr>
                    <tr><td colspan="2" style="color:#666; font-size:12px;">{rev['note']}</td></tr>
                </tbody>
            </table>
        </div>
    </div>
    
    <div class="footer">
        Generated by retail-analytics DQ pipeline v2.0 | Database: AdventureWorks2022
    </div>
</div>
</body>
</html>"""


# ============================================================================
# Main Entry Point
# ============================================================================

def run_dq_report() -> dict:
    """
    Execute all data quality checks and generate HTML report.
    
    Returns:
        Dictionary containing all check results
        
    Example:
        results = run_dq_report()
        if results["overall_status"] == "FAIL" and FAIL_ON_DQ_FAIL:
            sys.exit(1)
    """
    logger.info("")
    logger.info("█" * 60)
    logger.info("DATA QUALITY REPORT")
    logger.info("█" * 60)
    
    results = {}
    
    # Run all checks
    results["row_counts"] = check_row_counts()
    results["null_percentages"] = check_null_percentages()
    results["orphaned_rows"] = check_orphaned_rows()
    results["date_range"] = check_date_range()
    results["revenue"] = check_revenue_consistency()
    
    # Calculate overall status
    all_passed = True
    has_warnings = False
    
    for df in [results["row_counts"], results["null_percentages"], results["orphaned_rows"]]:
        if "Status" in df.columns:
            if (df["Status"] == "FAIL").any():
                all_passed = False
            if (df["Status"] == "WARN").any():
                has_warnings = True
    
    if results["date_range"]["status"] == "FAIL":
        all_passed = False
    elif results["date_range"]["status"] == "WARN":
        has_warnings = True
    
    if results["revenue"]["status"] == "FAIL":
        all_passed = False
    elif results["revenue"]["status"] == "WARN":
        has_warnings = True
    
    results["overall_status"] = "FAIL" if not all_passed else ("WARN" if has_warnings else "PASS")
    
    # Generate HTML report
    html = generate_html_report(results)
    output_path = REPORTS_DIR / "dq_report.html"
    output_path.write_text(html, encoding="utf-8")
    
    logger.info("-" * 60)
    logger.info(f"Report saved: {output_path}")
    logger.info(f"Overall Status: {results['overall_status']}")
    logger.info("-" * 60)
    
    return results


if __name__ == "__main__":
    run_dq_report()