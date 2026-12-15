---
title: Week 5 concepts - modelling, dbt and orchestration
status: final
audience: learner reading before the Week 5 lab
decision_needed: no
tl;dr: Facts are events, dimensions are nouns; decide each table's grain first. Layer sources → staging → marts. SCD Type 2 keeps history as versions; Type 1 overwrites it. dbt compiles SELECT statements into a dependency graph your warehouse runs; materialisation (view/table/incremental/ephemeral) changes storage, not the SELECT. dbt answers what to build; an orchestrator answers when to run.
date: 2026-12-15
related: ../ROADMAP.md#week-5-dbt-modelling-and-orchestration, ../PROGRESS.md#week-5-dbt-modelling-and-orchestration
---

# Week 5 concepts - modelling, dbt and orchestration

## TL;DR / Bottom Line

Facts record events; dimensions describe the nouns events happen to. Decide each table's grain (what one row means) first - mixed grain is the most common cause of double-counted numbers. Layer sources → staging → marts. SCD Type 2 keeps history by adding versioned rows; Type 1 overwrites it. dbt compiles your SELECT statements into a dependency graph executed by your Snowflake warehouse. dbt answers what to build and in what order; an orchestrator answers when to run and what to do on failure.

## Mental model 1: facts are events, dimensions are the things events happen to

- A **fact** table records things that happened: an order, a click, a payment. Rows are many, mostly numbers and keys, and only ever grow.
- A **dimension** table describes the nouns involved: customer, product, date. Rows are fewer, mostly text, and change slowly.

```
                      +----------------+
                      | dim_customers  |
                      | customer_key   |
                      | name, country  |
                      +-------+--------+
                              |
 +---------------+    +-------+---------+    +---------------+
 | dim_products  |----|   fct_orders    |----|   dim_dates   |
 | product_key   |    | order_key       |    | date_key      |
 | sku, category |    | customer_key    |    | month, year   |
 +---------------+    | product_key     |    +---------------+
                      | date_key        |
                      | quantity, amount|      a "star": one fact in the middle,
                      +-----------------+      dimensions around it
```

Almost every business question becomes: **aggregate a fact, grouped and filtered by dimension attributes.** "Revenue (fact) by country (dimension) for 2026 (dimension)."

**Grain** is the one-sentence answer to "what does one row mean?" (`fct_orders`: one row per order). Decide it first.

## Mental model 2: layers, each with one job

```
 SOURCES        STAGING              MARTS
 (raw, as       (one model per       (facts and dimensions,
  loaded)        source table:        shaped for the business)
                 rename, cast,
                 nothing else)

 raw.orders --> stg_orders ----+
                               +--> fct_orders
 raw.customers -> stg_customers +--> dim_customers
```

- Staging is where source quirks are absorbed once, so nothing downstream ever touches raw names or types.
- Marts are where business logic lives.
- You may see the same idea called bronze / silver / gold ("medallion"). Same layering, different names.

## Mental model 3: slowly changing dimensions are about keeping or losing the past

A customer moves from India to Singapore. What should last year's revenue-by-country report say?

```
 Type 1: overwrite                      Type 2: add a version
 id  country                            id  country  valid_from  valid_to    is_current
 1   SG        (India is forgotten)     1   IN       2026-01-01  2026-06-10  false
                                        1   SG       2026-06-10  NULL        true
```

- **Type 1** is simple; history is rewritten. Last year's revenue silently moves to Singapore.
- **Type 2** keeps every version with a validity interval. A fact row joins to the version that was valid when the event happened, so history stays true.

```
 timeline for customer 1:
 |------ IN ------|------------ SG ------------>
 Jan            Jun 10
        ^ order in March joins to the IN version
```

## Mental model 4: dbt is a compiler and a dependency sorter for SELECT statements

You write SELECT statements. dbt does everything around them.

```
 models/fct_orders.sql                       what dbt runs in Snowflake
 --------------------------                  -------------------------------------
 select ... from {{ ref('stg_orders') }}     CREATE TABLE analytics.fct_orders AS
                                             select ... from analytics.stg_orders
```

