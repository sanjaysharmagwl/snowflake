-- Week 3 solutions. One valid answer per exercise; yours may differ.

USE ROLE LEARN_ROLE;
USE WAREHOUSE LEARN_WH;
USE DATABASE LEARN_DB;

-- 1.1
CREATE OR REPLACE STREAM RAW.ORDERS_STREAM ON TABLE RAW.ORDERS APPEND_ONLY = TRUE;

-- 1.2
CREATE OR REPLACE TABLE STAGING.ORDERS_CLEAN AS
SELECT *
FROM RAW.ORDERS
QUALIFY ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY updated_at DESC) = 1;

-- 1.3  The row stays in the stream: a plain SELECT does not advance the offset.
INSERT INTO RAW.ORDERS (order_id, customer_id, order_ts, status, amount, updated_at)
VALUES (9001, 1, CURRENT_TIMESTAMP()::TIMESTAMP_NTZ, 'placed', 42.00, CURRENT_TIMESTAMP()::TIMESTAMP_NTZ);
SELECT * FROM RAW.ORDERS_STREAM;   -- note METADATA$ACTION, METADATA$ISUPDATE, METADATA$ROW_ID
SELECT * FROM RAW.ORDERS_STREAM;

-- 1.4  21 rows: 20 from the file plus the test row.
COPY INTO RAW.ORDERS FROM @RAW.LAB_STAGE/orders_batch2/ FILE_FORMAT = (FORMAT_NAME = 'RAW.CSV_FF');
SELECT COUNT(*) FROM RAW.ORDERS_STREAM;

-- 2.1
CREATE OR REPLACE TASK STAGING.MERGE_ORDERS_TASK
  WAREHOUSE = LEARN_WH
  SCHEDULE = '5 MINUTES'
  WHEN SYSTEM$STREAM_HAS_DATA('LEARN_DB.RAW.ORDERS_STREAM')
AS
MERGE INTO LEARN_DB.STAGING.ORDERS_CLEAN t
USING (
    SELECT order_id, customer_id, order_ts, status, amount, updated_at
    FROM LEARN_DB.RAW.ORDERS_STREAM
    QUALIFY ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY updated_at DESC) = 1
) s
   ON t.order_id = s.order_id
WHEN MATCHED AND s.updated_at > t.updated_at THEN UPDATE SET
     t.customer_id = s.customer_id,
     t.order_ts    = s.order_ts,
     t.status      = s.status,
     t.amount      = s.amount,
     t.updated_at  = s.updated_at
WHEN NOT MATCHED THEN INSERT (order_id, customer_id, order_ts, status, amount, updated_at)
     VALUES (s.order_id, s.customer_id, s.order_ts, s.status, s.amount, s.updated_at);

-- 2.2
EXECUTE TASK STAGING.MERGE_ORDERS_TASK;
SELECT name, state, scheduled_time, completed_time, error_message
FROM TABLE(INFORMATION_SCHEMA.TASK_HISTORY(
    SCHEDULED_TIME_RANGE_START => DATEADD('hour', -1, CURRENT_TIMESTAMP())))
ORDER BY scheduled_time DESC;

-- 2.3
SELECT COUNT(*) AS stream_rows FROM RAW.ORDERS_STREAM;
SELECT order_id, status, updated_at
FROM STAGING.ORDERS_CLEAN
WHERE order_id BETWEEN 1051 AND 1060
ORDER BY order_id;
SELECT COUNT(*) AS total_rows, COUNT(DISTINCT order_id) AS distinct_orders FROM STAGING.ORDERS_CLEAN;

-- 3.1  A child task has no schedule; the root must be suspended while the
--      graph is modified (it still is - tasks are created suspended).
CREATE OR REPLACE TASK STAGING.DAILY_REVENUE_TASK
  WAREHOUSE = LEARN_WH
  AFTER STAGING.MERGE_ORDERS_TASK
AS
CREATE OR REPLACE TABLE LEARN_DB.CURATED.DAILY_REVENUE AS
SELECT order_ts::DATE AS order_date, COUNT(*) AS orders, SUM(amount) AS revenue
FROM LEARN_DB.STAGING.ORDERS_CLEAN
WHERE status <> 'cancelled'
GROUP BY order_date;

