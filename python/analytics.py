"""
analytics.py — Product ABC Classification and Customer Segmentation.

This module performs two key analytical tasks:
    1. ABC Classification (Pareto analysis) on products by revenue
    2. Customer segmentation using RFM scores + K-means clustering

Output tables:
    - Mart.ProductABC: Products classified as A (70%), B (20%), or C (10%)
    - Mart.CustomerSegments: Customers segmented into Champions, Loyal, At Risk, Lost

Dependencies:
    - pandas, numpy, scikit-learn
    - SQL Server with Mart schema populated
"""

import pandas as pd
import numpy as np
from typing import Optional
from sklearn.cluster import KMeans
from sklearn.preprocessing import StandardScaler

from utils import fetch_dataframe, write_table, logger
from config import ABC_THRESHOLDS, N_CLUSTERS_RANGE, RANDOM_STATE


# ============================================================================
# ABC Classification
# ============================================================================

def abc_classification() -> Optional[pd.DataFrame]:
    """
    Classify products into A/B/C tiers based on cumulative revenue contribution.
    
    Methodology:
        - A products: top 70% of cumulative revenue (vital few)
        - B products: next 20% of cumulative revenue (important)
        - C products: bottom 10% of cumulative revenue (trivial many)
    
    Returns:
        DataFrame with product classification, or None if no data
        
    Output columns:
        ProductSk, ProductId, ProductName, ProductCategory,
        TotalRevenue, TotalCost, GrossMarginPct, UnitsSold, OrderCount,
        RevenueShare, CumulativeShare, ABCClass
    """
    logger.info("=" * 60)
    logger.info("ABC Product Classification")
    logger.info("=" * 60)
    
    sql = """
    SELECT 
        dp.ProductSk,
        dp.ProductId,
        dp.ProductName,
        dp.ProductCategory,
        SUM(fs.LineTotal) AS TotalRevenue,
        SUM(fs.CostTotal) AS TotalCost,
        SUM(fs.OrderQty) AS UnitsSold,
        COUNT(DISTINCT fs.SalesOrderId) AS OrderCount
    FROM Mart.FactSales fs
    INNER JOIN Mart.DimProduct dp ON fs.ProductSk = dp.ProductSk
    GROUP BY dp.ProductSk, dp.ProductId, dp.ProductName, dp.ProductCategory
    ORDER BY TotalRevenue DESC
    """
    
    df = fetch_dataframe(sql)
    
    if df.empty:
        logger.warning("No sales data found. Skipping ABC classification.")
        return None
    
    logger.info(f"Processing {len(df):,} products")
    
    # Calculate cumulative revenue share
    total_revenue = df["TotalRevenue"].sum()
    df["RevenueShare"] = (df["TotalRevenue"] / total_revenue * 100).round(2)
    df["CumulativeShare"] = df["RevenueShare"].cumsum()
    
    # Assign ABC classes
    a_threshold = ABC_THRESHOLDS["A"] * 100  # 70%
    b_threshold = ABC_THRESHOLDS["B"] * 100  # 90%
    
    df["ABCClass"] = np.where(
        df["CumulativeShare"] <= a_threshold, "A",
        np.where(df["CumulativeShare"] <= b_threshold, "B", "C")
    )
    
    # Calculate gross margin percentage
    df["GrossMarginPct"] = (
        (df["TotalRevenue"] - df["TotalCost"]) / df["TotalRevenue"] * 100
    ).round(2)
    
    # Prepare output
    result = df[[
        "ProductSk", "ProductId", "ProductName", "ProductCategory",
        "TotalRevenue", "TotalCost", "GrossMarginPct", "UnitsSold",
        "OrderCount", "RevenueShare", "CumulativeShare", "ABCClass"
    ]]
    
    # Log summary
    counts = result["ABCClass"].value_counts().to_dict()
    logger.info(f"Classification complete:")
    logger.info(f"  A: {counts.get('A', 0):,} products ({counts.get('A', 0)/len(result)*100:.1f}%)")
    logger.info(f"  B: {counts.get('B', 0):,} products ({counts.get('B', 0)/len(result)*100:.1f}%)")
    logger.info(f"  C: {counts.get('C', 0):,} products ({counts.get('C', 0)/len(result)*100:.1f}%)")
    
    return result


