---
title: Snowflake Data Engineering Roadmap - 6-week learning plan
status: final
audience: learner working through the lab
decision_needed: no
tl;dr: Six weeks, 10-12 hours/week, strong Python and basic SQL going in; SQL-heavy in Weeks 1-2, Snowpark in Week 4, dbt in Week 5, performance/cost/governance plus a capstone in Week 6.
date: 2026-12-15
related: README.md, PROGRESS.md, week-0N-*/CONCEPTS.md
---

# Snowflake Data Engineering Roadmap

**Profile:** strong Python, basic SQL. **Goal:** data engineering. **Pace:** 10-12 hours/week for 6 weeks.

Because SQL is the weaker side, Weeks 1-2 are SQL-heavy. Python (Snowpark) arrives in Week 4, once the SQL foundation is in place - Snowpark generates SQL, so it makes more sense after you can read what it produces.

**Suggested weekly rhythm:** ~3h reading, ~6h lab, ~1h review and notes. Each week lists a more specific split.

Each week starts with its `CONCEPTS.md`: build the mental model first, then read the docs, then do the lab. Come back to the "Check your model" questions after the lab.

| Week | Theme | Lab folder |
| --- | --- | --- |
| 1 | Foundations and architecture | `week-01-foundations/` |
| 2 | SQL depth and data loading | `week-02-sql-loading/` |
| 3 | Pipelines inside Snowflake | `week-03-pipelines/` |
| 4 | Snowpark and Python | `week-04-snowpark/` |
| 5 | dbt, modelling and orchestration | `week-05-dbt-modelling/` |
| 6 | Performance, cost, governance, capstone | `week-06-performance-capstone/` |

---

## Week 1 - Foundations and architecture

**Concept guide (read first):** [week-01-foundations/CONCEPTS.md](week-01-foundations/CONCEPTS.md) - mental models, diagrams and references.

**Objectives**

- Explain the three layers (storage, compute, cloud services) and why separating storage from compute matters.
- Navigate the object hierarchy: account > database > schema > table/view/stage.
- Create and size a warehouse; explain auto-suspend/resume and per-second billing with the 60-second minimum.
- Use roles: privileges go to roles, roles go to users, and what the system roles are for.
- Write joins, aggregations, CTEs and subqueries confidently.

**Time split (~11h):** account + tools setup 2h | architecture reading 2h | RBAC + warehouses 1.5h | SQL practice lab 5h | review 0.5h

**Resources**

