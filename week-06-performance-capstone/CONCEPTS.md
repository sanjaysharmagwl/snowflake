---
title: Week 6 concepts - performance, cost and governance
status: final
audience: learner reading before the Week 6 lab
decision_needed: no
tl;dr: Snowflake has no indexes; speed comes from reading few micro-partitions and few columns. Queries skip work via result cache → metadata → pruning → warehouse cache → scan. Three paid shortcuts (clustering key, search optimisation, materialised view) each fit a different query shape and cost serverless upkeep. Governance = row access policies + masking policies + secure views, attached to the table so every access path is covered.
date: 2026-12-15
related: ../ROADMAP.md#week-6-performance-cost-governance-capstone, ../PROGRESS.md#week-6-performance-cost-governance-and-capstone
---

# Week 6 concepts - performance, cost and governance

## TL;DR / Bottom Line

Snowflake has no indexes. A query is fast when it reads few micro-partitions and few columns, because each micro-partition carries min/max labels per column that enable pruning. A query passes several chances to avoid work: result cache → metadata → pruning → warehouse cache → scan. Three paid shortcuts exist, each for a different question shape: clustering key (ranges on big tables), search optimisation (point lookups), materialised view (repeated aggregations). Each is maintained by serverless compute you pay for whether or not anyone queries, so each is worth it only when query savings exceed upkeep. Governance sits between the table and the person: row access policies filter rows, masking policies alter values, secure views hide definitions.

## Mental model 1: the fastest work is the work you skip

Recall from Week 1 that each micro-partition carries a min/max label per column. Whether those labels help depends entirely on how the data is laid out.

```
 Filter: WHERE order_date = 'Mar 15'

 well clustered on order_date                 badly clustered (random order)
 [Jan 1 - Jan 31]   skip                      [Jan 2 - Dec 28]   must read
 [Feb 1 - Feb 28]   skip                      [Jan 1 - Dec 30]   must read
 [Mar 1 - Mar 31]   READ                      [Jan 3 - Dec 31]   must read
 [Apr 1 - Apr 30]   skip                      [Jan 1 - Dec 29]   must read
 1 of 4 partitions scanned                    4 of 4 partitions scanned
```

Same rows, same query, same answer; one layout does a quarter of the work. Narrow, non-overlapping ranges prune well. Wide, overlapping ranges do not. That is all "clustering" means. Data usually arrives in time order, so tables are often naturally well clustered on a date column, and poorly clustered on everything else.

## Mental model 2: a query passes several chances to avoid work

```
 query arrives
     |
     v
 1. RESULT CACHE      same query text, same data, within 24h?   -> return stored result
     |                                                              (no warehouse needed)
     v
 2. METADATA          answerable from partition labels alone?    -> COUNT(*), MIN, MAX
     |                                                              (no scan needed)
     v
 3. PRUNING           which partitions could contain matches?    -> skip the rest
     |
     v
 4. WAREHOUSE CACHE   are those partitions already on this       -> read local disk,
     |                warehouse's local disk?                       not remote storage
     v
 5. SCAN + EXECUTE    read remaining columns, join, aggregate
```

| Cache | Lives in | Lost when |
| --- | --- | --- |
| Result cache | cloud services | underlying data changes, or 24h without reuse (reuse extends it, up to 31 days) |
| Metadata | cloud services | never; it is kept current |
| Warehouse (local disk) cache | the running warehouse | the warehouse suspends or resizes |

This is the trade-off behind auto-suspend: suspend quickly to save credits, and the next query starts with a cold local cache.

## Mental model 3: read the Query Profile like a doctor reads symptoms

| Symptom in the profile | Likely cause | First thing to try |
| --- | --- | --- |
| Partitions scanned is close to partitions total | no pruning: filter on an unclustered column, or a function wrapped around the column | filter on the raw column with a range; check the table's ordering |
| "Bytes spilled to local / remote storage" | an operation did not fit in memory | reduce rows or columns earlier; then a larger warehouse |
| A join outputs far more rows than it takes in | join key is not unique ("exploding join") | fix the join condition or de-duplicate first |
| Long queue time, short execution time | too many concurrent queries for the warehouse | separate workloads, or multi-cluster |
| One operator takes most of the time | that is your bottleneck | optimise that step only |

Order of attack: write a better query, then fix the data layout, and only then pay for more compute.

## Mental model 4: three paid shortcuts, each for a different question shape

```
 "rows in a RANGE on big table"         "find the NEEDLE"              "same expensive SUMMARY again"
 WHERE date BETWEEN ...                 WHERE order_id = 123           SELECT day, SUM(...) GROUP BY day
          |                                      |                              |
   CLUSTERING KEY                        SEARCH OPTIMISATION            MATERIALISED VIEW
   keeps the table sorted so             builds a lookup structure      stores the precomputed result
   ranges prune                          so point lookups prune         and keeps it in sync
```

