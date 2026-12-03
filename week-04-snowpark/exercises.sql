-- Week 4, lab 7: schedule the Python stored procedure from lab 6.

USE ROLE LEARN_ROLE;
USE WAREHOUSE LEARN_WH;
USE DATABASE LEARN_DB;

-- 7.1 TODO: list the procedures in STAGING and look at the DDL Snowflake stored
--     for BUILD_DAILY_REVENUE (GET_DDL). Which runtime version, packages and
--     handler did Snowpark choose?

-- 7.2 TODO: CALL the procedure from SQL.

-- 7.3 TODO: create task STAGING.SNOWPARK_DAILY_TASK on LEARN_WH that calls the
--     procedure every 60 minutes. Run it once by hand, then check TASK_HISTORY.

-- 7.4 TODO: compare CURATED.DAILY_REVENUE_SP with last week's
--     CURATED.DAILY_REVENUE_DT (refresh the dynamic table first).

-- Clean-up - run at the end of every session
ALTER TASK IF EXISTS STAGING.SNOWPARK_DAILY_TASK SUSPEND;
ALTER DYNAMIC TABLE IF EXISTS CURATED.DAILY_REVENUE_DT SUSPEND;
ALTER DYNAMIC TABLE IF EXISTS STAGING.ORDERS_CLEAN_DT SUSPEND;
