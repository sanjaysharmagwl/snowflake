---
title: Capstone - end-to-end orders pipeline project brief
status: final
audience: learner completing Week 6 of the Snowflake lab
decision_needed: no
tl;dr: Build one pipeline using something from every week: files → raw tables (append-only, +load metadata) → clean layer (stream+task or Dynamic Tables) → dbt marts (dim_customers with history, incremental fct_orders, fct_item_sales, daily revenue-by-country mart, tests) → permanent Python stored procedure for per-customer features via task → masking/row access policies + secure view for LEARN_ANALYST → start/stop SQL files + last-run status query. Budget ~5 hours.
date: 2026-12-15
related: ../ROADMAP.md#week-6-performance-cost-governance-capstone, ../PROGRESS.md#week-6-performance-cost-governance-and-capstone, solutions/capstone_reference.md
---

# Capstone - end-to-end orders pipeline

## TL;DR / Bottom Line

Build one standalone pipeline in a fresh schema that uses something from every week: ingest files into raw tables, keep a clean layer up to date automatically, build tested dbt marts, run a per-customer feature procedure on a schedule, and protect customer emails with governance. Budget about 5 hours. There is no single reference solution; `solutions/capstone_reference.md` lists one sound design and common mistakes.

## Brief

"Orders and click events arrive as files. The business wants a daily, tested view of revenue by country and product, with customer emails protected."

## Requirements

### 1. Ingest (Week 2)

Load `data/orders*.csv`, `data/customers.csv` and `data/events.json` from an internal stage into raw tables in a new schema `LEARN_DB.CAP_RAW`. Raw is append-only; keep load metadata (file name, load time). Bad rows must not stop the load, and you must be able to list them.

### 2. Incremental clean layer (Week 3)

One row per order and one row per event item in `CAP_STAGING`, kept up to date automatically. Choose **either** stream + task **or** Dynamic Tables and justify the choice.

### 3. Marts with dbt (Week 5)

A dbt project (copy and adapt `week-05-dbt-modelling/dbt_lab`) that builds at least:

- `dim_customers` with history (snapshot or SCD2),
- `fct_orders` (incremental),
- `fct_item_sales` from the flattened purchase events,
- a daily revenue-by-country mart,

with `unique`, `not_null` and `relationships` tests on every key.

### 4. Snowpark step (Week 4)

A permanent Python stored procedure that computes a per-customer feature table (order count, total spend, days since last order, favourite SKU) and is run by a task.

### 5. Governance (Week 6)

Email masked and rows restricted for `LEARN_ANALYST`; analysts read marts only, through a secure view where it makes sense.

### 6. Operations (Weeks 3, 6)

Everything runs on `LEARN_WH`; one SQL file starts the pipeline and one stops it (suspends every task and dynamic table); one query shows the last run status of each piece.

## Demonstrate it

- Load the initial files, run the pipeline, record row counts per layer.
- Upload `orders_batch2.csv`, run again, and show: 10 orders changed status, 10 were added, nothing was duplicated, history was kept.
- Run the whole pipeline a second time with no new data and show nothing changes.

## Write-up (one page, `WRITEUP.md` in your capstone folder)

- A diagram of the flow (text is fine).
- Grain of every table.
- Why stream + task or Dynamic Tables for the clean layer; what target lag or schedule and why.
- Cost: credits the capstone consumed (from `ACCOUNT_USAGE`), the most expensive step, and one change that would reduce it.
- Performance: one Query Profile you looked at and what it told you.
- What you would change for 1000x the data volume.

## Self-assessment

- [ ] A fresh run from empty schemas works by following your own README.
- [ ] Re-running any step is safe (idempotent).
- [ ] `dbt build` passes with no warnings you cannot explain.
- [ ] No credentials anywhere in the folder.
- [ ] All tasks and dynamic tables are suspended when you are not working.
