# Python Layer Technical Guide

## Retail Analytics Platform — Data Quality & Advanced Analytics Module

| **Version** | 2.0.0 |
| **Last Updated** | June 2026 |
| **Status** | Production Ready |
| **Python Version** | 3.11+ |
| **License** | MIT |

---

## 1. Overview

The Python layer serves as the advanced analytics and data quality validation component of the Retail Analytics Platform. Unlike traditional ETL pipelines that run continuously, this module is designed for **one-time execution** after the SQL Server data warehouse has been built.

### 1.1 What It Does

| Component | Description | Output |
|-----------|-------------|--------|
| **ABC Classification** | Pareto analysis of products by revenue contribution (A = top 70%, B = next 20%, C = bottom 10%) | `Mart.ProductABC` table |
| **Customer Segmentation** | RFM scoring + K-means clustering to identify customer tiers (Champions, Loyal, At Risk, Lost) | `Mart.CustomerSegments` table |
| **Data Quality Report** | Validates row counts, null percentages, referential integrity, date ranges, and revenue consistency | `reports/dq_report.html` |

### 1.2 What It Does NOT Do

- Does **not** perform incremental ETL (the SQL layer handles all data movement)
- Does **not** connect to Odoo or external APIs (this was scoped out of Phase 1)
- Does **not** run on a schedule (designed for manual execution after warehouse builds)

### 1.3 Architecture Context

```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│   SQL Server    │────▶│   Python Layer  │────▶│   Power BI      │
│   (Mart Schema) │     │   (This module) │     │   (Dashboards)  │
└─────────────────┘     └─────────────────┘     └─────────────────┘
                                │
                                ▼
                        ┌─────────────────┐
                        │  HTML Reports   │
                        │  (Documentation)│
                        └─────────────────┘
```

---

## 2. Module Structure

```
python/
├── __init__.py              # Package metadata (version, author)
├── run.py                   # Main entry point with CLI arguments
├── config.py                # Configuration (DB, paths, thresholds)
├── utils.py                 # Database helpers, logging, decorators
├── analytics.py             # ABC classification + K-means segmentation
├── dq_report.py             # Data quality validation + HTML report
└── logs/                    # Created at runtime
    └── pipeline.log         # Execution logs
```

### 2.1 File Descriptions

| File | Lines | Responsibility |
|------|-------|----------------|
| `__init__.py` | 18 | Package initialization and versioning |
| `config.py` | 120 | Centralized configuration with environment variable overrides |
| `utils.py` | 230 | Database connection pooling, logging, retry logic, DataFrame helpers |
| `analytics.py` | 280 | Business logic for ABC classification and customer segmentation |
| `dq_report.py` | 400 | Five independent data quality checks + HTML report generator |
| `run.py` | 110 | Orchestration, CLI parsing, error handling, exit codes |

---

## 3. Installation

### 3.1 Prerequisites

