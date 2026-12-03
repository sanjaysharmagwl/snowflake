-- Week 2 solutions. One valid answer per exercise; yours may differ.

USE ROLE LEARN_ROLE;
USE WAREHOUSE LEARN_WH;
USE SCHEMA SNOWFLAKE_SAMPLE_DATA.TPCH_SF1;

-- 1.1
SELECT DATE_TRUNC('month', O_ORDERDATE) AS order_month,
       SUM(O_TOTALPRICE) AS revenue,
       SUM(SUM(O_TOTALPRICE)) OVER (ORDER BY DATE_TRUNC('month', O_ORDERDATE)) AS running_revenue
FROM ORDERS
GROUP BY order_month
ORDER BY order_month;

-- 1.2
WITH monthly AS (
    SELECT DATE_TRUNC('month', O_ORDERDATE) AS order_month, SUM(O_TOTALPRICE) AS revenue
    FROM ORDERS
    GROUP BY order_month
)
SELECT order_month, revenue,
       LAG(revenue) OVER (ORDER BY order_month) AS prev_revenue,
       ROUND(100 * (revenue - prev_revenue) / prev_revenue, 2) AS mom_pct
FROM monthly
ORDER BY order_month;

-- 1.3  The three differ only when two orders tie on price.
SELECT o.O_CUSTKEY, o.O_ORDERKEY, o.O_TOTALPRICE,
       ROW_NUMBER() OVER (PARTITION BY o.O_CUSTKEY ORDER BY o.O_TOTALPRICE DESC) AS rn,
       RANK()       OVER (PARTITION BY o.O_CUSTKEY ORDER BY o.O_TOTALPRICE DESC) AS rnk,
       DENSE_RANK() OVER (PARTITION BY o.O_CUSTKEY ORDER BY o.O_TOTALPRICE DESC) AS drnk
FROM ORDERS o
JOIN CUSTOMER c ON c.C_CUSTKEY = o.O_CUSTKEY
WHERE c.C_NATIONKEY = 8
QUALIFY rn <> rnk OR rnk <> drnk
ORDER BY o.O_CUSTKEY, rn;

-- 1.4
SELECT O_CUSTKEY, O_ORDERKEY, O_TOTALPRICE,
       ROUND(100 * O_TOTALPRICE / SUM(O_TOTALPRICE) OVER (PARTITION BY O_CUSTKEY), 2) AS pct_of_customer
FROM ORDERS
WHERE O_CUSTKEY BETWEEN 1 AND 10
ORDER BY O_CUSTKEY, pct_of_customer DESC;

