---
title: Week 2 lab - SQL depth and data loading
status: final
audience: learner starting Week 2 of the Snowflake lab
decision_needed: no
tl;dr: Window functions, QUALIFY, PIVOT; load CSV/JSON via COPY INTO with error handling; query JSON with FLATTEN; upsert with MERGE; Time Travel, UNDROP and cloning.
date: 2026-12-15
related: CONCEPTS.md, ../ROADMAP.md#week-2-sql-depth-and-data-loading, ../PROGRESS.md#week-2-sql-depth-and-data-loading
---

# Week 2 - SQL depth and data loading

## TL;DR / Bottom Line

Window functions, QUALIFY and PIVOT on TPC-H. Load local CSV and JSON files through an internal stage with COPY INTO. Handle bad rows and inspect load history. Query nested JSON with path notation and LATERAL FLATTEN. Upsert with MERGE. Use Time Travel, UNDROP and zero-copy cloning.

Read `CONCEPTS.md` first for the mental models behind this lab.

## Before section 3: upload the sample files

Section 3.1 creates the stage. After running it, upload the files from the repo root. Each file goes in its own folder on the stage so that each COPY can target one path:

```bash
snow stage copy data/customers.csv      @LEARN_DB.RAW.LAB_STAGE/customers/     -c learn
snow stage copy data/orders.csv         @LEARN_DB.RAW.LAB_STAGE/orders/        -c learn
snow stage copy data/orders_bad.csv     @LEARN_DB.RAW.LAB_STAGE/orders_bad/    -c learn
snow stage copy data/orders_batch2.csv  @LEARN_DB.RAW.LAB_STAGE/orders_batch2/ -c learn
snow stage copy data/events.json        @LEARN_DB.RAW.LAB_STAGE/events/        -c learn
```

No CLI? In Snowsight, open the stage under LEARN_DB > RAW > Stages, choose "+ Files" and type the folder name in the path box.

## The sample files

| File | Rows | Notes |
| --- | --- | --- |
| `customers.csv` | 20 | `customer_id, name, email, country, signup_date` |
| `orders.csv` | 60 | order ids 1001-1060, Sept-Oct 2026 |
| `orders_bad.csv` | 5 | ids 2001-2005; two rows are deliberately malformed |
| `orders_batch2.csv` | 20 | 10 updates to ids 1051-1060, plus 10 new orders 1061-1070 |
| `events.json` | 30 | newline-delimited JSON with nested `user`, `device` and an `items` array |

## Expected results

- 3.x: `RAW.CUSTOMERS` has 20 rows and `RAW.ORDERS` has 60. Running the same COPY a second time loads 0 files - Snowflake remembers what it loaded.
- 4.x: validation reports 2 errors (a bad timestamp and a non-numeric amount). With `ON_ERROR = CONTINUE`, 3 rows load and `RAW.ORDERS` reaches 63.
- 5.x: `RAW.EVENTS` has 30 rows; the flattened result has one row per item (more than 30).
- 6.x: the MERGE reports 10 rows updated and 10 inserted; running it again changes 0 rows if your match condition compares `updated_at`.
- 7.x: after the "accidental" UPDATE and restore, the status counts are back to what they were; the dropped table returns with UNDROP.

## Reflection questions

1. QUALIFY has no equivalent in standard SQL. What would you have to write without it?
2. Why does re-running COPY not duplicate data, and how would you force a reload?
3. A clone costs nothing at creation. When does it start costing storage?
4. Why keep `RAW.EVENTS` as a single VARIANT column rather than flattening on load?
