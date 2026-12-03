-- Week 6 exercises. Run section by section; finish with the clean-up block.

USE ROLE LEARN_ROLE;
USE WAREHOUSE LEARN_WH;
USE DATABASE LEARN_DB;

-------------------------------------------------------------------------------
-- 1. Pruning and the Query Profile
-------------------------------------------------------------------------------
-- 1.1 Two physical layouts of the same 15M rows.
CREATE OR REPLACE TABLE CURATED.ORDERS_SORTED AS
SELECT * FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF10.ORDERS ORDER BY O_ORDERDATE;
CREATE OR REPLACE TABLE CURATED.ORDERS_SHUFFLED AS
SELECT * FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF10.ORDERS ORDER BY RANDOM();

-- 1.2 TODO: total revenue for March 1996 from each table. Open the Query
--     Profile for both and note "partitions scanned" vs "partitions total".

-- 1.3 TODO: get the same numbers in SQL with GET_QUERY_OPERATOR_STATS for the
--     last query (TableScan operator, operator_statistics:pruning).

-- 1.4 TODO: compare SYSTEM$CLUSTERING_INFORMATION for column O_ORDERDATE on
--     both tables (average_depth, average_overlaps).

-- 1.5 TODO: on ORDERS_SORTED, filter with WHERE YEAR(O_ORDERDATE) = 1996 AND
--     MONTH(O_ORDERDATE) = 3, and again with a date range. Is pruning the same?
--     Then filter on O_CUSTKEY instead - what happens to pruning, and why?

-------------------------------------------------------------------------------
-- 2. Caches
-------------------------------------------------------------------------------
-- 2.1 TODO: run your 1.2 query on ORDERS_SHUFFLED twice. Compare elapsed time
--     and the profile of the second run.

-- 2.2 TODO: disable the result cache for the session and run it again.
--     Re-enable it afterwards.

-- 2.3 TODO: run SELECT COUNT(*), MIN(O_ORDERDATE), MAX(O_ORDERDATE) on
--     ORDERS_SHUFFLED and look at the profile. What scanned the table?

-- 2.4 TODO: (warehouse cache) with the result cache off, run a query, run a
--     slightly different query on the same columns, then suspend the
--     warehouse and run it again. Compare "percentage scanned from cache".

-------------------------------------------------------------------------------
-- 3. Materialised view and search optimisation (Enterprise; serverless cost)
-------------------------------------------------------------------------------
-- 3.1 TODO: create materialised view CURATED.ORDERS_BY_DAY_MV on
--     ORDERS_SHUFFLED: order date, order count, total revenue.

-- 3.2 TODO: run the equivalent aggregate query against the BASE table and
--     check in the profile whether Snowflake read the materialised view.

-- 3.3 TODO: point lookup: SELECT * FROM ORDERS_SHUFFLED WHERE O_ORDERKEY = <n>.
--     Note partitions scanned. Add search optimisation ON EQUALITY(O_ORDERKEY),
--     wait until SHOW TABLES reports search_optimization_progress = 100,
--     repeat the lookup (result cache off) and compare.

-------------------------------------------------------------------------------
-- 4. Cost
-------------------------------------------------------------------------------
-- 4.1 TODO: credits used per warehouse per day for the last 14 days
--     (SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY).

-- 4.2 TODO: your 10 longest-running queries of the last 7 days
--     (SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY): text, warehouse, seconds,
--     partitions scanned/total, bytes spilled.

-- 4.3 TODO: storage: active, Time Travel and Fail-safe bytes per table in
--     LEARN_DB (SNOWFLAKE.ACCOUNT_USAGE.TABLE_STORAGE_METRICS).

-- 4.4 TODO: as ACCOUNTADMIN, SHOW RESOURCE MONITORS and read LEARN_RM's used
--     credits. Then name two settings on LEARN_WH that limit spend.

-------------------------------------------------------------------------------
-- 5. Masking and row access policies (Enterprise)
-------------------------------------------------------------------------------
-- 5.1 TODO: grant LEARN_ANALYST USAGE on LEARN_DB and RAW, and SELECT on
--     RAW.CUSTOMERS.

-- 5.2 TODO: create masking policy RAW.EMAIL_MASK: LEARN_ROLE sees the value,
--     everyone else sees '*****@<domain>'. Attach it to RAW.CUSTOMERS.EMAIL.

-- 5.3 TODO: create row access policy RAW.CUSTOMER_COUNTRY_RAP: LEARN_ROLE sees
--     all rows, other roles only country = 'IN'. Attach it to RAW.CUSTOMERS.

-- 5.4 TODO: select from RAW.CUSTOMERS as LEARN_ROLE and as LEARN_ANALYST and
--     compare row counts and email values.

-------------------------------------------------------------------------------
-- 6. Secure view
-------------------------------------------------------------------------------
-- 6.1 TODO: create SECURE VIEW CURATED.CUSTOMER_SPEND_V: customer_id, country,
--     total non-cancelled spend from STAGING.ORDERS_CLEAN. Grant SELECT on it
--     (and USAGE on CURATED) to LEARN_ANALYST.

-- 6.2 TODO: as LEARN_ANALYST, try GET_DDL on the view. What does "secure"
--     hide, and what does it cost in optimisation?

-- 6.3 Reading only: sharing this view with another account would be
--       CREATE SHARE ...; GRANT USAGE ON DATABASE/SCHEMA ... TO SHARE ...;
--       GRANT SELECT ON VIEW ... TO SHARE ...; ALTER SHARE ... ADD ACCOUNTS = ...;
--     (needs ACCOUNTADMIN and a consumer account - do not run it here).

-------------------------------------------------------------------------------
-- Clean-up - run when you finish the section work
-------------------------------------------------------------------------------
ALTER SESSION SET USE_CACHED_RESULT = TRUE;
DROP MATERIALIZED VIEW IF EXISTS CURATED.ORDERS_BY_DAY_MV;
DROP TABLE IF EXISTS CURATED.ORDERS_SHUFFLED;
DROP TABLE IF EXISTS CURATED.ORDERS_SORTED;
-- Keep the policies for the capstone if you like; to remove them:
-- ALTER TABLE RAW.CUSTOMERS DROP ROW ACCESS POLICY RAW.CUSTOMER_COUNTRY_RAP;
-- ALTER TABLE RAW.CUSTOMERS MODIFY COLUMN EMAIL UNSET MASKING POLICY;