-- 3.2  Children first: once the root is resumed the graph can start running,
--      and a suspended child would simply be skipped.
ALTER TASK STAGING.DAILY_REVENUE_TASK RESUME;
ALTER TASK STAGING.MERGE_ORDERS_TASK RESUME;
-- Shortcut for the whole graph:
-- SELECT SYSTEM$TASK_DEPENDENTS_ENABLE('LEARN_DB.STAGING.MERGE_ORDERS_TASK');

-- 3.3
INSERT INTO RAW.ORDERS (order_id, customer_id, order_ts, status, amount, updated_at)
VALUES (9002, 2, CURRENT_TIMESTAMP()::TIMESTAMP_NTZ, 'placed', 58.00, CURRENT_TIMESTAMP()::TIMESTAMP_NTZ);
EXECUTE TASK STAGING.MERGE_ORDERS_TASK;
-- wait a few seconds for both tasks to finish, then:
SELECT name, state, scheduled_time, query_start_time, completed_time, error_message
FROM TABLE(INFORMATION_SCHEMA.TASK_HISTORY(
    SCHEDULED_TIME_RANGE_START => DATEADD('hour', -1, CURRENT_TIMESTAMP())))
ORDER BY scheduled_time DESC, query_start_time;
SELECT * FROM CURATED.DAILY_REVENUE ORDER BY order_date DESC LIMIT 5;

-- 3.4
ALTER TASK STAGING.MERGE_ORDERS_TASK SUSPEND;

-- 4.1  DOWNSTREAM: refresh only when something that depends on this needs it.
CREATE OR REPLACE DYNAMIC TABLE STAGING.ORDERS_CLEAN_DT
  TARGET_LAG = DOWNSTREAM
  WAREHOUSE = LEARN_WH
AS
SELECT order_id, customer_id, order_ts, status, amount, updated_at
FROM LEARN_DB.RAW.ORDERS
QUALIFY ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY updated_at DESC) = 1;

-- 4.2
CREATE OR REPLACE DYNAMIC TABLE CURATED.DAILY_REVENUE_DT
  TARGET_LAG = '5 minutes'
  WAREHOUSE = LEARN_WH
AS
SELECT order_ts::DATE AS order_date, COUNT(*) AS orders, SUM(amount) AS revenue
FROM LEARN_DB.STAGING.ORDERS_CLEAN_DT
WHERE status <> 'cancelled'
GROUP BY order_date;

-- 4.3
SHOW DYNAMIC TABLES IN DATABASE LEARN_DB;

-- 4.4  Refreshing the downstream table refreshes its upstream first.
INSERT INTO RAW.ORDERS (order_id, customer_id, order_ts, status, amount, updated_at)
VALUES (9003, 3, CURRENT_TIMESTAMP()::TIMESTAMP_NTZ, 'placed', 77.00, CURRENT_TIMESTAMP()::TIMESTAMP_NTZ);
ALTER DYNAMIC TABLE CURATED.DAILY_REVENUE_DT REFRESH;
SELECT name, state, state_message, refresh_trigger, refresh_action, data_timestamp
FROM TABLE(INFORMATION_SCHEMA.DYNAMIC_TABLE_REFRESH_HISTORY())
ORDER BY data_timestamp DESC
LIMIT 10;
EXECUTE TASK STAGING.MERGE_ORDERS_TASK;   -- runs the child too (it is still resumed)

-- 4.5  Both queries return no rows once the task graph has finished.
SELECT * FROM CURATED.DAILY_REVENUE    MINUS SELECT * FROM CURATED.DAILY_REVENUE_DT;
SELECT * FROM CURATED.DAILY_REVENUE_DT MINUS SELECT * FROM CURATED.DAILY_REVENUE;

-- 5.1
CREATE OR REPLACE FUNCTION STAGING.NET_AMOUNT(amount NUMBER(10,2), tax_rate NUMBER(5,4))
RETURNS NUMBER(10,2)
AS
$$
    ROUND(amount / (1 + tax_rate), 2)