# ============================================================================
# Customer Segmentation
# ============================================================================

def _build_rfm_dataframe() -> pd.DataFrame:
    """
    Build RFM (Recency, Frequency, Monetary) dataset from fact tables.
    
    Returns:
        DataFrame with CustomerSk, CustomerName, RecencyDays, Frequency,
        Monetary, RecencyScore, FrequencyScore, MonetaryScore
    """
    sql = """
    WITH CustomerSales AS (
        SELECT 
            fs.CustomerSk,
            dc.CustomerName,
            MAX(dd.FullDate) AS LastPurchaseDate,
            COUNT(DISTINCT fs.SalesOrderId) AS Frequency,
            SUM(fs.LineTotal) AS Monetary
        FROM Mart.FactSales fs
        INNER JOIN Mart.DimDate dd ON fs.DateKey = dd.DateKey
        INNER JOIN Mart.DimCustomer dc ON fs.CustomerSk = dc.CustomerSk
        GROUP BY fs.CustomerSk, dc.CustomerName
    ),
    MaxDate AS (
        SELECT MAX(FullDate) AS MaxDate FROM Mart.DimDate
    )
    SELECT 
        cs.CustomerSk,
        cs.CustomerName,
        DATEDIFF(DAY, cs.LastPurchaseDate, md.MaxDate) AS RecencyDays,
        cs.Frequency,
        cs.Monetary,
        NTILE(5) OVER (ORDER BY DATEDIFF(DAY, cs.LastPurchaseDate, md.MaxDate) ASC) AS RecencyScore,
        NTILE(5) OVER (ORDER BY cs.Frequency DESC) AS FrequencyScore,
        NTILE(5) OVER (ORDER BY cs.Monetary DESC) AS MonetaryScore
    FROM CustomerSales cs
    CROSS JOIN MaxDate md
    """
    return fetch_dataframe(sql)


def _find_optimal_k(scaled_features: np.ndarray, k_range: range) -> int:
    """
    Find optimal number of clusters using silhouette score.
    
    Args:
        scaled_features: Standardized feature matrix
        k_range: Range of k values to evaluate
        
    Returns:
        Optimal k value (highest silhouette score)
    """
    from sklearn.metrics import silhouette_score
    
    best_k = k_range.start
    best_score = -1.0
    
    logger.info("  Evaluating cluster counts:")
    
    for k in k_range:
        kmeans = KMeans(n_clusters=k, random_state=RANDOM_STATE, n_init=10)
        labels = kmeans.fit_predict(scaled_features)
        
        # Silhouette score requires at least 2 clusters
        if k > 1:
            score = silhouette_score(scaled_features, labels)
            logger.info(f"    k={k}: silhouette={score:.4f}, inertia={kmeans.inertia_:,.0f}")
            if score > best_score:
                best_score = score
                best_k = k
        else:
            logger.info(f"    k={k}: inertia={kmeans.inertia_:,.0f}")
    
    logger.info(f"  Selected k={best_k} (silhouette={best_score:.4f})")
    return best_k


def _assign_segment_labels(df: pd.DataFrame, k: int) -> pd.DataFrame:
    """
    Assign business-friendly segment names based on cluster Monetary averages.
    
    Args:
        df: DataFrame with 'Cluster' and 'Monetary' columns
        k: Number of clusters
        
    Returns:
        DataFrame with 'Segment' column added
    """
    # Higher monetary value = higher tier customer
    cluster_monetary = df.groupby("Cluster")["Monetary"].mean().sort_values(ascending=False)
    
    # Segment labels in order of descending monetary value
    labels = ["Champions", "Loyal", "At Risk", "Lost", "Hibernating"]
    segment_map = {
        cluster: labels[i] if i < len(labels) else f"Segment_{cluster}"
        for i, cluster in enumerate(cluster_monetary.index)
    }
    
    df["Segment"] = df["Cluster"].map(segment_map)
    return df


