"""Week 4 solutions - Snowpark Python.

Run from the repo root:  python week-04-snowpark/solutions/solutions.py <lab numbers>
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
    name = os.getenv("SNOWFLAKE_CONNECTION_NAME", "learn")
    return Session.builder.config("connection_name", name).create()


def lab1(session: Session) -> None:
    print(session.sql("SELECT CURRENT_ROLE(), CURRENT_WAREHOUSE(), CURRENT_DATABASE()").collect())
    orders = session.table(RAW_ORDERS)
    print(orders.schema)
    orders.show(5)
    print("rows:", orders.count())
    delivered = orders.filter(F.col("STATUS") == "delivered")
    print(delivered.queries)  # SQL text only; no query has run for `delivered`


def clean_orders(session: Session) -> DataFrame:
    latest_first = Window.partition_by("ORDER_ID").order_by(F.col("UPDATED_AT").desc())
    return (
        session.table(RAW_ORDERS)
        .with_column("RN", F.row_number().over(latest_first))
        .filter(F.col("RN") == 1)
        .drop("RN")
    )


def lab2(session: Session) -> None:
    clean = clean_orders(session)
    distinct_ids = session.table(RAW_ORDERS).select("ORDER_ID").distinct().count()
    assert clean.count() == distinct_ids, "expected one row per ORDER_ID"
    print("one row per order:", distinct_ids)
    print(clean.queries["queries"])


def daily_revenue(clean: DataFrame) -> DataFrame:
    return (
        clean.filter(F.col("STATUS") != "cancelled")
        .group_by(F.to_date("ORDER_TS").alias("ORDER_DATE"))
        .agg(F.count(F.lit(1)).alias("ORDERS"), F.sum("AMOUNT").alias("REVENUE"))
    )


def lab3(session: Session) -> None:
    clean = clean_orders(session)
    daily_revenue(clean).sort("ORDER_DATE").show(10)

    customers = session.table(RAW_CUSTOMERS)
    spend = (
        clean.filter(F.col("STATUS") != "cancelled")
        .join(customers, "CUSTOMER_ID")
        .group_by("COUNTRY", "CUSTOMER_ID", "NAME")
        .agg(F.sum("AMOUNT").alias("SPEND"))
    )
    by_country = Window.partition_by("COUNTRY")
    (
        spend.with_column("COUNTRY_REVENUE", F.sum("SPEND").over(by_country))
        .with_column("RANK_IN_COUNTRY", F.rank().over(by_country.order_by(F.col("SPEND").desc())))
        .sort("COUNTRY", "RANK_IN_COUNTRY")
        .show(20)
    )


def email_domain(email: str) -> str:
    if email is None or "@" not in email:
        return None
    return email.rsplit("@", 1)[1].lower()


def lab4(session: Session) -> None:
    domain_udf = session.udf.register(
        email_domain,
        return_type=StringType(),
        input_types=[StringType()],
        name="EMAIL_DOMAIN_PY",
        replace=True,
    )
    session.table(RAW_CUSTOMERS).select("EMAIL", domain_udf(F.col("EMAIL")).alias("DOMAIN")).show()


def lab5(session: Session) -> None:
    pdf = daily_revenue(clean_orders(session)).to_pandas().sort_values("ORDER_DATE")
    # NUMBER(10,2) arrives as decimal.Decimal (object dtype); rolling() needs a numeric dtype.
    pdf["REVENUE"] = pdf["REVENUE"].astype(float)
    pdf["REVENUE_7D_AVG"] = pdf["REVENUE"].rolling(7, min_periods=1).mean().round(2)
    session.write_pandas(
        pdf,
        "DAILY_REVENUE_PD",
        database="LEARN_DB",
        schema="CURATED",
        auto_create_table=True,
        overwrite=True,
    )
    session.table("LEARN_DB.CURATED.DAILY_REVENUE_PD").sort("ORDER_DATE").show(10)


def build_daily_revenue(session: Session) -> str:
    # Self-contained on purpose: this body is serialised and runs inside Snowflake.
    latest_first = Window.partition_by("ORDER_ID").order_by(F.col("UPDATED_AT").desc())
    daily = (
        session.table("LEARN_DB.RAW.ORDERS")
        .with_column("RN", F.row_number().over(latest_first))
        .filter((F.col("RN") == 1) & (F.col("STATUS") != "cancelled"))
        .group_by(F.to_date("ORDER_TS").alias("ORDER_DATE"))
        .agg(F.count(F.lit(1)).alias("ORDERS"), F.sum("AMOUNT").alias("REVENUE"))
    )
    daily.write.mode("overwrite").save_as_table("LEARN_DB.CURATED.DAILY_REVENUE_SP")
    rows = session.table("LEARN_DB.CURATED.DAILY_REVENUE_SP").count()
    return f"DAILY_REVENUE_SP rebuilt with {rows} rows"


def lab6(session: Session) -> None:
    session.sql("CREATE STAGE IF NOT EXISTS LEARN_DB.STAGING.CODE_STAGE").collect()
    session.sproc.register(
        build_daily_revenue,
        return_type=StringType(),
        input_types=[],
        name="LEARN_DB.STAGING.BUILD_DAILY_REVENUE",
        is_permanent=True,
        stage_location="@LEARN_DB.STAGING.CODE_STAGE",
        packages=["snowflake-snowpark-python"],
        replace=True,
    )
    print(session.call("LEARN_DB.STAGING.BUILD_DAILY_REVENUE"))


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
