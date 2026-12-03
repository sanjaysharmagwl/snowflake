"""Week 6, lab 7 - a small cost report with Snowpark.

Run from the repo root:  python week-06-performance-capstone/exercises.py
"""
import os

from dotenv import load_dotenv
from snowflake.snowpark import DataFrame, Session
from snowflake.snowpark import functions as F

load_dotenv()

METERING = "SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY"
QUERIES = "SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY"


def credits_by_day(session: Session, days: int = 14) -> DataFrame:
    """WAREHOUSE_NAME, USAGE_DATE, CREDITS for the last `days` days."""
    # TODO: filter METERING on START_TIME, group by warehouse and date, sum CREDITS_USED.
    raise NotImplementedError


def slowest_queries(session: Session, days: int = 7, limit: int = 10) -> DataFrame:
    """The longest-running queries: text (first 80 chars), warehouse, seconds, pruning ratio."""
    # TODO: filter QUERIES on START_TIME, add SECONDS and a SCAN_RATIO column
    #       (PARTITIONS_SCANNED / PARTITIONS_TOTAL, NULL when total is 0), sort, limit.
    raise NotImplementedError


if __name__ == "__main__":
    name = os.getenv("SNOWFLAKE_CONNECTION_NAME", "learn")
    session = Session.builder.config("connection_name", name).create()
    try:
        credits_by_day(session).show(50)
        slowest_queries(session).show()
        # TODO: print the total credits for the period and the single most
        #       expensive day. Which lab caused it?
    finally:
        session.close()
