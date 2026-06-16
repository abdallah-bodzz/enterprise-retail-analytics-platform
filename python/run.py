#!/usr/bin/env python3
"""
run.py — Main entry point for the Retail Analytics Python layer.

This script orchestrates the analytics pipeline:
    1. Product ABC classification
    2. Customer segmentation (RFM + K-means)
    3. Data quality validation with HTML report

Usage:
    python run.py
    python run.py --skip-analytics
    python run.py --skip-dq
    python run.py --fail-fast

Environment Variables:
    DB_SERVER      : SQL Server host (default: localhost)
    DB_NAME        : Database name (default: AdventureWorks2022)
    LOG_LEVEL      : DEBUG, INFO, WARNING, ERROR (default: INFO)
    FAIL_ON_DQ_FAIL: true/false — exit with code 1 on DQ failure (default: false)

Examples:
    # Normal run
    python run.py

    # Run only DQ checks, skip analytics
    python run.py --skip-analytics

    # Exit with error if DQ checks fail (for CI/CD)
    FAIL_ON_DQ_FAIL=true python run.py
"""

import sys
import argparse
from pathlib import Path

# Add parent directory to path for module imports
sys.path.insert(0, str(Path(__file__).parent))

from utils import logger, dispose_engine
from analytics import run_analytics
from dq_report import run_dq_report
from config import FAIL_ON_DQ_FAIL


def parse_arguments() -> argparse.Namespace:
    """Parse command-line arguments."""
    parser = argparse.ArgumentParser(
        description="Retail Analytics Pipeline — ABC Classification, Segmentation, DQ Reporting",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
    python run.py                     # Run everything
    python run.py --skip-analytics    # DQ report only
    python run.py --skip-dq           # Analytics only
        """
    )
    parser.add_argument(
        "--skip-analytics",
        action="store_true",
        help="Skip ABC classification and customer segmentation"
    )
    parser.add_argument(
        "--skip-dq",
        action="store_true",
        help="Skip data quality report generation"
    )
    return parser.parse_args()


def main() -> int:
    """
    Main execution function.
    
    Returns:
        Exit code (0 = success, 1 = failure)
    """
    logger.info("=" * 70)
    logger.info("RETAIL ANALYTICS PLATFORM — PYTHON LAYER")
    logger.info("=" * 70)
    logger.info(f"Fail-fast on DQ failure: {FAIL_ON_DQ_FAIL}")
    logger.info("")
    
    args = parse_arguments()
    exit_code = 0
    
    try:
        # Run analytics (ABC + segmentation)
        if not args.skip_analytics:
            analytics_result = run_analytics()
            # Analytics failures are logged but don't cause exit unless critical
            if analytics_result.get("abc_status") == "failed" and analytics_result.get("segmentation_status") == "failed":
                logger.error("Both analytics components failed — pipeline may be incomplete")
                # Don't exit here, still run DQ to assess data state
        
        # Run DQ report
        if not args.skip_dq:
            dq_result = run_dq_report()
            
            if dq_result["overall_status"] == "FAIL" and FAIL_ON_DQ_FAIL:
                logger.error("Data quality checks FAILED and --fail-fast is enabled")
                exit_code = 1
            elif dq_result["overall_status"] == "FAIL":
                logger.warning("Data quality checks FAILED (continuing due to fail-fast=false)")
            elif dq_result["overall_status"] == "WARN":
                logger.warning("Data quality checks completed with WARNINGS")
            else:
                logger.info("Data quality checks PASSED")
        
    except KeyboardInterrupt:
        logger.warning("Pipeline interrupted by user")
        exit_code = 130
    except Exception as e:
        logger.error(f"Pipeline failed with unhandled exception: {e}")
        import traceback
        logger.error(traceback.format_exc())
        exit_code = 1
    finally:
        # Clean up database connections
        dispose_engine()
    
    logger.info("")
    logger.info("=" * 70)
    logger.info(f"Pipeline finished with exit code {exit_code}")
    logger.info("=" * 70)
    
    return exit_code


if __name__ == "__main__":
    sys.exit(main())