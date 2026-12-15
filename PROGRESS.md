---
title: Progress tracker for the Snowflake 6-week lab
status: final
audience: learner
decision_needed: no
tl;dr: Tick each item as you finish it; "Lab" items map to the numbered sections in each week's exercises file.
date: 2026-12-15
related: README.md, ROADMAP.md, week-0N-*/README.md
---

# Progress tracker

Tick items as you finish them. "Lab" items map to the numbered sections in each week's `exercises` file.

## Setup

- [ ] Trial account created (Enterprise edition) - start date: ________
- [ ] `setup/00_setup.sql` run; smoke test returns one row
- [ ] Local venv created, `requirements.txt` installed
- [ ] Snowflake CLI installed
- [ ] Key pair generated, public key registered, `snow connection test -c learn` passes
- [ ] `.env` created from `.env.example`

## Week 1 - Foundations and architecture

- [ ] Concept guide read (`CONCEPTS.md`); "Check your model" questions answered
- [ ] Architecture: storage, compute, cloud services
- [ ] Micro-partitions
- [ ] Object hierarchy and context (role, warehouse, database, schema)
- [ ] Warehouses: sizing, auto-suspend/resume, billing
- [ ] Roles and basic RBAC
- [ ] Lab 1: context and exploration
- [ ] Lab 2: warehouses
- [ ] Lab 3: create objects and grants
- [ ] Lab 4: SELECT, filtering, aggregation
- [ ] Lab 5: joins
- [ ] Lab 6: CTEs and subqueries
- [ ] Self-check in ROADMAP.md passed

## Week 2 - SQL depth and data loading

- [ ] Concept guide read (`CONCEPTS.md`); "Check your model" questions answered
- [ ] Window functions and QUALIFY
- [ ] PIVOT
- [ ] Stages and file formats
- [ ] COPY INTO, error handling, load metadata
- [ ] VARIANT and FLATTEN
- [ ] MERGE
- [ ] Table types, Time Travel, cloning
- [ ] Lab 1: window functions
- [ ] Lab 2: QUALIFY and PIVOT
- [ ] Lab 3: stage, file format, COPY INTO
- [ ] Lab 4: bad rows and load history
- [ ] Lab 5: JSON and FLATTEN
- [ ] Lab 6: MERGE upsert
- [ ] Lab 7: Time Travel, UNDROP, clone
- [ ] Self-check in ROADMAP.md passed

## Week 3 - Pipelines inside Snowflake

- [ ] Concept guide read (`CONCEPTS.md`); "Check your model" questions answered
- [ ] Snowpipe concepts
- [ ] Streams
- [ ] Tasks and task graphs
- [ ] Dynamic Tables
- [ ] UDFs and stored procedures
- [ ] Lab 1: streams
- [ ] Lab 2: task that merges from the stream
- [ ] Lab 3: child task and task graph
- [ ] Lab 4: Dynamic Tables rebuild and comparison
- [ ] Lab 5: UDFs and a stored procedure
- [ ] Lab 6 (optional): Snowpipe
- [ ] Clean-up: tasks and dynamic tables suspended
- [ ] Self-check in ROADMAP.md passed

## Week 4 - Snowpark and Python

- [ ] Concept guide read (`CONCEPTS.md`); "Check your model" questions answered
- [ ] Sessions and key-pair auth
- [ ] DataFrame API and lazy evaluation
- [ ] Python UDFs
- [ ] Python stored procedures
- [ ] pandas interop
- [ ] Lab 1: session and first DataFrame
- [ ] Lab 2: transformations (clean orders)
- [ ] Lab 3: aggregation and window
- [ ] Lab 4: UDF
- [ ] Lab 5: pandas round trip
- [ ] Lab 6: permanent stored procedure
- [ ] Lab 7: task calling the procedure (`exercises.sql`)
- [ ] Clean-up: task suspended
- [ ] Self-check in ROADMAP.md passed

## Week 5 - dbt, modelling and orchestration

- [ ] Concept guide read (`CONCEPTS.md`); "Check your model" questions answered
- [ ] Star schema, grain, layering
- [ ] SCD Type 2
- [ ] dbt sources, models, tests
- [ ] dbt incremental models and snapshots
- [ ] Orchestration options and CI basics
- [ ] Lab 1: hand-written SCD2 (`exercises.sql`)
- [ ] Lab 2: `dbt debug` passes; sources and staging models
- [ ] Lab 3: marts (dim_customers, fct_orders)
- [ ] Lab 4: data tests
- [ ] Lab 5: incremental model
- [ ] Lab 6: snapshot
- [ ] Lab 7: orchestration script (`exercises.py`)
- [ ] Self-check in ROADMAP.md passed

## Week 6 - Performance, cost, governance and capstone

- [ ] Concept guide read (`CONCEPTS.md`); "Check your model" questions answered
- [ ] Query Profile and pruning
- [ ] Clustering, search optimisation, materialised views
- [ ] Caching
- [ ] Cost monitoring
- [ ] Masking and row access policies
- [ ] Secure views and sharing
- [ ] Lab 1: pruning and Query Profile
- [ ] Lab 2: caches
- [ ] Lab 3: materialised view and search optimisation
- [ ] Lab 4: cost queries
- [ ] Lab 5: masking and row access policies
- [ ] Lab 6: secure view
- [ ] Lab 7: cost report (`exercises.py`)
- [ ] Capstone built
- [ ] Capstone write-up done
- [ ] Self-check in ROADMAP.md passed

## Wrap-up

- [ ] All tasks and dynamic tables suspended or dropped
- [ ] `setup/teardown.sql` run (when completely finished)
