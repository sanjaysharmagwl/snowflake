-- Week 3 exercises. Run section by section; write your answer under each TODO.
-- Finish every session with section 7 (clean-up).

USE ROLE LEARN_ROLE;
USE WAREHOUSE LEARN_WH;
USE DATABASE LEARN_DB;

-------------------------------------------------------------------------------
-- 1. Streams
-------------------------------------------------------------------------------
-- 1.1 TODO: create an append-only stream RAW.ORDERS_STREAM on RAW.ORDERS.

-- 1.2 TODO: create STAGING.ORDERS_CLEAN from RAW.ORDERS keeping only the latest
--     row per order_id (QUALIFY). This is the starting state of the target.

-- 1.3 TODO: insert one test order (id 9001) into RAW.ORDERS. Select from the
--     stream twice. Which METADATA$ columns do you see? Did the first SELECT
--     consume the row?

-- 1.4 TODO: COPY the orders_batch2 stage folder into RAW.ORDERS, then count
--     the rows in the stream.

-------------------------------------------------------------------------------
-- 2. Task that merges from the stream
-------------------------------------------------------------------------------
-- 2.1 TODO: create task STAGING.MERGE_ORDERS_TASK that
--       - uses LEARN_WH, runs every 5 minutes,
--       - runs only when the stream has data (SYSTEM$STREAM_HAS_DATA),
--       - MERGEs the stream into STAGING.ORDERS_CLEAN on order_id
--         (de-duplicate the stream rows first; update only if newer).

-- 2.2 TODO: run the task once by hand (EXECUTE TASK), then look at its run in
--     INFORMATION_SCHEMA.TASK_HISTORY.

-- 2.3 TODO: confirm the stream is now empty and that orders 1051-1060 are
--     'delivered' in STAGING.ORDERS_CLEAN.

-------------------------------------------------------------------------------
-- 3. Child task and task graph
-------------------------------------------------------------------------------
-- 3.1 TODO: create task STAGING.DAILY_REVENUE_TASK that runs AFTER the merge
--     task and rebuilds CURATED.DAILY_REVENUE
--     (order_date, orders, revenue; exclude cancelled orders).

-- 3.2 TODO: resume the tasks (child first, then root - why that order?).

-- 3.3 TODO: insert another test order (id 9002) into RAW.ORDERS, trigger the
--     root task, and check TASK_HISTORY for both tasks and the new row's date
--     in CURATED.DAILY_REVENUE.

-- 3.4 TODO: suspend the root task.

-------------------------------------------------------------------------------
-- 4. Dynamic Tables rebuild
-------------------------------------------------------------------------------
-- 4.1 TODO: create dynamic table STAGING.ORDERS_CLEAN_DT (latest row per
--     order_id from RAW.ORDERS) with TARGET_LAG = DOWNSTREAM.

-- 4.2 TODO: create dynamic table CURATED.DAILY_REVENUE_DT on top of it with
--     TARGET_LAG = '5 minutes'.

-- 4.3 TODO: SHOW DYNAMIC TABLES - note refresh_mode and scheduling_state.

-- 4.4 TODO: insert a test order (id 9003) into RAW.ORDERS, refresh
--     CURATED.DAILY_REVENUE_DT manually, and check the refresh history.
--     Also run the root task once so the task-based tables see the new row.

-- 4.5 TODO: prove the two DAILY_REVENUE tables match (MINUS in both directions).

-------------------------------------------------------------------------------
-- 5. UDFs and a stored procedure
-------------------------------------------------------------------------------
-- 5.1 TODO: SQL UDF STAGING.NET_AMOUNT(amount, tax_rate) returning the amount
--     without tax, rounded to 2 decimals. Use it in a query on ORDERS_CLEAN.

-- 5.2 TODO: Python UDF STAGING.EMAIL_DOMAIN(email) returning the part after
--     '@' in lower case (NULL if there is no '@'). Use it on RAW.CUSTOMERS.

-- 5.3 TODO: Snowflake Scripting procedure STAGING.REBUILD_DAILY_REVENUE(min_date)
--     that rebuilds CURATED.DAILY_REVENUE for orders on or after min_date and
--     returns a message with the row count. CALL it.

-- 5.4 TODO: change DAILY_REVENUE_TASK to call a stored procedure instead of
--     inline SQL. What do you gain?

-------------------------------------------------------------------------------
-- 6. (Optional) Snowpipe - serverless, a few cents, not covered by LEARN_RM
-------------------------------------------------------------------------------
-- Upload a file first:
--   snow stage copy data/orders_batch2.csv @LEARN_DB.RAW.LAB_STAGE/orders_pipe/ -c learn

-- 6.1 TODO: create pipe RAW.ORDERS_PIPE that copies @RAW.LAB_STAGE/orders_pipe/
--     into RAW.ORDERS, then ALTER PIPE ... REFRESH to queue the staged file.

-- 6.2 TODO: check SYSTEM$PIPE_STATUS and COPY_HISTORY. The same 20 rows were
--     already bulk-loaded in 1.4 - why did the pipe load them again, and why
--     does the downstream pipeline still produce correct results?

-------------------------------------------------------------------------------
-- 7. Clean-up - run at the end of every session
-------------------------------------------------------------------------------
ALTER TASK IF EXISTS STAGING.MERGE_ORDERS_TASK SUSPEND;
ALTER TASK IF EXISTS STAGING.DAILY_REVENUE_TASK SUSPEND;
ALTER DYNAMIC TABLE IF EXISTS CURATED.DAILY_REVENUE_DT SUSPEND;
ALTER DYNAMIC TABLE IF EXISTS STAGING.ORDERS_CLEAN_DT SUSPEND;
DROP PIPE IF EXISTS RAW.ORDERS_PIPE;
SHOW TASKS IN DATABASE LEARN_DB;