- `{{ ref('x') }}` does two jobs: it is replaced with the real table name, and it tells dbt "this model depends on x". From all the refs, dbt builds a graph and runs models in the right order.
- `{{ source('raw','orders') }}` is the same idea for tables dbt does not build.
- dbt holds no data and has no engine. Every bit of work is SQL executed by your Snowflake warehouse.

```
 source: raw.orders --> stg_orders --+--> fct_orders --> mart_daily_revenue
 source: raw.customers -> stg_customers --> dim_customers --^
                 (dbt derives this graph from ref() and source() calls)
```

**Materialisation** is how a model is stored. The SELECT stays the same; you change one config line.

| Materialisation | What dbt creates | Use when |
| --- | --- | --- |
| `view` | a view | light transformations, staging |
| `table` | a table, rebuilt in full each run | small or medium marts |
| `incremental` | a table; later runs process only new rows | large facts |
| `ephemeral` | nothing; inlined as a CTE | reusable snippets |

An incremental model has two behaviours in one file:

```
 first run            : build the whole table
 later runs           : select only rows newer than what is already there, then merge them in
 ({% if is_incremental() %} ... {% endif %} wraps the "only newer rows" filter)
```

**Tests** are queries that should return zero rows ("find duplicates of this key"). **Snapshots** are dbt's built-in Type 2: point one at a source table and dbt maintains the `dbt_valid_from` / `dbt_valid_to` history for you.

## Mental model 5: transformation is not orchestration

```
 dbt answers:           WHAT to build and in what order (within the warehouse)
 an orchestrator answers: WHEN to run, what to do on failure, what else must happen first
```

```
 [extract/load] --> [dbt build] --> [data checks] --> [notify / publish]
        \________________ orchestrator schedules, retries, alerts ________________/
```

| Option | Good for | Limits |
| --- | --- | --- |
| Snowflake tasks | pipelines entirely inside Snowflake | nothing outside Snowflake |
| Airflow / Dagster | many systems, dependencies, backfills, visibility | another system to run |
| A cron job and a script | one small pipeline | no retries, no visibility |

The CI idea in one line: build the changed models in a separate schema (often on a zero-copy clone), run the tests there, and only then promote.

## Common misconceptions

- "dbt moves or loads data." It only transforms what is already in the warehouse.
- "Incremental is always better." It is more complex and can silently miss late-arriving rows. Use it when a full rebuild is too slow or too costly.
- "Tests prove the numbers are right." They prove assumptions hold (keys unique, values present), which catches most breakages, not all.
- "A star schema is old-fashioned." It remains the shape that business questions and BI tools fit best.

## Check your model

1. A customer changes country. With Type 1, what happens to last year's revenue by country?
2. You change `fct_orders` from `table` to `incremental`. What must you add to the SQL, and what new risk appears?
3. Why does dbt not need to be told the order to run models in?

## References

- dbt docs: [What is dbt?](https://docs.getdbt.com/docs/introduction)
- dbt docs: [Materialisations](https://docs.getdbt.com/docs/build/materializations), [Incremental models](https://docs.getdbt.com/docs/build/incremental-models), [Snapshots](https://docs.getdbt.com/docs/build/snapshots), [Data tests](https://docs.getdbt.com/docs/build/data-tests), [Sources](https://docs.getdbt.com/docs/build/sources)
- dbt guide: [How we structure our dbt projects](https://docs.getdbt.com/best-practices/how-we-structure/1-guide-overview)
- dbt blog: [Building a Kimball dimensional model with dbt](https://docs.getdbt.com/blog/kimball-dimensional-model)
- Kimball Group: [Dimensional modelling techniques](https://www.kimballgroup.com/data-warehouse-business-intelligence-resources/kimball-techniques/dimensional-modeling-techniques/) (facts, dimensions, grain, SCD types)
- dbt docs: [Snowflake setup](https://docs.getdbt.com/docs/core/connect-data-platform/snowflake-setup)