- Python 3.11 or higher
- SQL Server 2022 with AdventureWorks2022 database restored
- ODBC Driver 17 for SQL Server ([download](https://docs.microsoft.com/en-us/sql/connect/odbc/download-odbc-driver-for-sql-server))

### 3.2 Setup

```bash
# Navigate to project root
cd enterprise-retail-analytics-platform

# Create virtual environment (recommended)
python -m venv venv
source venv/bin/activate      # Linux/macOS
venv\Scripts\activate         # Windows

# Install dependencies
pip install -r requirements.txt
```

### 3.3 Dependencies

```
pyodbc>=5.1.0          # SQL Server connection
sqlalchemy>=2.0.0      # ORM and connection pooling
pandas>=2.0.0          # Data manipulation
numpy>=1.25.0          # Numerical operations
scikit-learn>=1.3.0    # K-means clustering
```

---

## 4. Configuration

All settings are managed in `config.py` and can be overridden via environment variables.

### 4.1 Database Configuration

| Environment Variable | Default | Description |
|----------------------|---------|-------------|
| `DB_SERVER` | `localhost` | SQL Server hostname |
| `DB_NAME` | `AdventureWorks2022` | Target database |
| `DB_DRIVER` | `ODBC Driver 17 for SQL Server` | ODBC driver name |
| `DB_TRUSTED` | `yes` | Use Windows Authentication |

**Example override:**
```bash
export DB_SERVER="production-sql.company.com"
export DB_NAME="AdventureWorks2022"
python run.py
```

### 4.2 Pipeline Behavior

| Environment Variable | Default | Description |
|----------------------|---------|-------------|
| `LOG_LEVEL` | `INFO` | DEBUG, INFO, WARNING, ERROR |
| `FAIL_ON_DQ_FAIL` | `false` | Exit with code 1 if DQ checks fail |

### 4.3 Analytics Thresholds

| Parameter | Default | Description |
|-----------|---------|-------------|
| `ABC_THRESHOLDS` | `{"A": 0.70, "B": 0.90}` | Cumulative revenue cutoffs |
| `N_CLUSTERS_RANGE` | `range(2, 7)` | K values to evaluate for K-means |
| `RANDOM_STATE` | `42` | Reproducibility seed |

### 4.4 Data Quality Thresholds

| Parameter | Default | Description |
|-----------|---------|-------------|
| `null_warn_pct` | `5.0` | Warn if null% exceeds this |
| `null_fail_pct` | `20.0` | Fail if null% exceeds this |
| `orphan_fail` | `0` | Fail if any orphaned rows exist |
| `revenue_diff_warn_pct` | `5.0` | Warn if Mart vs Staging diff > 5% |

---

## 5. Execution

### 5.1 Basic Usage

```bash
cd python
python run.py
```

### 5.2 Command-Line Arguments

| Argument | Description |
|----------|-------------|
| `--skip-analytics` | Skip ABC classification and customer segmentation |
| `--skip-dq` | Skip data quality report generation |

**Examples:**
```bash
# Run everything
python run.py

# Run only DQ checks (no analytics)
python run.py --skip-analytics

# Run only analytics (no DQ)
python run.py --skip-dq

# Run with DQ failures causing exit (CI/CD use)
FAIL_ON_DQ_FAIL=true python run.py
```

### 5.3 Expected Execution Time

| Dataset Size | Analytics | DQ Report | Total |
|--------------|-----------|-----------|-------|
| ~120k sales rows | 15-30 seconds | 5-10 seconds | 20-40 seconds |

---

## 6. Outputs

### 6.1 Database Tables

#### `Mart.ProductABC`

| Column | Type | Description |
|--------|------|-------------|
| `ProductSk` | INT | Surrogate key (FK to DimProduct) |
| `ProductId` | INT | Business key |
| `ProductName` | NVARCHAR(50) | Product description |
| `ProductCategory` | NVARCHAR(50) | Category hierarchy |
| `TotalRevenue` | MONEY | Lifetime revenue |
| `TotalCost` | MONEY | Lifetime COGS |
| `GrossMarginPct` | DECIMAL | Margin percentage |
| `UnitsSold` | INT | Total quantity |
| `OrderCount` | INT | Distinct orders |
| `RevenueShare` | DECIMAL | % of total revenue |
| `CumulativeShare` | DECIMAL | Running total % |
| `ABCClass` | CHAR(1) | A (70%), B (20%), C (10%) |

#### `Mart.CustomerSegments`

| Column | Type | Description |
|--------|------|-------------|
| `CustomerSk` | INT | Surrogate key (FK to DimCustomer) |
| `CustomerName` | VARCHAR(100) | Customer display name |
| `RecencyDays` | INT | Days since last purchase |
| `Frequency` | INT | Number of orders |
| `Monetary` | MONEY | Total spend |
| `RecencyScore` | INT | 1-5 (5 = most recent) |
| `FrequencyScore` | INT | 1-5 (5 = most frequent) |
| `MonetaryScore` | INT | 1-5 (5 = highest spend) |
| `Cluster` | INT | K-means cluster ID |
| `Segment` | VARCHAR(20) | Champions / Loyal / At Risk / Lost |

### 6.2 HTML Report

**Location:** `reports/dq_report.html`

**Sections:**
- Overall status scorecard (PASS/WARN/FAIL)
- Row counts vs expected minimums
- Null percentages on critical columns
- Referential integrity (orphaned fact rows)
- Date range validation (no future dates)
- Revenue cross-check (Mart vs Staging)

**Sample report opening in browser:**
```bash
# After running the pipeline
open reports/dq_report.html      # macOS
start reports/dq_report.html     # Windows
xdg-open reports/dq_report.html  # Linux
```

### 6.3 Logs

**Location:** `python/logs/pipeline.log`

**Log format:**
```
2026-06-16 14:30:22 | retail_analytics | INFO     | Starting Analytics Pipeline
2026-06-16 14:30:22 | retail_analytics | INFO     | ============================================================
2026-06-16 14:30:23 | retail_analytics | INFO     | Processing 504 products
2026-06-16 14:30:23 | retail_analytics | INFO     | Classification complete:
2026-06-16 14:30:23 | retail_analytics | INFO     |   A: 45 products (8.9%)
2026-06-16 14:30:23 | retail_analytics | INFO     |   B: 120 products (23.8%)
2026-06-16 14:30:23 | retail_analytics | INFO     |   C: 339 products (67.3%)
```

---

## 7. Quality Assurance

### 7.1 Error Handling

| Scenario | Behavior |
|----------|----------|
| Database connection failure | Retries 3 times with exponential backoff, then raises exception |
| Missing table in Mart | Logs warning, continues (graceful degradation) |
| Empty DataFrame from query | Skips write operation with warning |
| K-means convergence warning | Silently handled by increasing n_init |
| DQ check fails | Records status, continues other checks |

### 7.2 Idempotency

All write operations use `if_exists="replace"`, making the pipeline safe to re-run. Subsequent executions will overwrite previous results.

### 7.3 Exit Codes

| Code | Meaning |
|------|---------|
| 0 | Success |
| 1 | Pipeline failure (unhandled exception or DQ fail with `FAIL_ON_DQ_FAIL=true`) |
| 130 | User interrupt (Ctrl+C) |

---

## 8. Troubleshooting

### 8.1 Common Issues

| Issue | Likely Cause | Solution |
|-------|--------------|----------|
| `pyodbc.InterfaceError: ('IM002', ...)` | ODBC driver not installed | Install ODBC Driver 17 for SQL Server |
| `ModuleNotFoundError: No module named 'sklearn'` | Missing dependency | `pip install scikit-learn` |
| `Login failed for user` | Authentication issue | Use Windows Auth or set `DB_TRUSTED=no` and add user/password |
| Table not found in Mart | SQL layer not executed | Run all `.sql` files before Python |
| K-means cluster count mismatch | Insufficient distinct customers | Requires at least 10 customers with purchase history |

### 8.2 Debugging

Enable debug logging for detailed output:

```bash
LOG_LEVEL=DEBUG python run.py
```

### 8.3 Testing Individual Components

```bash
# Test database connection only
python -c "from utils import get_engine; print(get_engine())"

# Run only ABC classification
python -c "from analytics import abc_classification; abc_classification()"

# Run only revenue check
python -c "from dq_report import check_revenue_consistency; print(check_revenue_consistency())"
```

---

## 9. Integration with Power BI

After running the Python layer, the following tables become available in the Mart schema for Power BI import:

```sql
-- Verify tables exist
SELECT * FROM Mart.ProductABC;
SELECT * FROM Mart.CustomerSegments;
```

**Recommended Power BI relationships:**

| Table | Relationship | Target |
|-------|--------------|--------|
| `FactSales` → `ProductABC` | Many-to-one on `ProductSk` | Filter sales by ABC class |
| `FactSales` → `CustomerSegments` | Many-to-one on `CustomerSk` | Analyze sales by customer segment |

**Example DAX measure using ABC classification:**
```dax
Revenue by Class = 
CALCULATE(
    SUM(FactSales[LineTotal]),
    ProductABC[ABCClass] = "A"
)
```

---

## 10. Maintenance & Future Enhancements

### 10.1 Scheduled Execution (If Needed)

To run weekly (not required for current scope):

```bash
# Windows Task Scheduler
schtasks /create /tn "RetailAnalytics" /tr "python C:\path\to\python\run.py" /sc weekly

# Linux cron
0 2 * * 1 cd /path/to/project && python python/run.py >> /var/log/analytics.log 2>&1
```

### 10.2 Planned Enhancements for v3.0

| Feature | Description | Priority |
|---------|-------------|----------|
| Docker containerization | Package Python layer as container | Medium |
| Email notifications | Send DQ report via SMTP | Low |
| API endpoint | Expose analytics results via REST | Low |
| Incremental mode | Process only new data since last run | Medium |

---

## 11. Version History

| Version | Date | Changes |
|---------|------|---------|
| 2.0.0 | June 2026 | Complete rewrite for new Mart schema; removed ETL orchestration; added K-means elbow method |
| 1.0.0 | May 2026 | Initial version (deprecated — old schema) |

---

## 12. Contact & Support

| Role | Responsibility |
|------|----------------|
| Data Engineering | Pipeline failures, database connectivity |
| Analytics Team | Threshold adjustments, new segmentation logic |
| DevOps | Environment variables, scheduled execution |

**For issues:** Review `python/logs/pipeline.log` and `reports/dq_report.html` before escalating.

---

*This documentation is maintained alongside the codebase. Last validated against Python layer v2.0.0 and AdventureWorks2022 Mart schema.*
```

---

### Additional Documentation File

If you want a **shorter, executive summary** version for stakeholders, also create:

**`docs/python_layer_executive_summary.md`**

```markdown
# Python Layer — Executive Summary

## Purpose

The Python layer adds two advanced analytics outputs to the Retail Analytics Platform:

1. **Product ABC Classification** — Identifies which products drive 70% of revenue (A-class) vs bottom 10% (C-class)
2. **Customer Segmentation** — Groups customers into Champions, Loyal, At Risk, and Lost segments using RFM scoring + machine learning

## Value to Business

| Output | Business Question Answered |
|--------|---------------------------|
| `ProductABC` | "Which products should we prioritize in marketing and inventory?" |
| `CustomerSegments` | "Which customers are at risk of churning?" |
| `dq_report.html` | "Can we trust the data quality before making decisions?" |

## Execution

```bash
cd python && python run.py
# Runs in < 1 minute, outputs two tables + HTML report
```

## Dependencies

- SQL Server (Mart schema already built)
- Python 3.11+ with pandas, scikit-learn

## Maintenance

Zero ongoing maintenance. Run once after SQL layer changes. No scheduled jobs required.