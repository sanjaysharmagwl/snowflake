---
title: Week 2 concepts - SQL depth, loading, and table history
status: final
audience: learner reading before the Week 2 lab
decision_needed: no
tl;dr: SQL runs in a different order than written (QUALIFY after window functions); GROUP BY collapses rows while windows annotate them; loading is files → stage → table via COPY INTO; VARIANT holds JSON in a cell; immutable micro-partitions make Time Travel and cheap clones possible; MERGE is idempotent upsert.
date: 2026-12-15
related: ../README.md#one-time-setup, ../ROADMAP.md#week-2-sql-depth-and-data-loading, ../PROGRESS.md#week-2-sql-depth-and-data-loading
---

# Week 2 concepts - SQL depth, loading, and table history

## TL;DR / Bottom Line

SQL runs in a different order than it is written - know it or `WHERE` will reject your aggregates and window functions. GROUP BY collapses rows; a window function annotates them. Loading is a three-stop journey: files → stage → table via COPY INTO. One column can hold a whole JSON document (VARIANT) navigated with path notation and FLATTEN. Because micro-partitions are immutable, Time Travel, UNDROP and zero-copy clones are cheap. MERGE is upsert with rules - add a "newer than" guard to make it idempotent.

## Mental model 1: SQL runs in a different order than it is written

You write `SELECT` first, but it is evaluated near the end. Knowing the real order explains most "why can't I use that here?" errors.

```
 written order          logical evaluation order
 -------------          ------------------------
 SELECT                 1. FROM / JOIN     build the row set
 FROM                   2. WHERE           filter rows
 WHERE                  3. GROUP BY        collapse rows into groups
 GROUP BY               4. HAVING          filter groups
 HAVING                 5. window funcs    compute over rows that survived
 QUALIFY                6. QUALIFY         filter on window results
 ORDER BY               7. SELECT list / DISTINCT
 LIMIT                  8. ORDER BY
                        9. LIMIT
```

- `WHERE` cannot use an aggregate (aggregates do not exist until step 3); `HAVING` can.
- `WHERE` cannot use a window function (step 5); **`QUALIFY`** can. QUALIFY is to window functions what HAVING is to GROUP BY.

## Mental model 2: GROUP BY collapses, a window annotates

```
 rows                GROUP BY customer            SUM(amount) OVER (PARTITION BY customer)
 cust  amount        cust  total                  cust  amount  total
  A     10            A     30                     A     10      30
  A     20            B     5                      A     20      30
  B      5                                         B      5       5
                     (3 rows -> 2 rows)           (3 rows stay 3 rows, plus a new column)
```

A window function has up to three parts:

```
 FUNCTION(...) OVER ( PARTITION BY ...   which rows belong together
                      ORDER BY ...       their order inside the group
                      ROWS BETWEEN ...   which neighbours to include (the frame) )
```

The single most useful pattern in data engineering, "latest row per key":

```sql
QUALIFY ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY updated_at DESC) = 1
```

## Mental model 3: loading is a three-stop journey

```
  your files            STAGE                         TABLE
 (laptop, S3,   PUT /   (a named location      COPY   (micro-partitions)
  GCS, Azure)  -------> for files; internal   ------>
                upload   = inside Snowflake,   INTO
                         external = your
                         bucket)
                              ^
                              |  FILE FORMAT tells COPY how to parse:
                              |  CSV? delimiter? header? JSON?
```

- A **stage** holds files, not rows. You can `LIST` it and even `SELECT` from it before loading.
- **COPY INTO** is the bulk loader. It remembers which files it has loaded (for 64 days), so running it again does nothing. That makes loads safe to retry.
- `ON_ERROR` decides what a bad row does: abort everything (default), skip the row, or skip the file.

## Mental model 4: VARIANT is a JSON document in a cell

One column can hold a whole nested document. You navigate it with a path and cast at the end:

```
 v = { "user": { "id": 5, "country": "DE" },
       "items": [ {"sku": "A", "qty": 2}, {"sku": "B", "qty": 1} ] }

 v:user.country::STRING      -> 'DE'           colon enters the document, dots go deeper,
 v:items[0].sku::STRING      -> 'A'            :: casts to a real type
```