-- 1.5
WITH monthly AS (
    SELECT DATE_TRUNC('month', O_ORDERDATE) AS order_month, SUM(O_TOTALPRICE) AS revenue
    FROM ORDERS
    GROUP BY order_month
)
SELECT order_month, revenue,
       AVG(revenue) OVER (ORDER BY order_month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS moving_avg_3m
FROM monthly
ORDER BY order_month;

-- 2.1
SELECT O_CUSTKEY, O_ORDERKEY, O_ORDERDATE, O_TOTALPRICE
FROM ORDERS
QUALIFY ROW_NUMBER() OVER (PARTITION BY O_CUSTKEY ORDER BY O_ORDERDATE DESC, O_ORDERKEY DESC) = 1;

-- 2.2
SELECT c.C_MKTSEGMENT, c.C_NAME, SUM(o.O_TOTALPRICE) AS revenue
FROM CUSTOMER c
JOIN ORDERS o ON o.O_CUSTKEY = c.C_CUSTKEY
GROUP BY c.C_MKTSEGMENT, c.C_CUSTKEY, c.C_NAME
QUALIFY RANK() OVER (PARTITION BY c.C_MKTSEGMENT ORDER BY SUM(o.O_TOTALPRICE) DESC) <= 3
ORDER BY c.C_MKTSEGMENT, revenue DESC;

-- 2.3
SELECT *
FROM (SELECT YEAR(O_ORDERDATE) AS order_year, O_ORDERSTATUS, O_ORDERKEY FROM ORDERS)
PIVOT (COUNT(O_ORDERKEY) FOR O_ORDERSTATUS IN ('F', 'O', 'P'))
    AS p (order_year, fulfilled, open, pending)
ORDER BY order_year;

USE DATABASE LEARN_DB;
USE SCHEMA RAW;

-- 3.1
CREATE OR REPLACE FILE FORMAT CSV_FF
  TYPE = CSV
  SKIP_HEADER = 1
  FIELD_OPTIONALLY_ENCLOSED_BY = '"';
CREATE OR REPLACE FILE FORMAT JSON_FF TYPE = JSON;
CREATE STAGE IF NOT EXISTS LAB_STAGE;

-- 3.2
LIST @LAB_STAGE;
SELECT $1, $2, $3, $4, $5
FROM @LAB_STAGE/customers/ (FILE_FORMAT => 'CSV_FF');

-- 3.3
CREATE OR REPLACE TABLE CUSTOMERS (
    customer_id INT, name STRING, email STRING, country STRING, signup_date DATE);
CREATE OR REPLACE TABLE ORDERS (
    order_id INT, customer_id INT, order_ts TIMESTAMP_NTZ,
    status STRING, amount NUMBER(10,2), updated_at TIMESTAMP_NTZ);

COPY INTO CUSTOMERS FROM @LAB_STAGE/customers/ FILE_FORMAT = (FORMAT_NAME = 'CSV_FF');
COPY INTO ORDERS    FROM @LAB_STAGE/orders/    FILE_FORMAT = (FORMAT_NAME = 'CSV_FF');
SELECT (SELECT COUNT(*) FROM CUSTOMERS) AS customers, (SELECT COUNT(*) FROM ORDERS) AS orders;  -- 20, 60

-- 3.4  0 files: load metadata (kept 64 days) records each file's checksum, so
--      unchanged files are skipped. FORCE = TRUE would reload and duplicate.
COPY INTO ORDERS FROM @LAB_STAGE/orders/ FILE_FORMAT = (FORMAT_NAME = 'CSV_FF');

-- 4.1
COPY INTO ORDERS FROM @LAB_STAGE/orders_bad/
  FILE_FORMAT = (FORMAT_NAME = 'CSV_FF')
  VALIDATION_MODE = RETURN_ERRORS;

-- 4.2  Default is ON_ERROR = ABORT_STATEMENT: the statement fails, 0 rows load.
COPY INTO ORDERS FROM @LAB_STAGE/orders_bad/ FILE_FORMAT = (FORMAT_NAME = 'CSV_FF');

-- 4.3  3 good rows load, 2 are rejected.
COPY INTO ORDERS FROM @LAB_STAGE/orders_bad/
  FILE_FORMAT = (FORMAT_NAME = 'CSV_FF')
  ON_ERROR = CONTINUE;
SELECT * FROM TABLE(VALIDATE(ORDERS, JOB_ID => '_last'));

-- 4.4
SELECT file_name, status, row_count, row_parsed, error_count, first_error_message, last_load_time
FROM TABLE(INFORMATION_SCHEMA.COPY_HISTORY(
    TABLE_NAME => 'LEARN_DB.RAW.ORDERS',
    START_TIME => DATEADD('hour', -1, CURRENT_TIMESTAMP())))
ORDER BY last_load_time;

-- 5.1
CREATE OR REPLACE TABLE EVENTS (v VARIANT, src_file STRING, loaded_at TIMESTAMP_LTZ);
COPY INTO EVENTS
FROM (SELECT $1, METADATA$FILENAME, METADATA$START_SCAN_TIME FROM @LAB_STAGE/events/)
FILE_FORMAT = (FORMAT_NAME = 'JSON_FF');

-- 5.2
SELECT v:event_id::INT            AS event_id,
       v:event_type::STRING       AS event_type,
       v:event_ts::TIMESTAMP_NTZ  AS event_ts,
       v:user.id::INT             AS user_id,
       v:user.country::STRING     AS user_country,
       v:device.os::STRING        AS device_os
FROM EVENTS
ORDER BY event_id;

-- 5.3
SELECT e.v:event_id::INT          AS event_id,
       i.value:sku::STRING        AS sku,
       i.value:qty::INT           AS qty,
       i.value:price::NUMBER(10,2) AS price,
       qty * price                AS line_total
FROM EVENTS e,
     LATERAL FLATTEN(input => e.v:items) i
ORDER BY event_id, i.index;

-- 5.4
SELECT i.value:sku::STRING AS sku,
       SUM(i.value:qty::INT * i.value:price::NUMBER(10,2)) AS revenue
FROM EVENTS e,
     LATERAL FLATTEN(input => e.v:items) i
WHERE e.v:event_type::STRING = 'purchase'
GROUP BY sku
ORDER BY revenue DESC;

-- 5.5
SELECT v:event_id::INT AS event_id, ARRAY_SIZE(v:items) AS item_count
FROM EVENTS
ORDER BY event_id;

-- 6.1
CREATE OR REPLACE TABLE STAGING.ORDERS_CURRENT AS SELECT * FROM RAW.ORDERS;

-- 6.2
CREATE OR REPLACE TEMPORARY TABLE ORDERS_BATCH2_TMP LIKE ORDERS;
COPY INTO ORDERS_BATCH2_TMP FROM @LAB_STAGE/orders_batch2/ FILE_FORMAT = (FORMAT_NAME = 'CSV_FF');

-- 6.3  10 inserted, 10 updated.
MERGE INTO STAGING.ORDERS_CURRENT t
USING ORDERS_BATCH2_TMP s
   ON t.order_id = s.order_id
WHEN MATCHED AND s.updated_at > t.updated_at THEN UPDATE SET
     t.customer_id = s.customer_id,
     t.order_ts    = s.order_ts,
     t.status      = s.status,
     t.amount      = s.amount,
     t.updated_at  = s.updated_at
WHEN NOT MATCHED THEN INSERT (order_id, customer_id, order_ts, status, amount, updated_at)
     VALUES (s.order_id, s.customer_id, s.order_ts, s.status, s.amount, s.updated_at);

-- 6.4  Re-run the statement above: 0 inserted, 0 updated. The updated_at guard
--      makes the MERGE idempotent, so a retried or duplicated run is harmless.

-- 7.2
SELECT status, COUNT(*)
FROM STAGING.ORDERS_CURRENT BEFORE (STATEMENT => $bad_query)
GROUP BY status;

-- 7.3
CREATE OR REPLACE TABLE STAGING.ORDERS_CURRENT
  CLONE STAGING.ORDERS_CURRENT BEFORE (STATEMENT => $bad_query);
SELECT status, COUNT(*) FROM STAGING.ORDERS_CURRENT GROUP BY status;

-- 7.4
DROP TABLE STAGING.ORDERS_CURRENT;
SHOW TABLES LIKE 'ORDERS_CURRENT' IN SCHEMA STAGING;
UNDROP TABLE STAGING.ORDERS_CURRENT;

-- 7.5
CREATE SCHEMA RAW_DEV CLONE RAW;
DELETE FROM RAW_DEV.ORDERS WHERE status = 'cancelled';
SELECT (SELECT COUNT(*) FROM RAW.ORDERS) AS raw_rows, (SELECT COUNT(*) FROM RAW_DEV.ORDERS) AS dev_rows;
DROP SCHEMA RAW_DEV;

-- 7.6  Transient: no Fail-safe and at most 1 day of Time Travel, in exchange
--      for lower storage cost. Good for re-creatable staging data.
CREATE OR REPLACE TRANSIENT TABLE STAGING.SCRATCH (id INT);
SHOW TABLES IN SCHEMA STAGING;
