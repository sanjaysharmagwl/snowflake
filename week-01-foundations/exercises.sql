-- Week 1 exercises. Run section by section; write your answer under each TODO.

USE ROLE LEARN_ROLE;
USE WAREHOUSE LEARN_WH;
USE DATABASE LEARN_DB;
USE SCHEMA RAW;

-------------------------------------------------------------------------------
-- 1. Context and exploration
-------------------------------------------------------------------------------
-- 1.1 TODO: return your current role, warehouse, database and schema in one row.

-- 1.2 TODO: list the databases you can see, then the schemas in LEARN_DB,
--     then the tables in SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.

-- 1.3 TODO: describe the ORDERS table in TPCH_SF1 and count its rows.

-- 1.4 TODO: list the roles granted to your user (SHOW GRANTS TO USER ...).

-------------------------------------------------------------------------------
-- 2. Warehouses
-------------------------------------------------------------------------------
-- 2.1 TODO: show warehouses; note the state, size and auto_suspend of LEARN_WH.

-- 2.2 TODO: suspend LEARN_WH manually, confirm its state, then run any SELECT
--     against TPCH_SF1.NATION and check the state again. What happened?
--     (If the suspend fails because it is already suspended, that is fine.)

-- 2.3 TODO: wait ~90 seconds without running anything, then SHOW WAREHOUSES.

-------------------------------------------------------------------------------
-- 3. Create objects and grants
-------------------------------------------------------------------------------
-- 3.1 TODO: create table CURATED.NATION_COPY as a copy of TPCH_SF1.NATION (CTAS).

-- 3.2 Switch to the analyst role and try to read it. Expect an error.
USE ROLE LEARN_ANALYST;
SELECT * FROM LEARN_DB.CURATED.NATION_COPY;
USE ROLE LEARN_ROLE;

-- 3.3 TODO: grant LEARN_ANALYST the minimum privileges needed to run that
--     SELECT (three grants), then re-run 3.2 to confirm it works.

-- 3.4 TODO: show the grants on the table, and the grants held by LEARN_ANALYST.

-------------------------------------------------------------------------------
-- 4. SELECT, filtering, aggregation   (use SNOWFLAKE_SAMPLE_DATA.TPCH_SF1)
-------------------------------------------------------------------------------
USE SCHEMA SNOWFLAKE_SAMPLE_DATA.TPCH_SF1;

-- 4.1 TODO: number of customers and average account balance per market segment,
--     highest average first.

-- 4.2 TODO: orders placed in 1997 with total price above 300000: order key,
--     date, price; most expensive first; top 10.

-- 4.3 TODO: per order status and year of order date: order count and total
--     revenue. Keep only groups with more than 100000 orders (HAVING).

-- 4.4 TODO: how many distinct customers have placed at least one order?

-------------------------------------------------------------------------------
-- 5. Joins
-------------------------------------------------------------------------------
-- 5.1 TODO: number of nations per region name (REGION join NATION).

-- 5.2 TODO: total order revenue per nation name (ORDERS -> CUSTOMER -> NATION),
--     top 5 nations.

-- 5.3 TODO: how many customers have never placed an order? Use a LEFT JOIN
--     and filter on NULL.

-- 5.4 TODO: for orders in January 1998, revenue per region name computed from
--     LINEITEM as SUM(L_EXTENDEDPRICE * (1 - L_DISCOUNT)).
--     (LINEITEM -> ORDERS -> CUSTOMER -> NATION -> REGION)

-------------------------------------------------------------------------------
-- 6. CTEs and subqueries
-------------------------------------------------------------------------------
-- 6.1 TODO: customers whose account balance is above the overall average.
--     Write it once with a scalar subquery and once with a CTE; row counts
--     must match.

-- 6.2 TODO: using a CTE that computes revenue per customer, return the top 3
--     customers per market segment by revenue. (Do it with a second CTE and a
--     WHERE on a rank; next week you will learn a shorter way.)

-- 6.3 TODO: customers who placed orders in 1997 but none in 1998
--     (NOT EXISTS or NOT IN - what is the NULL pitfall with NOT IN?).

-- 6.4 TODO: look at the Query Profile (Snowsight: query details > Query Profile)
--     for your 5.4 answer. Which operator took the most time?
