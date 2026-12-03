"""Week 4 exercises - Snowpark Python.

Run from the repo root:  python week-04-snowpark/exercises.py <lab numbers>
"""
import os
import sys

from dotenv import load_dotenv
from snowflake.snowpark import DataFrame, Session, Window
from snowflake.snowpark import functions as F
from snowflake.snowpark.types import StringType

load_dotenv()

RAW_ORDERS = "LEARN_DB.RAW.ORDERS"
RAW_CUSTOMERS = "LEARN_DB.RAW.CUSTOMERS"


def get_session() -> Session:
    """Session from the named connection in ~/.snowflake/connections.toml."""
    name = os.getenv("SNOWFLAKE_CONNECTION_NAME", "learn")
    return Session.builder.config("connection_name", name).create()


def lab1(session: Session) -> None:
    """Session and first DataFrame."""
    # TODO: print the current role, warehouse and database (session.sql(...).collect()).
    # TODO: create a DataFrame on RAW_ORDERS; print its schema, show 5 rows, print the count.
    # TODO: build orders.filter(...) for status 'delivered' but do NOT run an action;
    #       print df.queries and confirm nothing was sent to Snowflake yet.
    raise NotImplementedError


def clean_orders(session: Session) -> DataFrame:
    """Lab 2: latest row per ORDER_ID from RAW_ORDERS."""
    # TODO: use Window.partition_by(...).order_by(...) with F.row_number(),
    #       keep row number 1, and drop the helper column.
    raise NotImplementedError


def lab2(session: Session) -> None:
    clean = clean_orders(session)
    # TODO: assert clean.count() equals the number of distinct ORDER_IDs in RAW_ORDERS.
    # TODO: print clean.queries["queries"] and compare with your Week 3 SQL.
    raise NotImplementedError


def daily_revenue(clean: DataFrame) -> DataFrame:
    """Lab 3: ORDER_DATE, ORDERS, REVENUE for non-cancelled orders."""
    # TODO: filter, group by F.to_date("ORDER_TS"), aggregate count and sum.
    raise NotImplementedError


def lab3(session: Session) -> None:
    clean = clean_orders(session)
    daily_revenue(clean).sort("ORDER_DATE").show(10)
    # TODO: join clean with RAW_CUSTOMERS and compute, per COUNTRY, the total
    #       revenue and each customer's rank within their country by spend.
    raise NotImplementedError


def lab4(session: Session) -> None:
    """Python UDF."""
    # TODO: write a plain Python function email_domain(email) -> str,
    #       register it with session.udf.register(...) as a temporary UDF,
    #       and apply it to the EMAIL column of RAW_CUSTOMERS.
    raise NotImplementedError


def lab5(session: Session) -> None:
    """pandas round trip."""
    # TODO: daily_revenue(...).to_pandas(); add a 7-day rolling average of
    #       REVENUE (cast REVENUE to float first - why is that needed?);
    #       write it back with session.write_pandas to CURATED.DAILY_REVENUE_PD.
    raise NotImplementedError


def lab6(session: Session) -> None:
    """Permanent stored procedure."""
    # TODO: write a handler build_daily_revenue(session) -> str that computes
    #       daily revenue and saves it to LEARN_DB.CURATED.DAILY_REVENUE_SP
    #       (df.write.mode("overwrite").save_as_table), returning a message.
    # TODO: create stage LEARN_DB.STAGING.CODE_STAGE, then register the handler
    #       with session.sproc.register(..., is_permanent=True, stage_location=...)
    #       as LEARN_DB.STAGING.BUILD_DAILY_REVENUE.
    # TODO: call it with session.call(...) and print the result.
    raise NotImplementedError


LABS = {"1": lab1, "2": lab2, "3": lab3, "4": lab4, "5": lab5, "6": lab6}

if __name__ == "__main__":
    chosen = sys.argv[1:] or sorted(LABS)
    session = get_session()
    try:
        for key in chosen:
            print(f"--- lab {key} ---")
            LABS[key](session)
    finally:
        session.close()
