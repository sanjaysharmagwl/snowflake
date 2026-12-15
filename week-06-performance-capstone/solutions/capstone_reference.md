---
title: Capstone - reference design and review checklist
status: final
audience: learner comparing their capstone build
decision_needed: no
tl;dr: One sound capstone design, not the only one: dynamic tables for the clean layer, COPY with ON_ERROR=CONTINUE plus metadata columns, append-only raw, dbt snapshot on customers, incremental fct_orders merging on order_key with updated_at filter, policies on the base table, X-Small throughout, daily lags. Compare after you build yours.
date: 2026-12-15
related: CAPSTONE.md
---

# Capstone - reference design and review checklist

## TL;DR / Bottom Line

One sound design, not the only one. Compare after you have built yours.

## Flow

```
files -> @CAP_RAW.STAGE
      -> CAP_RAW.ORDERS / CUSTOMERS (typed, + src_file, loaded_at), CAP_RAW.EVENTS (VARIANT)
      -> CAP_STAGING.ORDERS_CLEAN (dynamic table, latest row per order_id)
         CAP_STAGING.EVENT_ITEMS  (dynamic table, LATERAL FLATTEN of items)
      -> dbt: snapshot of customers; dim_customers; fct_orders (incremental);
              fct_item_sales; mart_daily_revenue_by_country
      -> Snowpark procedure -> CAP_CURATED.CUSTOMER_FEATURES (task, daily)
      -> secure view(s) for LEARN_ANALYST
```

## Choices and reasons

- **Dynamic Tables for the clean layer.** The transformations are pure SELECTs (dedupe, flatten) with no side effects, so declarative refresh removes the stream, the MERGE and the task graph. `TARGET_LAG = DOWNSTREAM` on the clean tables, with the lag set where it matters. Streams + tasks would be the better answer if the step had to call a procedure, send a notification or run at an exact time.
- **COPY with `ON_ERROR = CONTINUE`** plus a saved query on `VALIDATE` / `COPY_HISTORY` to list rejects. Raw tables carry `METADATA$FILENAME` and `METADATA$START_SCAN_TIME`.
- **Raw is append-only; correctness comes from the next layer** (QUALIFY ROW_NUMBER on `updated_at`). This is what makes re-loads harmless.
- **dbt incremental fact** merges on `order_key` and filters on `updated_at`, not `order_date`, so late status changes to old orders are picked up.
- **Snapshot** on raw customers with the `check` strategy, since the source has no reliable updated-at column.
- **Policies on the base table**, not in views, so every access path is covered. Analysts get USAGE on the marts schema only.
- **Cost**: X-Small throughout; dynamic table lag and task schedule no tighter than the business needs (daily marts do not need a 1-minute lag).

## Common mistakes

- Deduplicating in raw (deleting rows) instead of in the clean layer - loses the audit trail.
- An incremental filter on a business date, which silently misses late-arriving changes.
- A MERGE without a "newer than" guard, so re-runs or out-of-order files overwrite newer data with older.
- `to_pandas()` on a full table inside the stored procedure.
- Granting analysts access to raw or staging "temporarily".
- Leaving a 1-minute task or dynamic table running overnight.
- Tests only on the final mart, none on the keys of the layers feeding it.
