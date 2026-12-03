"""Week 5, Part C solutions - a minimal orchestration script.

Run from the repo root (after exporting .env):
    python week-05-dbt-modelling/solutions/solutions.py
"""
import os
import sys
from pathlib import Path

from dbt.cli.main import dbtRunner
from dotenv import load_dotenv
from snowflake.snowpark import Session

load_dotenv()

PROJECT_DIR = Path(__file__).parent / "dbt_lab"


def run_dbt_build() -> bool:
    result = dbtRunner().invoke(
        ["build", "--project-dir", str(PROJECT_DIR), "--profiles-dir", str(PROJECT_DIR)]
    )
    if result.exception:
        print("dbt raised:", result.exception)
    elif result.result is not None:
        for node in result.result:
            print(f"{node.node.name}: {node.status}")
    return result.success


def check_marts(session: Session) -> None:
    fct = session.table("LEARN_DB.ANALYTICS_MARTS.FCT_ORDERS")
    dim = session.table("LEARN_DB.ANALYTICS_MARTS.DIM_CUSTOMERS")
    rows = fct.count()
    if rows == 0:
        raise RuntimeError("FCT_ORDERS is empty")
    orphans = fct.join(dim, "CUSTOMER_KEY", "left_anti").count()
    if orphans:
        raise RuntimeError(f"{orphans} fact rows have no matching customer")
    print(f"FCT_ORDERS: {rows} rows, no orphan customer keys")


if __name__ == "__main__":
    if not run_dbt_build():
        sys.exit("dbt build failed - skipping data checks")
    name = os.getenv("SNOWFLAKE_CONNECTION_NAME", "learn")
    session = Session.builder.config("connection_name", name).create()
    try:
        check_marts(session)
        print("pipeline OK")
    finally:
        session.close()
