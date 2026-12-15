---
title: Week 6 lab - performance, cost, governance and capstone
status: final
audience: learner starting Week 6 of the Snowflake lab
decision_needed: no
tl;dr: Read Query Profiles, measure pruning and caches, try materialised views and search optimisation, answer cost questions from ACCOUNT_USAGE, apply masking and row access policies, then build and defend the capstone pipeline.
date: 2026-12-15
related: CONCEPTS.md, CAPSTONE.md, ../ROADMAP.md#week-6-performance-cost-governance-capstone, ../PROGRESS.md#week-6-performance-cost-governance-and-capstone
---

# Week 6 - Performance, cost, governance and capstone

## TL;DR / Bottom Line

See partition pruning in the Query Profile and measure it. Tell the three caches apart. Try a materialised view and search optimisation, and judge whether they pay off. Answer cost questions from `SNOWFLAKE.ACCOUNT_USAGE`. Apply masking and row access policies and expose data through a secure view. Build and defend the capstone ([CAPSTONE.md](CAPSTONE.md)).

Read `CONCEPTS.md` first for the mental models behind this lab.

**Prerequisites:** Weeks 2-5 done. Trial account on **Enterprise** edition for sections 3 and 5 (materialised views, search optimisation, masking and row access policies).

## How to work

- `exercises.sql` - sections 1-6, in a worksheet. Section 1 creates two 15M-row tables from `TPCH_SF10`; each CTAS takes a short while on X-Small. They are dropped in the clean-up block.
- `exercises.py` - lab 7, a small cost report with Snowpark: `python week-06-performance-capstone/exercises.py`
- `CAPSTONE.md` - the final project brief.

Cost notes: section 3 uses serverless features (materialised view maintenance, search optimisation build), which the `LEARN_RM` resource monitor does not cap. They are small here and removed in clean-up, but do run the clean-up.

`ACCOUNT_USAGE` views lag real time (from about 45 minutes up to a few hours depending on the view), so very recent activity may be missing.

## Expected results

- 1.x: the one-month query scans a small fraction of the partitions of `ORDERS_SORTED` and most or all of `ORDERS_SHUFFLED`, with the same result. `SYSTEM$CLUSTERING_INFORMATION` shows a much lower average depth for the sorted table.
- 2.x: the repeated query returns almost instantly and its profile is a single "query result reuse" node; with `USE_CACHED_RESULT = FALSE` it executes again. `COUNT(*)`, `MIN` and `MAX` on a column are answered from metadata without scanning.
- 3.x: the aggregate query is rewritten to read the materialised view (check the profile); the point lookup on `O_ORDERKEY` scans far fewer partitions once search optimisation has finished building.
- 5.x: as `LEARN_ROLE` you see all customers and real emails; as `LEARN_ANALYST` only `IN` customers, with masked emails.

## Reflection questions

1. Sorting on load gave good pruning for free. When would you pay for a clustering key instead?
2. Which of the three caches survives a warehouse suspend? Which survives a change to the underlying table?
3. For each of: clustering key, search optimisation, materialised view - name a query pattern it helps and its ongoing cost.
4. Why does a row access policy belong on the table rather than in every view?
