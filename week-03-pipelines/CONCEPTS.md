---
title: Week 3 concepts - pipelines inside Snowflake
status: final
audience: learner reading before the Week 3 lab
decision_needed: no
tl;dr: Three things every pipeline needs: get data in (Snowpipe/COPY), know what changed (stream), and do something on a schedule (task). Dynamic Tables do 2+3 declaratively; streams+tasks do it imperatively. Snowpipe is COPY triggered by file arrival. UDFs answer; procedures act.
date: 2026-12-15
related: ../ROADMAP.md#week-3-pipelines-inside-snowflake, ../PROGRESS.md#week-3-pipelines-inside-snowflake
---

# Week 3 concepts - pipelines inside Snowflake

## TL;DR / Bottom Line

Every pipeline needs three things: get data in, know what changed, and do something on a schedule.

```
 1. GET IT IN          2. KNOW WHAT CHANGED        3. DO SOMETHING, ON A SCHEDULE
 Snowpipe / COPY       Stream                      Task
                       \__________________________________/
                         or let Snowflake do 2 + 3 for you:
                                 Dynamic Table
```

Read this before the lab.

## Mental model 1: a stream is a bookmark, not a copy

A table is a timeline of versions (Week 2). A stream is a bookmark placed on that timeline. Reading the stream returns "everything that changed between my bookmark and now".

```
 RAW.ORDERS versions:   v1 ---- v2 ---- v3 ---- v4 ---- v5 (now)
                                 ^
                              bookmark (stream offset)

 SELECT * FROM stream   -> the changes from v2 to v5       bookmark does NOT move
 INSERT/MERGE ... FROM stream, then COMMIT                  bookmark jumps to v5
```

What this predicts:

- A stream stores no data, so it is cheap. It needs the table's history to still exist.
- Looking is free; **consuming** happens only when a DML statement that reads the stream commits. If that statement fails, the bookmark stays put and nothing is lost. This is what makes stream pipelines reliable.
- One bookmark, one reader. Two consumers need two streams, or the first one moves the bookmark past data the second never saw.
- A bookmark left unread for longer than the table's retention can fall off the end of the timeline. The stream is then **stale** and must be recreated.

Each row in a stream carries `METADATA$ACTION` (INSERT or DELETE) and `METADATA$ISUPDATE`; an update appears as a DELETE plus an INSERT pair. An append-only stream records inserts only, which is cheaper and is all you need for append-only raw tables.

## Mental model 2: a task is an alarm clock holding one statement

```
 TASK = when (schedule or "after another task")
      + optional condition (WHEN stream has data)
      + compute (a warehouse, or serverless)
      + one SQL statement or procedure call
```

Tasks chain into a graph: one root with a schedule, children that run after their parents.

```
        [ root: MERGE from stream ]      every 5 min, only if the stream has data
                    |
        [ child: rebuild DAILY_REVENUE ] runs when the root succeeds
```

- Tasks are created **suspended**. A resumed task is a running cost.
- `WHEN SYSTEM$STREAM_HAS_DATA(...)` means an empty run never starts the warehouse.
- The task runs as its owner role, not as you.

## Mental model 3: a dynamic table is a query plus a freshness promise

With streams and tasks you say **how**: track changes, merge them, schedule it. With a dynamic table you say **what**: "this table should always equal the result of this query, no more than N minutes stale". Snowflake works out the change tracking, the incremental merge and the schedule.

```
 streams + tasks  (imperative)                dynamic tables  (declarative)

 CREATE STREAM ...                            CREATE DYNAMIC TABLE clean
 CREATE TASK ... WHEN stream has data           TARGET_LAG = '5 minutes'
   AS MERGE INTO clean USING stream ...         AS SELECT ... FROM raw
 CREATE TASK ... AFTER ...                        QUALIFY ROW_NUMBER() ... = 1;
 ALTER TASK ... RESUME
```

Two terms:

- **Target lag**: how stale you allow the table to be. `DOWNSTREAM` means "only as fresh as whatever reads me needs".
- **Refresh mode**: `INCREMENTAL` processes only changes; `FULL` recomputes everything. Some query shapes cannot be done incrementally, and Snowflake tells you which mode it chose in `SHOW DYNAMIC TABLES`.