def customer_segmentation() -> Optional[pd.DataFrame]:
    """
    Perform customer segmentation using RFM scores and K-means clustering.
    
    Methodology:
        1. Calculate Recency, Frequency, Monetary scores (1-5 scale)
        2. Standardize features
        3. Apply K-means clustering (optimal k determined via silhouette score)
        4. Label segments by monetary value (Champions → Lost)
    
    Returns:
        DataFrame with customer segments, or None if no data
        
    Output columns:
        CustomerSk, CustomerName, RecencyDays, Frequency, Monetary,
        RecencyScore, FrequencyScore, MonetaryScore, Cluster, Segment
    """
    logger.info("=" * 60)
    logger.info("Customer Segmentation (RFM + K-Means)")
    logger.info("=" * 60)
    
    # Build RFM dataset
    df = _build_rfm_dataframe()
    
    if df.empty:
        logger.warning("No customer sales data found. Skipping segmentation.")
        return None
    
    logger.info(f"Processing {len(df):,} customers")
    
    # Prepare features (RFM scores)
    features = df[["RecencyScore", "FrequencyScore", "MonetaryScore"]].copy()
    
    # Standardize
    scaler = StandardScaler()
    scaled_features = scaler.fit_transform(features)
    
    # Find optimal k (2-6 range)
    optimal_k = _find_optimal_k(scaled_features, N_CLUSTERS_RANGE)
    
    # Apply clustering
    kmeans = KMeans(n_clusters=optimal_k, random_state=RANDOM_STATE, n_init=10)
    df["Cluster"] = kmeans.fit_predict(scaled_features)
    
    # Assign business labels
    df = _assign_segment_labels(df, optimal_k)
    
    # Prepare output
    result = df[[
        "CustomerSk", "CustomerName", "RecencyDays", "Frequency", "Monetary",
        "RecencyScore", "FrequencyScore", "MonetaryScore", "Cluster", "Segment"
    ]]
    
    # Log segment distribution
    segment_counts = result["Segment"].value_counts().to_dict()
    logger.info("Segmentation complete:")
    for segment, count in segment_counts.items():
        pct = count / len(result) * 100
        logger.info(f"  {segment}: {count:,} customers ({pct:.1f}%)")
    
    return result


# ============================================================================
# Main Entry Point
# ============================================================================

def run_analytics() -> dict:
    """
    Execute both ABC classification and customer segmentation.
    
    Returns:
        Dictionary with execution status and row counts
        
    Example:
        result = run_analytics()
        print(result["abc_rows"])  # Number of products classified
    """
    logger.info("")
    logger.info("█" * 60)
    logger.info("ANALYTICS PIPELINE")
    logger.info("█" * 60)
    
    result = {"abc_rows": 0, "segmentation_rows": 0, "abc_status": "skipped", "segmentation_status": "skipped"}
    
    # ABC Classification
    try:
        abc_df = abc_classification()
        if abc_df is not None:
            write_table(abc_df, "ProductABC", if_exists="replace")
            result["abc_rows"] = len(abc_df)
            result["abc_status"] = "success"
    except Exception as e:
        logger.error(f"ABC classification failed: {e}")
        result["abc_status"] = f"failed: {e}"
    
    # Customer Segmentation
    try:
        seg_df = customer_segmentation()
        if seg_df is not None:
            write_table(seg_df, "CustomerSegments", if_exists="replace")
            result["segmentation_rows"] = len(seg_df)
            result["segmentation_status"] = "success"
    except Exception as e:
        logger.error(f"Customer segmentation failed: {e}")
        result["segmentation_status"] = f"failed: {e}"
    
    # Summary
    logger.info("-" * 60)
    logger.info("Analytics Pipeline Summary:")
    logger.info(f"  ProductABC: {result['abc_rows']:,} rows → {result['abc_status']}")
    logger.info(f"  CustomerSegments: {result['segmentation_rows']:,} rows → {result['segmentation_status']}")
    logger.info("-" * 60)
    
    return result


if __name__ == "__main__":
    run_analytics()