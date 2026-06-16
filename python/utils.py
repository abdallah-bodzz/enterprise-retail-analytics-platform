"""
utils.py — Database utilities, logging setup, and shared helpers.

Provides:
    - Configured logger with file + console output
    - SQLAlchemy engine singleton (connection pooling)
    - PyODBC connection for DDL operations
    - pandas DataFrame to SQL Server writer with error handling
    - Query helpers with retry logic
"""

import logging
import time
import functools
from typing import Optional, Any
import pyodbc
import pandas as pd
from sqlalchemy import create_engine, text
from sqlalchemy.engine import Engine

from config import (
    ODBC_CONNECTION_STRING,
    SQLALCHEMY_URL,
    LOGS_DIR,
    LOG_LEVEL,
    LOG_FORMAT,
    LOG_DATE_FORMAT,
)

# ============================================================================
# Logger Setup
# ============================================================================

def _setup_logger() -> logging.Logger:
    """Configure and return a logger with file and console handlers."""
    log_file = LOGS_DIR / "pipeline.log"
    
    logging.basicConfig(
        level=getattr(logging, LOG_LEVEL),
        format=LOG_FORMAT,
        datefmt=LOG_DATE_FORMAT,
        handlers=[
            logging.FileHandler(log_file, encoding="utf-8"),
            logging.StreamHandler(),
        ],
    )
    return logging.getLogger("retail_analytics")

logger = _setup_logger()

# ============================================================================
# SQLAlchemy Engine (Singleton)
# ============================================================================

_engine: Optional[Engine] = None

def get_engine() -> Engine:
    """
    Return the shared SQLAlchemy engine instance.
    
    The engine is created once and reused across all calls.
    Connection pooling is enabled by default.
    
    Returns:
        SQLAlchemy Engine object
        
    Example:
        engine = get_engine()
        with engine.connect() as conn:
            result = conn.execute(text("SELECT 1"))
    """
    global _engine
    if _engine is None:
        logger.debug("Creating SQLAlchemy engine")
        _engine = create_engine(
            SQLALCHEMY_URL,
            fast_executemany=True,
            pool_pre_ping=True,  # Verify connections before using
            pool_recycle=3600,   # Recycle connections every hour
        )
    return _engine

def dispose_engine() -> None:
    """Dispose of the engine and close all connections. Use at application exit."""
    global _engine
    if _engine is not None:
        logger.debug("Disposing SQLAlchemy engine")
        _engine.dispose()
        _engine = None

# ============================================================================
# PyODBC Connection (for DDL)
# ============================================================================

def get_connection() -> pyodbc.Connection:
    """
    Return a raw pyodbc connection for DDL operations.
    
    Caller is responsible for closing the connection.
    
    Returns:
        PyODBC Connection object
        
    Raises:
        pyodbc.Error: If connection fails
        
    Example:
        conn = get_connection()
        try:
            cursor = conn.cursor()
            cursor.execute("TRUNCATE TABLE Staging.Temp")
            conn.commit()
        finally:
            conn.close()
    """
    try:
        return pyodbc.connect(ODBC_CONNECTION_STRING, timeout=30)
    except pyodbc.Error as e:
        logger.error(f"Database connection failed: {e}")
        raise

# ============================================================================
# Retry Decorator
# ============================================================================

def retry_on_failure(max_attempts: int = 3, delay_seconds: float = 1.0):
    """
    Decorator to retry database operations on transient failures.
    
    Args:
        max_attempts: Number of retry attempts
        delay_seconds: Delay between retries (exponential backoff applied)
    """
    def decorator(func):
        @functools.wraps(func)
        def wrapper(*args, **kwargs):
            last_exception = None
            for attempt in range(max_attempts):
                try:
                    return func(*args, **kwargs)
                except Exception as e:
                    last_exception = e
                    if attempt < max_attempts - 1:
                        wait_time = delay_seconds * (2 ** attempt)
                        logger.warning(
                            f"{func.__name__} failed (attempt {attempt + 1}/{max_attempts}): {e}. "
                            f"Retrying in {wait_time}s..."
                        )
                        time.sleep(wait_time)
                    else:
                        logger.error(f"{func.__name__} failed after {max_attempts} attempts")
            raise last_exception
        return wrapper
    return decorator

