---
title: Week 4 concepts - Snowpark and where Python actually runs
status: final
audience: learner reading before the Week 4 lab
decision_needed: no
tl;dr: A Snowpark DataFrame is a lazy query recipe, not data - nothing runs until an action. Snowpark compiles to SQL, so warehouse performance rules still apply. Bring code to the data: UDFs and procedures run inside Snowflake with Snowflake's Python, not your venv's. Use a session from a named connection; never hard-code credentials.
date: 2026-12-15
related: ../ROADMAP.md#week-4-snowpark-and-python, ../PROGRESS.md#week-4-snowpark-and-python
---

# Week 4 concepts - Snowpark and where Python actually runs

## TL;DR / Bottom Line

A Snowpark DataFrame holds no rows - it is a description of a query that grows as you chain methods. Nothing happens until you ask for a result. Snowpark compiles to Snowflake SQL, so everything from Weeks 1-3 and 6 (pruning, warehouse size) applies unchanged. Bring the code to the data: UDFs and stored procedures run inside Snowflake, never download data to your laptop to compute on it.

## Mental model 1: a Snowpark DataFrame is a recipe, not a bowl of data

A pandas DataFrame holds rows in your laptop's memory. A Snowpark DataFrame holds no rows at all. It is a description of a query that grows as you chain methods.

```
 orders = session.table("ORDERS")              recipe: SELECT * FROM ORDERS
 big    = orders.filter(col("AMOUNT") > 100)   recipe: ... WHERE AMOUNT > 100
 by_day = big.group_by("DAY").count()          recipe: ... GROUP BY DAY
                                               ---- nothing has been sent yet ----
 by_day.show()                                 ACTION: SQL is generated, sent, executed
```

```
   YOUR LAPTOP                                   SNOWFLAKE
 +----------------------+     SQL text        +---------------------------+
 | Python process       | ------------------> | warehouse runs the query  |
 | builds a query plan  |                     | against micro-partitions  |
 | (no data here)       | <------------------ |                           |
 +----------------------+   only the result   +---------------------------+
                            of the action
```

| Transformations (lazy, just extend the recipe) | Actions (run a query) |
| --- | --- |
| `select`, `filter`, `with_column`, `join`, `group_by`, `agg`, `sort` | `show`, `collect`, `count`, `to_pandas`, `save_as_table` |

What this predicts:

- A 10-billion-row table is fine to "load" into a Snowpark DataFrame. You loaded a recipe.
- Performance is SQL performance. Everything from Weeks 1-3 and 6 applies unchanged.
- `df.queries` or `df.explain()` shows the SQL. If you can read it, you can debug it.
- Each action re-runs the recipe. Calling `count()` then `show()` runs two queries.

## Mental model 2: bring the code to the data, not the data to the code

```
  pandas way                                 Snowpark way
  ----------                                 ------------
  table --(download all rows)--> laptop      laptop --(send recipe)--> warehouse
  compute on laptop                          compute next to the data
  --(upload result)--> table                 result written directly to a table
```

`to_pandas()` switches from the right-hand picture to the left-hand one: every row travels to your machine. Use it for small, already-aggregated results, never as a first step.

## Mental model 3: UDFs and procedures are your code, shipped and run inside Snowflake

```
 your function  --serialise + upload-->  stage  -->  runs in a Python sandbox
 (laptop)                                             inside Snowflake, on the warehouse
```

Consequences:

- The code runs with **Snowflake's** Python runtime and packages, not your venv's. A package you have locally may not exist there.
- It cannot see your laptop: no local files, no environment variables, and no internet unless explicitly configured.
- **Temporary** registration lasts for the session. **Permanent** registration stores the code on a stage so SQL users and tasks can call it later.

| | Python UDF | Python stored procedure |
| --- | --- | --- |
| Called as | `SELECT f(col) FROM t` | `CALL p()` |
| Receives | one row's values (or a batch) | a `Session` it can run queries with |
| Typical use | a per-row calculation SQL cannot express | a multi-step job: read, transform, write |
| Analogy | a formula in a cell | a script run on the server |

A stored procedure that uses the DataFrame API is still pushing SQL down. The procedure itself is a thin coordinator; the warehouse does the heavy lifting.

## Mental model 4: a session is a logged-in connection with a context

A `Session` is the same thing as a Snowsight worksheet's connection: a user, a role, a warehouse, a database and a schema. Everything you learned about context in Week 1 applies. Credentials belong in a connection file or secret store, referenced by name, never in the script.

```
 script --> "use connection 'learn'" --> ~/.snowflake/connections.toml --> key file --> Snowflake
            (name only, safe to commit)   (outside the repo)               (outside the repo)
```

## When to use what

| Situation | Reach for |
| --- | --- |
| Set-based transformation expressible in SQL | SQL or dbt first; Snowpark if you want Python structure, tests and reuse |
| Logic built dynamically (loop over many tables, config-driven columns) | Snowpark DataFrame API |
| Per-row logic with a Python library (parsing, scoring) | Python UDF (vectorised if large) |
| Multi-step job that must run inside Snowflake on a schedule | Python stored procedure + task |
| Small result for a chart or a local test | `to_pandas()` |

## Common misconceptions

- "Snowpark is Spark." The API looks similar, but there is no Spark cluster. It compiles to Snowflake SQL.
- "Snowpark is faster than SQL." It is SQL. It is a different way to write it.
- "My UDF can use whatever I pip-installed." Only what is available inside Snowflake's runtime.
- "Python UDFs are free flexibility." They are slower than built-in functions for the same job; prefer built-ins when they exist.

## Check your model

1. `df = session.table("BIG"); n = df.count(); df.show()`. How many queries ran?
2. Your stored procedure calls `open("config.json")`. What happens, and why?
3. Why does `df.filter(...)` on a billion rows return instantly?

## References

- Docs: [Snowpark Python developer guide](https://docs.snowflake.com/en/developer-guide/snowpark/python/index)
- Docs: [Working with DataFrames](https://docs.snowflake.com/en/developer-guide/snowpark/python/working-with-dataframes) (lazy evaluation, actions)
- Docs: [Creating a session](https://docs.snowflake.com/en/developer-guide/snowpark/python/creating-session)
- Docs: [Creating UDFs](https://docs.snowflake.com/en/developer-guide/snowpark/python/creating-udfs), [Creating stored procedures](https://docs.snowflake.com/en/developer-guide/snowpark/python/creating-sprocs)
- Docs: [Introduction to Python UDFs](https://docs.snowflake.com/en/developer-guide/udf/python/udf-python-introduction)
- Docs: [Key-pair authentication](https://docs.snowflake.com/en/user-guide/key-pair-auth)
