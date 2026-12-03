"""Week 5, Part C - a minimal orchestration script.

Run from the repo root (after exporting .env):
    python week-05-dbt-modelling/exercises.py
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
    """Run `dbt build` programmatically and return True on success."""
    # TODO: call dbtRunner().invoke([...]) with "build", "--project-dir" and
    #       "--profiles-dir" pointing at PROJECT_DIR; return result.success.
    # TODO: print each node's name and status from result.result.
    raise NotImplementedError


def check_marts(session: Session) -> None:
    """Fail loudly if the marts look wrong."""
    # TODO: with Snowpark, assert that
    #         - LEARN_DB.ANALYTICS_MARTS.FCT_ORDERS is not empty
    #         - every CUSTOMER_KEY in the fact exists in DIM_CUSTOMERS
    #       Raise an exception with a useful message otherwise.
    raise NotImplementedError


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