| | Helps | Ongoing cost |
| --- | --- | --- |
| Clustering key | range and equality filters on one or two columns of very large tables | background re-sorting as data changes |
| Search optimisation | point lookups on high-cardinality columns | storage for the structure plus maintenance |
| Materialised view | repeated aggregations over one table | storage plus refresh on every base-table change |

All three are maintained by serverless compute that you pay for whether or not anyone queries. Each is worth it only when the query savings exceed that upkeep, which usually means large tables that are read far more often than they are written. Try sorting on load first: it is free.

## Mental model 5: the bill has four taps

```
 +--------------------+  +------------------+  +---------------------+  +------------------+
 | WAREHOUSES         |  | STORAGE          |  | SERVERLESS          |  | CLOUD SERVICES   |
 | size x seconds     |  | TB per month     |  | Snowpipe, MV and    |  | usually free:    |
 | running            |  | incl. Time Travel|  | clustering upkeep,  |  | billed only above|
 | (usually the       |  | and Fail-safe    |  | search optimisation |  | 10% of daily     |
 |  biggest tap)      |  |                  |  |                     |  | warehouse usage  |
 +--------------------+  +------------------+  +---------------------+  +------------------+
```

Warehouse cost is `credits per hour for the size x hours running`. It is charged for time **running**, not time working, so idle minutes before auto-suspend are pure waste.

The levers, in order of usual impact:

1. Auto-suspend short enough that idle time is small.
2. Right size: the smallest warehouse that does not spill and meets the deadline.
3. Schedules and target lags no tighter than the business needs.
4. Separate warehouses per workload so each can be sized and suspended independently.
5. Resource monitors as a safety net, not a strategy.

## Mental model 6: governance is a filter between the table and the person

```
                      query from role R
                            |
              +-------------v--------------+
              | ROW ACCESS POLICY          |   which ROWS exist for R?
              +-------------+--------------+
              | MASKING POLICY (per column)|   what does each VALUE look like for R?
              +-------------+--------------+
                            |
                        result for R
```

- Policies are attached to the **table**, so they apply through every view, tool and query. You cannot forget to add the filter.
- They are evaluated at query time using the querying role, so one table serves everyone with no copies.
- A **secure view** hides its definition and blocks optimisations that could leak hidden rows, at some cost in speed.
- **Secure data sharing** lets another account query your tables in place: no copy and no file transfer. The consumer pays for their own compute, and you pay for the storage.

```
 PROVIDER account                      CONSUMER account
 storage: [tables] <---- share -------- read-only database
                    (pointers, not copies)   queried with the consumer's warehouse
```

## Common misconceptions

- "A slow query needs a bigger warehouse." Often it needs to read less. Check pruning first.
- "Add a clustering key to every big table." Clustering has upkeep and only helps queries that filter on that key.
- "The result cache makes everything fast." Only identical queries on unchanged data.
- "Masking encrypts the data." The data is unchanged; the policy alters what a role sees at query time.
- "Resource monitors cap all spend." They watch warehouses, not serverless features.

## Check your model

1. A table is perfectly sorted by `order_date`. You filter on `customer_id`. How much is pruned?
2. Auto-suspend is 10 minutes and a 5-second query runs once an hour. What are you paying for?
3. Why attach a row access policy to the table instead of writing `WHERE country = ...` into each view?

## References

- Docs: [Query Profile](https://docs.snowflake.com/en/user-guide/ui-query-profile), [Exploring execution times](https://docs.snowflake.com/en/user-guide/performance-query-exploring)
- Docs: [Micro-partitions and data clustering](https://docs.snowflake.com/en/user-guide/tables-clustering-micropartitions), [Clustering keys](https://docs.snowflake.com/en/user-guide/tables-clustering-keys)
- Docs: [Search optimisation service](https://docs.snowflake.com/en/user-guide/search-optimization-service), [Materialised views](https://docs.snowflake.com/en/user-guide/views-materialized)
- Docs: [Persisted query results](https://docs.snowflake.com/en/user-guide/querying-persisted-results), [Optimising the warehouse cache](https://docs.snowflake.com/en/user-guide/performance-query-warehouse-cache)
- Docs: [Understanding overall cost](https://docs.snowflake.com/en/user-guide/cost-understanding-overall), [Compute cost](https://docs.snowflake.com/en/user-guide/cost-understanding-compute), [Resource monitors](https://docs.snowflake.com/en/user-guide/resource-monitors)
- Docs: [Dynamic data masking](https://docs.snowflake.com/en/user-guide/security-column-ddm-intro), [Row access policies](https://docs.snowflake.com/en/user-guide/security-row-intro), [Secure views](https://docs.snowflake.com/en/user-guide/views-secure), [Secure data sharing](https://docs.snowflake.com/en/user-guide/data-sharing-intro)
- Article: [Query optimisation tips](https://select.dev/posts/snowflake-query-optimization) (SELECT)
- Article: [Achieving effective clustering](https://select.dev/posts/snowflake-clustering) (SELECT)
- Article: [Choosing the right warehouse size](https://select.dev/posts/snowflake-warehouse-sizing) (SELECT)