- [Key concepts and architecture](https://docs.snowflake.com/en/user-guide/intro-key-concepts)
- [Snowflake in 20 minutes](https://docs.snowflake.com/en/user-guide/tutorials/snowflake-in-20minutes)
- [Trial accounts](https://docs.snowflake.com/en/user-guide/admin-trial-account)
- [Virtual warehouses overview](https://docs.snowflake.com/en/user-guide/warehouses-overview) and [compute cost](https://docs.snowflake.com/en/user-guide/cost-understanding-compute)
- [Access control overview](https://docs.snowflake.com/en/user-guide/security-access-control-overview)
- [Micro-partitions and data clustering](https://docs.snowflake.com/en/user-guide/tables-clustering-micropartitions)
- [TPC-H sample data](https://docs.snowflake.com/en/user-guide/sample-data-tpch)
- [Snowflake CLI](https://docs.snowflake.com/en/developer-guide/snowflake-cli/index), [VS Code extension](https://docs.snowflake.com/en/user-guide/vscode-ext)
- Quickstart: [Getting Started with Snowflake - Zero to Snowflake](https://quickstarts.snowflake.com/guide/getting_started_with_snowflake/index.html)

**You can now...**

- [ ] Draw the architecture from memory and say which layer a given cost comes from.
- [ ] Explain why a query against `LEARN_DB` fails under a role with no USAGE on the database.
- [ ] Write a 3-table join with a CTE and a GROUP BY without looking anything up.

---

## Week 2 - SQL depth and data loading

**Concept guide (read first):** [week-02-sql-loading/CONCEPTS.md](week-02-sql-loading/CONCEPTS.md) - mental models, diagrams and references.

**Objectives**

- Use window functions (ranking, running totals, LAG/LEAD) and filter them with QUALIFY.
- Upsert with MERGE; reshape with PIVOT.
- Load CSV and JSON through stages and file formats with COPY INTO; handle bad rows; read load metadata.
- Query semi-structured data: VARIANT, path notation, casting, LATERAL FLATTEN.
- Choose between permanent/transient/temporary tables; use Time Travel, UNDROP and zero-copy clones.

**Time split (~12h):** window functions + QUALIFY 3h | loading (stages, COPY, errors) 3h | semi-structured 2.5h | MERGE 1.5h | Time Travel + cloning 1.5h | review 0.5h

**Resources**

- [Window functions](https://docs.snowflake.com/en/sql-reference/functions-window), [QUALIFY](https://docs.snowflake.com/en/sql-reference/constructs/qualify), [PIVOT](https://docs.snowflake.com/en/sql-reference/constructs/pivot), [MERGE](https://docs.snowflake.com/en/sql-reference/sql/merge)
- [Overview of data loading](https://docs.snowflake.com/en/user-guide/data-load-overview), [COPY INTO table](https://docs.snowflake.com/en/sql-reference/sql/copy-into-table)
- [Semi-structured data intro](https://docs.snowflake.com/en/user-guide/semistructured-intro), [Querying semi-structured data](https://docs.snowflake.com/en/user-guide/querying-semistructured)
- [Temporary and transient tables](https://docs.snowflake.com/en/user-guide/tables-temp-transient)
- [Time Travel](https://docs.snowflake.com/en/user-guide/data-time-travel), [Cloning](https://docs.snowflake.com/en/user-guide/object-clone)

**You can now...**

- [ ] Return "latest row per key" three ways (QUALIFY, subquery, MERGE target) and say which you prefer.
- [ ] Load a file with some bad rows, keep the good ones, and list what was rejected and why.
- [ ] Turn a nested JSON array into one row per element.
- [ ] Recover a table you dropped five minutes ago.

---

## Week 3 - Pipelines inside Snowflake

**Concept guide (read first):** [week-03-pipelines/CONCEPTS.md](week-03-pipelines/CONCEPTS.md) - mental models, diagrams and references.

**Objectives**

- Explain how Snowpipe differs from bulk COPY (serverless, event- or REST-driven, per-file billing).
- Capture changes with streams and understand offsets and what "consuming" a stream means.
- Schedule work with tasks; build a small task graph; monitor runs with TASK_HISTORY.
- Build the same pipeline declaratively with Dynamic Tables and reason about target lag and refresh mode.
- Write SQL and Python UDFs and a stored procedure, and know when each is appropriate.

**Time split (~12h):** streams 2h | tasks + task graphs 2.5h | stream+task pipeline lab 3h | Dynamic Tables rebuild 2.5h | UDFs + procedures 1.5h | review 0.5h

**Resources**

- [Snowpipe](https://docs.snowflake.com/en/user-guide/data-load-snowpipe-intro)
- [Streams](https://docs.snowflake.com/en/user-guide/streams-intro), [Tasks](https://docs.snowflake.com/en/user-guide/tasks-intro)
- [Dynamic tables](https://docs.snowflake.com/en/user-guide/dynamic-tables-about), [Create a dynamic table](https://docs.snowflake.com/en/user-guide/dynamic-tables-create), [Dynamic tables compared to streams and tasks](https://docs.snowflake.com/en/user-guide/dynamic-tables-comparison)
- [Stored procedures](https://docs.snowflake.com/en/developer-guide/stored-procedure/stored-procedures-overview), [UDFs](https://docs.snowflake.com/en/developer-guide/udf/udf-overview)

**You can now...**

- [ ] Explain why a stream is empty after a successful MERGE that read from it.
- [ ] Decide between streams+tasks and Dynamic Tables for a given requirement, and justify it.
- [ ] Find out why last night's task run failed.

---

## Week 4 - Snowpark and Python

**Concept guide (read first):** [week-04-snowpark/CONCEPTS.md](week-04-snowpark/CONCEPTS.md) - mental models, diagrams and references.

**Objectives**

- Create a session from a named connection; never hard-code credentials.
- Use the DataFrame API: select, filter, join, group, window; understand lazy evaluation and inspect the generated SQL.
- Register Python UDFs and stored procedures; understand where the code actually runs.
- Move data between pandas and Snowflake with `write_pandas` / `to_pandas`, and know when not to.
- Trigger a Python stored procedure from a task.

**Time split (~11h):** setup + sessions + key-pair 1.5h | DataFrame API 3.5h | UDFs + stored procedures 2.5h | pandas interop + connector 1.5h | task-triggered procedure lab 1.5h | review 0.5h

**Resources**

- [Snowpark Python developer guide](https://docs.snowflake.com/en/developer-guide/snowpark/python/index), [Setup](https://docs.snowflake.com/en/developer-guide/snowpark/python/setup), [Creating a session](https://docs.snowflake.com/en/developer-guide/snowpark/python/creating-session)
- [Working with DataFrames](https://docs.snowflake.com/en/developer-guide/snowpark/python/working-with-dataframes)
- [Creating UDFs](https://docs.snowflake.com/en/developer-guide/snowpark/python/creating-udfs), [Creating stored procedures](https://docs.snowflake.com/en/developer-guide/snowpark/python/creating-sprocs)
- [Python connector](https://docs.snowflake.com/en/developer-guide/python-connector/python-connector), [pandas with the connector](https://docs.snowflake.com/en/developer-guide/python-connector/python-connector-pandas)
- [Key-pair authentication](https://docs.snowflake.com/en/user-guide/key-pair-auth)

**You can now...**

- [ ] Predict roughly what SQL a Snowpark expression produces, then check with `df.queries`.
- [ ] Explain why `df.to_pandas()` on a large table is a mistake and what to do instead.
- [ ] Deploy a permanent Python stored procedure and call it from SQL.

---

## Week 5 - dbt, modelling and orchestration

**Concept guide (read first):** [week-05-dbt-modelling/CONCEPTS.md](week-05-dbt-modelling/CONCEPTS.md) - mental models, diagrams and references.

**Objectives**

- Model data dimensionally: facts, dimensions, grain; layer it (staging > intermediate > marts).
- Implement SCD Type 2 by hand once, then with a dbt snapshot.
- Build a dbt project: sources, staging models, marts, data tests, an incremental model, docs.
- Compare orchestration options: Snowflake tasks vs. an external orchestrator (Airflow/Dagster), and where dbt fits.
- Understand the basics of CI for SQL: build in a separate schema/clone, run tests, then promote.

**Time split (~12h):** modelling concepts + hand-written SCD2 2.5h | dbt setup + sources + staging 2.5h | marts + tests 2.5h | incremental + snapshot 2.5h | orchestration + CI reading 1.5h | review 0.5h

**Resources**

- [dbt Snowflake setup](https://docs.getdbt.com/docs/core/connect-data-platform/snowflake-setup)
- [How we structure our dbt projects](https://docs.getdbt.com/best-practices/how-we-structure/1-guide-overview)
- [Sources](https://docs.getdbt.com/docs/build/sources), [Data tests](https://docs.getdbt.com/docs/build/data-tests), [Incremental models](https://docs.getdbt.com/docs/build/incremental-models), [Snapshots](https://docs.getdbt.com/docs/build/snapshots)
- Book (optional): *The Data Warehouse Toolkit* (Kimball), chapters 1-3 for dimensional modelling fundamentals

**You can now...**

- [ ] State the grain of every model you built in one sentence.
- [ ] Explain what an incremental model does on its first run versus later runs.
- [ ] Add a column to a dimension and say what happens to history.

---

## Week 6 - Performance, cost, governance and capstone

**Concept guide (read first):** [week-06-performance-capstone/CONCEPTS.md](week-06-performance-capstone/CONCEPTS.md) - mental models, diagrams and references.

**Objectives**

- Read a Query Profile: find the expensive operator, check partitions scanned vs. total, spot spilling.
- Explain pruning and when a clustering key, search optimisation or a materialised view is (and is not) worth paying for.
- Name the three caches (result, metadata, warehouse/local disk) and what invalidates each.
- Track spend with ACCOUNT_USAGE views and control it with resource monitors and warehouse settings.
- Apply a masking policy and a row access policy; share data through a secure view.
- Ship an end-to-end pipeline and defend its design.

**Time split (~12h):** performance 3h | cost 1.5h | governance 2h | capstone 5h | review 0.5h

**Resources**

- [Query Profile](https://docs.snowflake.com/en/user-guide/ui-query-profile)
- [Clustering keys](https://docs.snowflake.com/en/user-guide/tables-clustering-keys), [Search optimisation](https://docs.snowflake.com/en/user-guide/search-optimization-service), [Materialised views](https://docs.snowflake.com/en/user-guide/views-materialized)
- [Persisted query results (result cache)](https://docs.snowflake.com/en/user-guide/querying-persisted-results)
- [Resource monitors](https://docs.snowflake.com/en/user-guide/resource-monitors), [Account Usage](https://docs.snowflake.com/en/sql-reference/account-usage)
- [Dynamic data masking](https://docs.snowflake.com/en/user-guide/security-column-ddm-intro), [Row access policies](https://docs.snowflake.com/en/user-guide/security-row-intro), [Secure data sharing](https://docs.snowflake.com/en/user-guide/data-sharing-intro)

**You can now...**

- [ ] Take a slow query, say why it is slow from the profile, and fix it or explain why it cannot be fixed cheaply.
- [ ] Answer "what did we spend last week, and on what?" from SQL.
- [ ] Show the same table returning different rows and values to two roles.
- [ ] Walk someone through your capstone and justify each design choice.

---

## After the six weeks

- **SnowPro Core certification:** you will have covered most of the exam domains hands-on. Add focused reading on editions, data sharing, replication/failover and the security features you did not touch. Free courses are at [Snowflake University](https://learn.snowflake.com/).
- **Apache Iceberg tables:** open table format managed or read by Snowflake - [docs](https://docs.snowflake.com/en/user-guide/tables-iceberg).
- **Cortex AI functions:** LLM functions callable from SQL - [docs](https://docs.snowflake.com/en/user-guide/snowflake-cortex/aisql). Needs a credit card on a trial account.
- **External orchestration:** rebuild the capstone schedule in Airflow or Dagster.
- **A cloud bucket:** redo the Week 2-3 loading with an external stage, a storage integration and auto-ingest Snowpipe.
