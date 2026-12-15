---
title: Week 4 lab - Snowpark and Python
status: final
audience: learner starting Week 4 of the Snowflake lab
decision_needed: no
tl;dr: Open a Snowpark session from a named connection (no credentials in code), rebuild Week 3 SQL with the DataFrame API, register a Python UDF and a permanent Python stored procedure, round-trip through pandas, and schedule the procedure with a task.
date: 2026-12-15
related: CONCEPTS.md, ../ROADMAP.md#week-4-snowpark-and-python, ../PROGRESS.md#week-4-snowpark-and-python
---

# Week 4 - Snowpark and Python

## TL;DR / Bottom Line

Open a Snowpark session from a named connection - no credentials in code. Rebuild last week's SQL transformations with the DataFrame API and inspect the SQL it generates. Register a Python UDF and a permanent Python stored procedure. Round-trip data through pandas. Schedule the stored procedure with a task.

Read `CONCEPTS.md` first for the mental models behind this lab.

**Prerequisites:** Week 3 done (`RAW.ORDERS`, `RAW.CUSTOMERS` exist); local venv, key pair, `~/.snowflake/connections.toml` and `.env` set up as in the root README.

## How to work

`exercises.py` has one function per lab, each with a `TODO`. Run one lab at a time from the repo root:

```bash
python week-04-snowpark/exercises.py 1      # runs lab1
python week-04-snowpark/exercises.py 2 3    # runs lab2 then lab3
```

Unfinished labs raise `NotImplementedError`. Lab 7 is SQL: `exercises.sql`. Solutions are in `solutions/`.

## Key ideas to notice

- **Lazy evaluation.** Building a DataFrame sends nothing to Snowflake. Only actions (`show`, `collect`, `count`, `to_pandas`, `save_as_table`) run a query. Print `df.queries` before an action to see the SQL.
- **Pushdown.** The work runs in the warehouse, not on your laptop. `to_pandas()` is the exception: it pulls rows to the client, so use it only on small results.
- **Where code runs.** A UDF or stored procedure body is serialised, uploaded and executed inside Snowflake. Its Python version and packages are Snowflake's, not your venv's.
- **Identifiers.** Unquoted Snowflake identifiers are upper-case, so columns are `ORDER_ID`, not `order_id`.

## Expected results

- Lab 1: prints your role/warehouse/database and the row count of `RAW.ORDERS`.
- Lab 2: the cleaned DataFrame has exactly one row per `ORDER_ID`; its count equals `SELECT COUNT(DISTINCT order_id) FROM RAW.ORDERS`.
- Lab 3: daily revenue matches `CURATED.DAILY_REVENUE_DT` from Week 3 (resume or refresh it to compare).
- Lab 4: every customer email maps to `example.com`.
- Lab 5: table `CURATED.DAILY_REVENUE_PD` exists with an extra 7-day average column.
- Lab 6: `CALL LEARN_DB.STAGING.BUILD_DAILY_REVENUE()` works from a Snowsight worksheet and writes `CURATED.DAILY_REVENUE_SP`.
- Lab 7: `TASK_HISTORY` shows the task succeeded; then it is suspended.

## Reflection questions

1. For lab 2, compare `df.queries` with the SQL you wrote in Week 3. Is anything less efficient?
2. When is a Python UDF the wrong tool compared with built-in SQL functions? (Compare lab 4 with `SPLIT_PART(email, '@', 2)`.)
3. What would break if the stored procedure depended on a package that is not available inside Snowflake?
