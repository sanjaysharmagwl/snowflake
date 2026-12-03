"""Week 6, lab 7 solutions - a small cost report with Snowpark.

Run from the repo root:  python week-06-performance-capstone/solutions/solutions.py
"""
import os

from dotenv import load_dotenv
from snowflake.snowpark import DataFrame, Session
from snowflake.snowpark import functions as F

load_dotenv()

METERING = "SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY"
QUERIES = "SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY"


def since(days: int):
    return F.dateadd("day", F.lit(-days), F.current_timestamp())


def credits_by_day(session: Session, days: int = 14) -> DataFrame:
    return (
        session.table(METERING)
        .filter(F.col("START_TIME") >= since(days))
        .group_by("WAREHOUSE_NAME", F.to_date("START_TIME").alias("USAGE_DATE"))
        .agg(F.sum("CREDITS_USED").alias("CREDITS"))
        .sort(F.col("USAGE_DATE").desc(), F.col("CREDITS").desc())
    )


def slowest_queries(session: Session, days: int = 7, limit: int = 10) -> DataFrame:
    return (
        session.table(QUERIES)
        .filter(F.col("START_TIME") >= since(days))
        .select(
            F.substring("QUERY_TEXT", 1, 80).alias("QUERY_START"),
            "WAREHOUSE_NAME",
            F.round(F.col("TOTAL_ELAPSED_TIME") / 1000, 1).alias("SECONDS"),
            F.round(
                F.col("PARTITIONS_SCANNED") / F.nullifzero(F.col("PARTITIONS_TOTAL")), 3
            ).alias("SCAN_RATIO"),
        )
        .sort(F.col("SECONDS").desc())
        .limit(limit)
    )


if __name__ == "__main__":
    name = os.getenv("SNOWFLAKE_CONNECTION_NAME", "learn")
    session = Session.builder.config("connection_name", name).create()
    try:
        daily = credits_by_day(session)
        daily.show(50)
        slowest_queries(session).show()

        pdf = daily.to_pandas()  # small: one row per warehouse per day
        if pdf.empty:
            print("No metering rows yet - ACCOUNT_USAGE lags by a few hours.")
        else:
            pdf["CREDITS"] = pdf["CREDITS"].astype(float)
            per_day = pdf.groupby("USAGE_DATE")["CREDITS"].sum()
            print(f"total credits: {per_day.sum():.2f}")
            print(f"most expensive day: {per_day.idxmax()} ({per_day.max():.2f} credits)")
    finally:
        session.close()
