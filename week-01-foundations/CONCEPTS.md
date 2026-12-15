---
title: Week 1 concepts - how Snowflake is put together
status: final
audience: learner reading before the Week 1 lab
decision_needed: no
tl;dr: Snowflake separates storage (one copy of your data in object storage) from compute (virtual warehouses you rent by the second) and cloud services (the front desk handling security, optimisation and metadata).
date: 2026-12-15
related: ../README.md#one-time-setup, ../ROADMAP.md#week-1-foundations-and-architecture, ../PROGRESS.md#week-1-foundations-and-architecture
---

# Week 1 concepts - how Snowflake is put together

## TL;DR / Bottom Line

Read this before the lab. The aim is a picture in your head that lets you predict what Snowflake will do, not a list of features. Storage holds one immutable copy of your data; compute warehouses fetch it independently; cloud services handles security, optimisation and metadata.

## Mental model 1: a library, reading rooms and a front desk

- **Storage** is the library's shelves: one shared copy of every book (table), kept in cloud object storage.
- **Compute** is a set of reading rooms (virtual warehouses). You rent a room by the second. Rooms do not own books; they fetch pages from the shelves. Two rooms never get in each other's way.
- **Cloud services** is the front desk: it knows where every page is (metadata), checks your library card (security), plans the fastest way to answer a question (optimiser) and keeps the catalogue consistent (transactions).

```
                         you (Snowsight, CLI, Python, dbt)
                                      |
        +-----------------------------v------------------------------+
        |                     CLOUD SERVICES                          |
        |  login + access control | optimiser | metadata | txn mgmt   |   always on,
        +-------+---------------------+---------------------+---------+   shared
                |                     |                     |
        +-------v-------+     +-------v-------+     +-------v-------+
        |  WAREHOUSE A  |     |  WAREHOUSE B  |     |  WAREHOUSE C  |     COMPUTE
        |  X-Small      |     |  Large        |     |  (suspended)  |     independent,
        |  loading      |     |  dashboards   |     |  costs nothing|     billed per second
        +-------+-------+     +-------+-------+     +---------------+
                |                     |
        +-------v---------------------v-------------------------------+
        |                        STORAGE                              |   one copy,
        |   tables = many immutable, compressed, columnar             |   billed per
        |   micro-partitions in cloud object storage                  |   TB per month
        +-------------------------------------------------------------+
```

What this predicts:

- Loading data on warehouse A does not slow dashboards on warehouse B. They share data, not CPU.
- A suspended warehouse costs nothing, and your data is still there. Storage and compute are billed separately.
- `SHOW TABLES` or `DESCRIBE` work with no warehouse running: the front desk answers from metadata.
- Doubling a warehouse's size doubles its cost per second. If the query finishes in half the time, the bill is the same.

## Mental model 2: a table is a stack of sealed boxes with labels

A table is not one file. It is thousands of **micro-partitions**: sealed (immutable) boxes of rows, stored column by column and compressed. Each box has a label recording, for every column, the minimum and maximum value inside.

```
 ORDERS table
 +-------------------+  +-------------------+  +-------------------+
 | micro-partition 1 |  | micro-partition 2 |  | micro-partition 3 |
 | date: Jan 1-Jan 9 |  | date: Jan 9-Jan 20|  | date: Jan 20-Feb 2|   <- label (metadata)
 | [order_id column] |  | [order_id column] |  | [order_id column] |
 | [date column    ] |  | [date column    ] |  | [date column    ] |   <- data, by column
 | [amount column  ] |  | [amount column  ] |  | [amount column  ] |
 +-------------------+  +-------------------+  +-------------------+

 WHERE date = 'Jan 15'  ->  read the labels, open only box 2      (pruning)
 SELECT SUM(amount)     ->  open only the amount column of a box  (columnar)
```

What this predicts:

- "Updating a row" cannot edit a box. Snowflake writes a new box and retires the old one. The retired boxes are what make Time Travel and cloning (Week 2) nearly free.
- There are no indexes to create. Speed comes from skipping boxes, so how the data is ordered inside the table matters (Week 6).
- `SELECT *` costs more than selecting three columns, because more columns are read from each box.

## Mental model 3: containers and context

```
 ACCOUNT
  +-- WAREHOUSE (compute; not inside any database)
  +-- ROLE, USER
  +-- DATABASE
       +-- SCHEMA
            +-- TABLE, VIEW, STAGE, FILE FORMAT, STREAM, TASK, FUNCTION, PROCEDURE ...
```

Every query runs with four pieces of **context**: a role (what am I allowed to do), a warehouse (what computes it), and a database and schema (where unqualified names are looked up). Most "object does not exist or not authorized" errors are a wrong role or a wrong database/schema, not a missing object.

## Mental model 4: access is keys on key rings

Privileges are never given to people. They are attached to **roles**; roles are given to users and to other roles.

```
            ACCOUNTADMIN            (billing, account settings - use rarely)
             /        \
     SECURITYADMIN    SYSADMIN      (grants / users)   (owns databases, warehouses)
          |              |
      USERADMIN      LEARN_ROLE     (your custom role, granted "up" to SYSADMIN)
                         |
                  privileges on objects
          PUBLIC  (every user has it automatically)
```

A role inherits everything from the roles granted to it, so arrows point upward: SYSADMIN can do whatever LEARN_ROLE can.

To read one table, a role needs a chain of four grants. Miss any one and the query fails:

```
 USAGE on warehouse  +  USAGE on database  +  USAGE on schema  +  SELECT on table
```

The role that creates an object **owns** it, which is why you should check your current role before creating anything.

## Numbers worth remembering

| Thing | Value |
| --- | --- |
| Warehouse sizes | X-Small = 1 credit per hour, and each size up doubles it (S 2, M 4, L 8, ...) |
| Billing granularity | Per second, with a 60-second minimum every time a warehouse starts |
| Micro-partition size | Roughly 50-500 MB of uncompressed data each |
| Scaling up vs out | Bigger warehouse = faster complex queries; multi-cluster (Enterprise) = more concurrent users |

## Common misconceptions

- "A bigger warehouse is always more expensive." Only if the query does not get proportionally faster.
- "Suspending a warehouse loses data or results." Data lives in storage; only the warehouse's local cache is lost.
- "I need to tune indexes and vacuum." There are none. You influence performance through data layout, query shape and warehouse size.
- "ACCOUNTADMIN is the role to work in." It is for administration. Day-to-day work belongs in a custom role.

## Check your model

1. Ten analysts run reports while a nightly load runs. How do you stop them slowing each other down?
2. A query takes 4 minutes on X-Small and 1 minute on Medium. Which costs less?
3. Why can `SELECT COUNT(*) FROM big_table` return instantly?

## References

- Docs: [Key concepts and architecture](https://docs.snowflake.com/en/user-guide/intro-key-concepts)
- Docs: [Micro-partitions and data clustering](https://docs.snowflake.com/en/user-guide/tables-clustering-micropartitions)
- Docs: [Warehouse considerations](https://docs.snowflake.com/en/user-guide/warehouses-considerations) (sizing, scaling up vs out)
- Docs: [Access control overview](https://docs.snowflake.com/en/user-guide/security-access-control-overview) and [access control considerations](https://docs.snowflake.com/en/user-guide/security-access-control-considerations)
- Docs: [Understanding overall cost](https://docs.snowflake.com/en/user-guide/cost-understanding-overall), [Editions](https://docs.snowflake.com/en/user-guide/intro-editions)
- Article: [Snowflake architecture explained](https://select.dev/posts/snowflake-architecture) (SELECT)
- Article: [Micro-partitions](https://select.dev/posts/snowflake-micro-partitions) (SELECT)
- Paper: [The Snowflake Elastic Data Warehouse](https://dl.acm.org/doi/10.1145/2882903.2903741) (SIGMOD 2016) - the original design paper; sections 1-3 are very readable