$$;
SELECT order_id, amount, STAGING.NET_AMOUNT(amount, 0.18) AS net_amount
FROM STAGING.ORDERS_CLEAN
LIMIT 5;

-- 5.2
CREATE OR REPLACE FUNCTION STAGING.EMAIL_DOMAIN(email STRING)
RETURNS STRING
LANGUAGE PYTHON
RUNTIME_VERSION = '3.12'
HANDLER = 'email_domain'
AS
$$
def email_domain(email):
    if email is None or '@' not in email:
        return None
    return email.rsplit('@', 1)[1].lower()
$$;
SELECT email, STAGING.EMAIL_DOMAIN(email) AS domain FROM RAW.CUSTOMERS LIMIT 5;

-- 5.3  Inside the body, arguments used in SQL statements are bound with a colon.
CREATE OR REPLACE PROCEDURE STAGING.REBUILD_DAILY_REVENUE(min_date DATE)
RETURNS STRING
LANGUAGE SQL
AS
$$
DECLARE
    row_count INTEGER;
BEGIN
    CREATE OR REPLACE TABLE LEARN_DB.CURATED.DAILY_REVENUE AS
    SELECT order_ts::DATE AS order_date, COUNT(*) AS orders, SUM(amount) AS revenue
    FROM LEARN_DB.STAGING.ORDERS_CLEAN
    WHERE status <> 'cancelled' AND order_ts::DATE >= :min_date
    GROUP BY order_date;
    SELECT COUNT(*) INTO :row_count FROM LEARN_DB.CURATED.DAILY_REVENUE;
    RETURN 'DAILY_REVENUE rebuilt with ' || row_count || ' rows';
END;
$$;
CALL STAGING.REBUILD_DAILY_REVENUE('2026-01-01'::DATE);

-- 5.4  The logic gets a name, parameters, error handling and a single place to
--      change; the task becomes a thin schedule around it.
ALTER TASK STAGING.MERGE_ORDERS_TASK SUSPEND;
CREATE OR REPLACE TASK STAGING.DAILY_REVENUE_TASK
  WAREHOUSE = LEARN_WH
  AFTER STAGING.MERGE_ORDERS_TASK
AS
CALL LEARN_DB.STAGING.REBUILD_DAILY_REVENUE('2026-01-01'::DATE);

-- 6.1
CREATE OR REPLACE PIPE RAW.ORDERS_PIPE AS
COPY INTO LEARN_DB.RAW.ORDERS
FROM @LEARN_DB.RAW.LAB_STAGE/orders_pipe/
FILE_FORMAT = (FORMAT_NAME = 'LEARN_DB.RAW.CSV_FF');
ALTER PIPE RAW.ORDERS_PIPE REFRESH;

-- 6.2  The pipe keeps its own load metadata, separate from bulk COPY, and the
--      file sits at a different path - so it is loaded again. RAW now holds
--      duplicates, but the MERGE (updated_at guard) and the QUALIFY in the
--      dynamic table both keep one row per order: raw can be messy as long as
--      the next layer is idempotent.
SELECT SYSTEM$PIPE_STATUS('LEARN_DB.RAW.ORDERS_PIPE');
SELECT file_name, pipe_name, status, row_count, last_load_time
FROM TABLE(INFORMATION_SCHEMA.COPY_HISTORY(
    TABLE_NAME => 'LEARN_DB.RAW.ORDERS',
    START_TIME => DATEADD('hour', -1, CURRENT_TIMESTAMP())))
ORDER BY last_load_time;

-- 7. Clean-up
ALTER TASK IF EXISTS STAGING.MERGE_ORDERS_TASK SUSPEND;
ALTER TASK IF EXISTS STAGING.DAILY_REVENUE_TASK SUSPEND;
ALTER DYNAMIC TABLE IF EXISTS CURATED.DAILY_REVENUE_DT SUSPEND;
ALTER DYNAMIC TABLE IF EXISTS STAGING.ORDERS_CLEAN_DT SUSPEND;
DROP PIPE IF EXISTS RAW.ORDERS_PIPE;
SHOW TASKS IN DATABASE LEARN_DB;