# ============================================================================
# Query Helpers
# ============================================================================

@retry_on_failure(max_attempts=3, delay_seconds=0.5)
def fetch_dataframe(sql: str, params: Optional[dict] = None) -> pd.DataFrame:
    """
    Execute a SELECT query and return results as a DataFrame.
    
    Args:
        sql: SQL query string (can contain named placeholders)
        params: Optional dictionary of parameters for parameterized queries
        
    Returns:
        pandas DataFrame with query results
        
    Raises:
        Exception: If query execution fails
        
    Example:
        df = fetch_dataframe("SELECT * FROM Mart.FactSales WHERE DateKey > :date", {"date": 20240101})
    """
    engine = get_engine()
    try:
        with engine.connect() as conn:
            if params:
                return pd.read_sql(text(sql), conn, params=params)
            return pd.read_sql(text(sql), conn)
    except Exception as e:
        logger.error(f"fetch_dataframe failed: {e}\nSQL: {sql[:500]}")
        raise


def scalar_query(sql: str) -> Optional[Any]:
    """
    Execute a query that returns a single scalar value.
    
    Args:
        sql: SQL query that returns one row, one column
        
    Returns:
        Scalar value, or None if no rows or NULL
        
    Example:
        count = scalar_query("SELECT COUNT(*) FROM Mart.FactSales") or 0
    """
    df = fetch_dataframe(sql)
    if df.empty:
        return None
    val = df.iloc[0, 0]
    if val is None or (isinstance(val, float) and pd.isna(val)):
        return None
    return val


def execute_ddl(sql: str) -> None:
    """
    Execute DDL or DML (CREATE, DROP, INSERT, UPDATE, DELETE).
    
    Commits automatically. Does not return rows.
    
    Args:
        sql: SQL statement to execute
        
    Raises:
        Exception: If execution fails (rollback performed)
    """
    conn = get_connection()
    try:
        cursor = conn.cursor()
        cursor.execute(sql)
        conn.commit()
        logger.debug(f"DDL executed successfully: {sql[:100]}...")
    except Exception as e:
        conn.rollback()
        logger.error(f"execute_ddl failed: {e}\nSQL: {sql[:500]}")
        raise
    finally:
        conn.close()


def write_table(
    df: pd.DataFrame,
    table_name: str,
    schema: str = "Mart",
    if_exists: str = "replace",
    chunksize: int = 1000,
) -> None:
    """
    Write a DataFrame to a SQL Server table.
    
    Args:
        df: DataFrame to write
        table_name: Target table name
        schema: Target schema (default: Mart)
        if_exists: How to behave if table exists ('replace', 'append', 'fail')
        chunksize: Rows per batch for bulk insert
        
    Raises:
        ValueError: If if_exists is invalid
        Exception: If write fails
    """
    valid_options = {"replace", "append", "fail"}
    if if_exists not in valid_options:
        raise ValueError(f"if_exists must be one of {valid_options}, got '{if_exists}'")
    
    if df.empty:
        logger.warning(f"write_table called with empty DataFrame — skipping {schema}.{table_name}")
        return
    
    engine = get_engine()
    try:
        df.to_sql(
            name=table_name,
            con=engine,
            schema=schema,
            if_exists=if_exists,
            index=False,
            chunksize=chunksize,
            method="multi",  # Use multi-row INSERT for better performance
        )
        logger.info(f"✓ {len(df):,} rows written to {schema}.{table_name}")
    except Exception as e:
        logger.error(f"write_table failed for {schema}.{table_name}: {e}")
        raise


def table_exists(schema: str, table_name: str) -> bool:
    """
    Check if a table exists in the database.
    
    Args:
        schema: Schema name
        table_name: Table name
        
    Returns:
        True if table exists, False otherwise
    """
    sql = """
    SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES 
    WHERE TABLE_SCHEMA = :schema AND TABLE_NAME = :table_name
    """
    result = scalar_query(sql.replace(":schema", f"'{schema}'").replace(":table_name", f"'{table_name}'"))
    return result > 0 if result else False