```
 RAW.ORDERS --> [ DT: orders_clean, lag = DOWNSTREAM ] --> [ DT: daily_revenue, lag = 5 min ]
                 Snowflake refreshes these in dependency order to keep the promise
```

## Choosing between them

| You need... | Use |
| --- | --- |
| A table that is a pure function of other tables (filter, join, dedupe, aggregate) | Dynamic table |
| Side effects: call a procedure, send a notification, write to several targets | Stream + task |
| To run at an exact time (06:00 daily) rather than "within N minutes" | Task |
| Custom merge rules, deletes, or procedural logic | Stream + task |
| The least code to maintain | Dynamic table |

Rule of thumb: start with a dynamic table; reach for streams and tasks when you hit something it cannot express.

## Mental model 4: Snowpipe is a COPY that someone else presses for you

```
 file lands in bucket --> cloud event notification --> Snowpipe queue --> serverless COPY --> table
                                                         (no warehouse of yours is involved)
```

- Same `COPY INTO` statement, wrapped in a pipe object and triggered by file arrival instead of by you.
- Runs on Snowflake-managed compute, billed for the work done, so it suits a steady trickle of small files. Large batches a few times a day are cheaper with plain COPY on a warehouse.
- Latency is typically about a minute, not instant.

## Mental model 5: functions answer, procedures act

```
 UDF (function)                         STORED PROCEDURE
 SELECT my_udf(col) FROM t              CALL my_proc(args)
 returns a value for each row           runs a sequence of statements
 lives inside a query                   stands alone
 should not change anything             exists to change things (DDL, DML, control flow)
```

Reach for a UDF when built-in SQL cannot express a calculation. Reach for a procedure when you need several steps, branching, loops or error handling. Built-in functions are faster than a Python UDF doing the same thing, because a Python UDF moves rows in and out of a sandboxed interpreter.

## Common misconceptions

- "Selecting from a stream empties it." Only committed DML that reads it does.
- "A stream copies the changed rows somewhere." It stores an offset; rows are read from the table's own history.
- "Dynamic tables are materialised views." A materialised view covers one table with limited SQL and is used transparently by the optimiser; a dynamic table can join and chain, and you query it by name.
- "Snowpipe is real-time." It is near-real-time micro-batching.
- "A suspended task still costs a little." It costs nothing, but a resumed one that you forgot does.

## Check your model

1. A task's MERGE fails halfway. What is in the stream on the next run?
2. Two downstream tables need the changes from `RAW.ORDERS`. How many streams?
3. A dynamic table has a 1-hour target lag and its source changes every second. Roughly how often does it refresh?

## References

- Docs: [Introduction to streams](https://docs.snowflake.com/en/user-guide/streams-intro)
- Docs: [Introduction to tasks](https://docs.snowflake.com/en/user-guide/tasks-intro), [Task graphs](https://docs.snowflake.com/en/user-guide/tasks-graphs)
- Docs: [Dynamic tables](https://docs.snowflake.com/en/user-guide/dynamic-tables-about), [refresh modes](https://docs.snowflake.com/en/user-guide/dynamic-tables/refresh-modes), [target lag](https://docs.snowflake.com/en/user-guide/dynamic-tables/target-lag)
- Docs: [Dynamic tables compared to streams and tasks, and materialised views](https://docs.snowflake.com/en/user-guide/dynamic-tables-comparison)
- Docs: [Snowpipe](https://docs.snowflake.com/en/user-guide/data-load-snowpipe-intro)
- Docs: [UDF overview](https://docs.snowflake.com/en/developer-guide/udf/udf-overview), [Stored procedures overview](https://docs.snowflake.com/en/developer-guide/stored-procedure/stored-procedures-overview), [Snowflake Scripting](https://docs.snowflake.com/en/developer-guide/snowflake-scripting/index)
- Article: [Dynamic tables](https://select.dev/posts/snowflake-dynamic-tables) (SELECT)
