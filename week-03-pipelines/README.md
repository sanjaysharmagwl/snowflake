---
title: Week 3 lab - pipelines inside Snowflake
status: final
audience: learner starting Week 3 of the Snowflake lab
decision_needed: no
tl;dr: Build a change-data-capture pipeline: stream from RAW.ORDERS into STAGING.ORDERS_CLEAN via a scheduled task, then CURATED.DAILY_REVENUE; rebuild the same pipeline with Dynamic Tables and compare; write a SQL UDF, a Python UDF and a stored procedure.
date: 2026-12-15
related: CONCEPTS.md, ../ROADMAP.md#week-3-pipelines-inside-snowflake, ../PROGRESS.md#week-3-pipelines-inside-snowflake
---

# Week 3 - Pipelines inside Snowflake

## TL;DR / Bottom Line

Capture new rows in `RAW.ORDERS` with a stream. Merge them into a clean, de-duplicated `STAGING.ORDERS_CLEAN` with a scheduled task. Chain a second task that rebuilds `CURATED.DAILY_REVENUE`. Rebuild the same pipeline with two Dynamic Tables and compare the two approaches. Write a SQL UDF, a Python UDF and a Snowflake Scripting stored procedure.

Read `CONCEPTS.md` first for the mental models behind this lab.

**Prerequisite:** Week 2 sections 3-6 are done (`RAW.ORDERS`, `RAW.CUSTOMERS`, `RAW.LAB_STAGE` with the `orders_batch2/` folder, and the `CSV_FF` file format exist).

## The pipeline

```
                      stream + tasks
RAW.ORDERS --(ORDERS_STREAM)--> STAGING.ORDERS_CLEAN --> CURATED.DAILY_REVENUE
 (append-only,                  (latest row per order)   (per-day orders, revenue)
  has duplicates)
                      dynamic tables
RAW.ORDERS ------------------> STAGING.ORDERS_CLEAN_DT --> CURATED.DAILY_REVENUE_DT
```

`RAW.ORDERS` is append-only: an updated order arrives as a second row with a later `updated_at`. "Clean" means one row per `order_id`, the latest.

## Cost warning

Tasks are created suspended; once you RESUME a task on a 5-minute schedule it wakes `LEARN_WH` every 5 minutes until you suspend it. Dynamic Tables refresh on their own schedule too. **Run the clean-up block (section 7) at the end of every session.**

## Expected results

- 1.x: selecting from a stream does not empty it; only a DML statement that reads it (in a committed transaction) advances the offset.
- 1.4: after loading `orders_batch2`, the stream holds those 20 rows plus your test row.
- 2.x: after the task runs, the stream is empty and `STAGING.ORDERS_CLEAN` has one row per order id; ids 1051-1060 now show status `delivered`.
- 3.x: `TASK_HISTORY` shows both tasks with state `SUCCEEDED`, the child starting after the root finishes.
- 4.x: `DAILY_REVENUE` and `DAILY_REVENUE_DT` contain the same rows (the MINUS query returns nothing in both directions) once both are up to date.
- 5.x: `SELECT STAGING.EMAIL_DOMAIN('a@example.com')` returns `example.com`.

## Reflection questions

1. Count the lines of SQL for each version of the pipeline. What did Dynamic Tables remove, and what control did you give up?
2. What refresh mode did Snowflake choose for each dynamic table (`SHOW DYNAMIC TABLES`), and why?
3. When would you still choose streams and tasks? (Think: side effects, procedural logic, exact schedules, calling procedures.)
4. Two consumers need the same changes from `RAW.ORDERS`. Can they share one stream?
