---
title: Week 5 lab - dbt, modelling and orchestration
status: final
audience: learner starting Week 5 of the Snowflake lab
decision_needed: no
tl;dr: Implement SCD Type 2 by hand once, then build a dbt project over TPC-H (sources, staging views, dimension, incremental fact, data tests, snapshot) and drive it plus a post-build check from one Python script.
date: 2026-12-15
related: CONCEPTS.md, ../ROADMAP.md#week-5-dbt-modelling-and-orchestration, ../PROGRESS.md#week-5-dbt-modelling-and-orchestration
---

# Week 5 - dbt, modelling and orchestration

## TL;DR / Bottom Line

Implement SCD Type 2 by hand once, so you know what dbt snapshots automate. Build a dbt project over TPC-H: sources, staging views, a dimension, an incremental fact, data tests, a snapshot. Drive dbt and a post-build check from one Python script.

Read `CONCEPTS.md` first for the mental models behind this lab.

**Prerequisites:** `RAW.CUSTOMERS` exists (Week 2); venv, key pair and `.env` set up as in the root README.

## Version note

This lab pins **dbt Core 1.12** (`dbt-core==1.12.7`, `dbt-snowflake==1.12.5`). dbt now also ships a v2 engine, which the CLI will mention on every run. The concepts are the same; stay on the pinned version for this lab so the commands and YAML here match.

## Part A - SCD2 by hand (`exercises.sql`)

Plain SQL in a worksheet. Solutions in `solutions/solutions.sql`.

## Part B - dbt project (`dbt_lab/`)

The starter project contains the project config, a profile that reads environment variables, the source definitions and one staging model as a pattern. You write the rest.

```bash
set -a; source .env; set +a                 # from the repo root: export the SNOWFLAKE_* variables
cd week-05-dbt-modelling/dbt_lab
dbt debug --profiles-dir .                  # lab 2: must end with "All checks passed!"
```

| Lab | What to build | Command to check |
| --- | --- | --- |
| 2 | `models/staging/stg_tpch__orders.sql`, `stg_tpch__nations.sql` (rename columns, no logic) | `dbt run --profiles-dir . -s staging` |
| 3 | `models/marts/dim_customers.sql` (customers + nation name), `fct_orders.sql` (one row per order) as tables | `dbt run --profiles-dir .` |
| 4 | `models/marts/_marts.yml`: `unique` + `not_null` on both keys, `relationships` from fact to dimension, `accepted_values` on order status | `dbt test --profiles-dir .` |
| 5 | Make `fct_orders` incremental (merge on `order_key`, only rows newer than the current max `order_date`). Add a `load_until` var so you can simulate time passing | see below |
| 6 | `snapshots/customers_snapshot.yml` on `source('raw', 'customers')`, `check` strategy on name/email/country | `dbt snapshot --profiles-dir .` |

Simulating an incremental load on static data (lab 5):

```bash
dbt run --profiles-dir . -s fct_orders --full-refresh --vars '{"load_until": "1997-12-31"}'
dbt run --profiles-dir . -s fct_orders       # second run: only 1998 rows are merged
```

Compare the two runs' SQL in `target/run/` - the first is a `create table`, the second a `merge`.

Testing the snapshot (lab 6): run it, change a customer in `RAW.CUSTOMERS` (e.g. `UPDATE ... SET country = 'SG' WHERE customer_id = 2`), run it again, and query the snapshot table for that customer. You should see two rows with `dbt_valid_from` / `dbt_valid_to`.

Schemas: with the default naming, models land in `LEARN_DB.ANALYTICS_STAGING` and `LEARN_DB.ANALYTICS_MARTS` (target schema + custom schema). Run `SHOW SCHEMAS IN DATABASE LEARN_DB` to see where the snapshot went.

Finally `dbt docs generate --profiles-dir . && dbt docs serve --profiles-dir .` and open the lineage graph.

A complete project is in `solutions/dbt_lab/`.

## Part C - orchestration (`exercises.py`)

One script that runs `dbt build`, stops on failure, then runs a Snowpark data check. This is the smallest possible "orchestrator"; Airflow or Dagster add scheduling, retries, backfills and visibility on top of the same idea.

```bash
set -a; source .env; set +a
python week-05-dbt-modelling/exercises.py
```

## Expected results

- Part A: after the change, the changed customer has two rows in the dimension (one closed, one current), the new customer has one, and every customer has exactly one `is_current` row.
- Lab 3: `dim_customers` has 150,000 rows; `fct_orders` has 1,500,000.
- Lab 4: 7 tests pass.
- Lab 5: the second run reports far fewer rows than the first, and the total is 1,500,000 again.

## Reflection questions

1. State the grain of `dim_customers`, `fct_orders` and your snapshot in one sentence each.
2. The incremental filter uses `order_date > max(order_date)`. What goes wrong if late-arriving orders have older dates? How would you fix it?
3. Your hand-written SCD2 and the dbt snapshot do the same job. What does the snapshot do that yours does not (think: deletes, reruns, auditing)?
4. Where would you run `dbt build` in production, and what would trigger it?
