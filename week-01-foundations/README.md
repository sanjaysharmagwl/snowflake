---
title: Week 1 lab - Snowflake foundations and architecture
status: final
audience: learner starting Week 1 of the Snowflake lab
decision_needed: no
tl;dr: Set session context, create and control a warehouse, create objects and grant access, then get fluent with core SQL on TPC-H sample data.
date: 2026-12-15
related: CONCEPTS.md, ../ROADMAP.md#week-1-foundations-and-architecture, ../PROGRESS.md#week-1-foundations-and-architecture
---

# Week 1 - Foundations and architecture

## TL;DR / Bottom Line

Set and inspect session context (role, warehouse, database, schema). Create and control a warehouse; see auto-suspend/resume in action. Create objects and grant access to another role. Get fluent with core SQL on the TPC-H sample data: filtering, aggregation, joins, CTEs, subqueries.

Read `CONCEPTS.md` first for the mental models behind this lab.

**Prerequisite:** `setup/00_setup.sql` has been run (see the root README).

## Objectives

- Set and inspect session context.
- Create and control a warehouse; see auto-suspend/resume in action.
- Create objects and grant access to another role.
- Get fluent with core SQL on TPC-H: filtering, aggregation, joins, CTEs, subqueries.

## How to work

Open `exercises.sql` in a Snowsight worksheet and run it section by section. Each `TODO` asks you to write a statement. Solutions are in `solutions/solutions.sql`.

## The data

`SNOWFLAKE_SAMPLE_DATA.TPCH_SF1` - a small retail-style schema you will use all course:

| Table | Grain | Key columns |
| --- | --- | --- |
| `REGION` | region (5 rows) | `R_REGIONKEY`, `R_NAME` |
| `NATION` | nation (25 rows) | `N_NATIONKEY`, `N_NAME`, `N_REGIONKEY` |
| `CUSTOMER` | customer (150K) | `C_CUSTKEY`, `C_NAME`, `C_NATIONKEY`, `C_ACCTBAL`, `C_MKTSEGMENT` |
| `ORDERS` | order (1.5M) | `O_ORDERKEY`, `O_CUSTKEY`, `O_ORDERSTATUS`, `O_TOTALPRICE`, `O_ORDERDATE`, `O_ORDERPRIORITY` |
| `LINEITEM` | order line (6M) | `L_ORDERKEY`, `L_QUANTITY`, `L_EXTENDEDPRICE`, `L_DISCOUNT`, `L_RETURNFLAG`, `L_SHIPDATE` |

Run `DESCRIBE TABLE` on each before you start.

## Expected results (to check yourself)

- 1.x: `SHOW` commands return metadata without needing a running warehouse (cloud services layer).
- 2.x: after ~60 idle seconds `SHOW WAREHOUSES` reports `LEARN_WH` as `SUSPENDED`; the next query resumes it automatically.
- 3.x: `LEARN_ANALYST` can select from `CURATED.NATION_COPY` only after you grant USAGE on the database and schema **and** SELECT on the table.
- 4.1: 5 market segments. 5.1: 5 regions, 25 nations in total across them.
- 6.x: the CTE and subquery versions of the same question return identical rows.

## Reflection questions

1. Which statements this week needed a running warehouse and which did not? Why?
2. A second X-Small warehouse running the same query at the same time: does it slow yours down? What does that tell you about the architecture?
3. Why are privileges granted to roles rather than directly to users?