**FLATTEN** turns an array into rows, like exploding a list in pandas:

```
 one event row                       LATERAL FLATTEN(input => v:items)
 event 1 | items:[A, B]     --->     event 1 | A
                                     event 1 | B
```

Pattern: land raw JSON as VARIANT (nothing is lost if the shape changes), then project typed columns in the next layer.

## Mental model 5: a table is a timeline, not a snapshot

Because micro-partitions are immutable (Week 1), every change creates new ones and retires old ones. Snowflake keeps the retired ones for a while, so the past stays queryable.

```
 time ------------------------------------------------------------------------>
        v1            v2 (UPDATE)        v3 (DELETE)            now
        |-------------|------------------|----------------------|
        <------------- TIME TRAVEL -------------->
        you can query, clone or restore any point        after that:
        (1 day by default, up to 90 on Enterprise)        FAIL-SAFE, 7 days,
                                                          Snowflake support only
```

- `SELECT ... AT / BEFORE (...)` reads an old version.
- `UNDROP` works because DROP only hides the object during the retention period.
- **Zero-copy clone**: a new table that points at the same micro-partitions. Nothing is copied. It starts costing storage only as the two diverge.

```
 ORDERS        --> [p1] [p2] [p3]
 ORDERS_CLONE  --> [p1] [p2] [p3]          same boxes, no extra storage
 after UPDATE on the clone:
 ORDERS        --> [p1] [p2] [p3]
 ORDERS_CLONE  --> [p1] [p2] [p3']         only the changed box is new
```

| Table type | Time Travel | Fail-safe | Use for |
| --- | --- | --- | --- |
| Permanent | up to 90 days (Enterprise), default 1 | 7 days | data you cannot recreate |
| Transient | 0 or 1 day | none | staging data you can rebuild |
| Temporary | 0 or 1 day | none | scratch work; gone when the session ends |

## Mental model 6: MERGE is "upsert with rules"

```
 source row arrives
        |
   key exists in target?
     |            |
    yes           no
     |            |
 WHEN MATCHED   WHEN NOT MATCHED
 (and newer?)   -> INSERT
  -> UPDATE
```

Adding the "and newer" condition makes the MERGE **idempotent**: running it twice with the same input changes nothing the second time. Pipelines get retried, so this property matters more than any other.

## Common misconceptions

- "Re-running COPY duplicates data." Not for the same unchanged files, within the load-metadata window.
- "A clone is a backup." It shares storage with the original and is not a separate physical copy.
- "Time Travel is free." Retired micro-partitions are stored, and billed, until retention ends. High-churn tables with long retention get expensive.
- "RANK and ROW_NUMBER are interchangeable." They differ on ties; for "exactly one row per key" you want ROW_NUMBER.

## Check your model

1. Why is `WHERE ROW_NUMBER() OVER (...) = 1` an error?
2. You drop a transient table and wait two days. Can you get it back?
3. A file was loaded, then you fixed one line in it and re-uploaded under the same name. What does COPY do?

## References

- Docs: [Window functions](https://docs.snowflake.com/en/sql-reference/functions-window), [QUALIFY](https://docs.snowflake.com/en/sql-reference/constructs/qualify), [MERGE](https://docs.snowflake.com/en/sql-reference/sql/merge)
- Docs: [Overview of data loading](https://docs.snowflake.com/en/user-guide/data-load-overview), [Loading considerations](https://docs.snowflake.com/en/user-guide/data-load-considerations-load), [Loading from a local file system](https://docs.snowflake.com/en/user-guide/data-load-local-file-system)
- Docs: [Semi-structured data](https://docs.snowflake.com/en/user-guide/semistructured-intro), [Querying semi-structured data](https://docs.snowflake.com/en/user-guide/querying-semistructured)
- Docs: [Time Travel](https://docs.snowflake.com/en/user-guide/data-time-travel), [Fail-safe](https://docs.snowflake.com/en/user-guide/data-failsafe), [Storage costs for Time Travel and Fail-safe](https://docs.snowflake.com/en/user-guide/data-cdp-storage-costs)
- Docs: [Cloning](https://docs.snowflake.com/en/user-guide/object-clone), [Temporary and transient tables](https://docs.snowflake.com/en/user-guide/tables-temp-transient)
