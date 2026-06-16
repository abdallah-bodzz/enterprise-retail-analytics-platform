"""
config.py — Configuration management for the analytics pipeline.

All settings are centralized here. Environment variables take precedence
over defaults, making this suitable for containerized deployments.

Environment Variables:
    DB_SERVER      : SQL Server host (default: localhost)
    DB_NAME        : Database name (default: AdventureWorks2022)
    DB_DRIVER      : ODBC driver (default: ODBC Driver 17 for SQL Server)
    LOG_LEVEL      : logging level (default: INFO)
    FAIL_ON_DQ_FAIL: if "true", exit with error code when DQ checks fail
"""

import os
import logging
from pathlib import Path

# ============================================================================
# Paths
# ============================================================================

BASE_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = BASE_DIR.parent
REPORTS_DIR = PROJECT_ROOT / "reports"
LOGS_DIR = BASE_DIR / "logs"

# Create directories if they don't exist
REPORTS_DIR.mkdir(parents=True, exist_ok=True)
LOGS_DIR.mkdir(parents=True, exist_ok=True)

# ============================================================================
# Database Configuration
# ============================================================================

DB_CONFIG = {
    "server": os.getenv("DB_SERVER", "localhost"),
    "database": os.getenv("DB_NAME", "AdventureWorks2022"),
    "driver": os.getenv("DB_DRIVER", "ODBC Driver 17 for SQL Server"),
    "trusted_connection": os.getenv("DB_TRUSTED", "yes"),
}

# PyODBC connection string (Windows Authentication)
ODBC_CONNECTION_STRING = (
    f"DRIVER={{{DB_CONFIG['driver']}}};"
    f"SERVER={DB_CONFIG['server']};"
    f"DATABASE={DB_CONFIG['database']};"
    f"Trusted_Connection={DB_CONFIG['trusted_connection']};"
    f"Connection Timeout=30;"
)

# SQLAlchemy URL (for pandas)
SQLALCHEMY_URL = (
    f"mssql+pyodbc://{DB_CONFIG['server']}/{DB_CONFIG['database']}"
    f"?driver={DB_CONFIG['driver'].replace(' ', '+')}"
    f"&trusted_connection=yes"
)

# ============================================================================
# Logging Configuration
# ============================================================================

LOG_LEVEL = os.getenv("LOG_LEVEL", "INFO").upper()
LOG_FORMAT = "%(asctime)s | %(name)s | %(levelname)-8s | %(message)s"
LOG_DATE_FORMAT = "%Y-%m-%d %H:%M:%S"

# ============================================================================
# Analytics Parameters
# ============================================================================

# ABC Classification: A = top X% revenue, B = next Y%
ABC_THRESHOLDS = {"A": 0.70, "B": 0.90}  # 70% / 90% cumulative

# Customer Segmentation
N_CLUSTERS_RANGE = range(2, 7)           # Try k=2 through k=6
RANDOM_STATE = 42                         # Reproducibility

# ============================================================================
# Data Quality Thresholds
# ============================================================================

DQ_THRESHOLDS = {
    "null_warn_pct": 5.0,     # Warn if null% exceeds this
    "null_fail_pct": 20.0,    # Fail if null% exceeds this
    "orphan_fail": 0,         # Fail if any orphaned rows exist
    "revenue_diff_warn_pct": 5.0,  # Warn if Mart vs Staging diff > 5%
}

# Minimum expected row counts (fail if below)
EXPECTED_MIN_ROWS = {
    "DimDate": 5000,
    "DimCustomer": 15000,
    "DimProduct": 500,
    "FactSales": 100000,
    "FactPurchases": 3000,
}

# ============================================================================
# Pipeline Behavior
# ============================================================================

FAIL_ON_DQ_FAIL = os.getenv("FAIL_ON_DQ_FAIL", "false").lower() == "true"