-- Week 2 exercises. Run section by section; write your answer under each TODO.

USE ROLE LEARN_ROLE;
USE WAREHOUSE LEARN_WH;

-------------------------------------------------------------------------------
-- 1. Window functions   (SNOWFLAKE_SAMPLE_DATA.TPCH_SF1)
-------------------------------------------------------------------------------
USE SCHEMA SNOWFLAKE_SAMPLE_DATA.TPCH_SF1;

-- 1.1 TODO: monthly order revenue (DATE_TRUNC('month', O_ORDERDATE)) with a
--     running total across months.

-- 1.2 TODO: add the previous month's revenue (LAG) and the month-over-month
--     percentage change to 1.1.

-- 1.3 TODO: for each customer in nation 8, rank their orders by total price
--     (highest = 1). Show ROW_NUMBER, RANK and DENSE_RANK side by side and
--     find a customer where they differ.

-- 1.4 TODO: each order's price as a share of that customer's total spend
--     (SUM(...) OVER (PARTITION BY ...)), for customers 1 to 10.

-- 1.5 TODO: 3-month moving average of monthly revenue
--     (ROWS BETWEEN 2 PRECEDING AND CURRENT ROW).

-------------------------------------------------------------------------------
-- 2. QUALIFY and PIVOT
-------------------------------------------------------------------------------
-- 2.1 TODO: the most recent order per customer, using QUALIFY. One row per
--     customer; break ties on O_ORDERKEY.

-- 2.2 TODO: rewrite last week's 6.2 (top 3 customers per market segment by
--     revenue) with QUALIFY instead of the second CTE.

-- 2.3 TODO: order counts per year with one column per order status
--     ('F', 'O', 'P') using PIVOT.

-------------------------------------------------------------------------------
-- 3. Stage, file formats, COPY INTO
-------------------------------------------------------------------------------
USE DATABASE LEARN_DB;
USE SCHEMA RAW;

-- 3.1 TODO: create
--       - file format CSV_FF  (CSV, skip 1 header line, optional double quotes)
--       - file format JSON_FF (JSON)
--       - internal stage LAB_STAGE
--     then upload the files as described in the README.

-- 3.2 TODO: list the files on the stage. Query customers.csv directly from the
--     stage without loading it ($1, $2, ... with FILE_FORMAT => 'CSV_FF').

-- 3.3 TODO: create tables
--       CUSTOMERS (customer_id INT, name STRING, email STRING, country STRING,
--                  signup_date DATE)
--       ORDERS    (order_id INT, customer_id INT, order_ts TIMESTAMP_NTZ,
--                  status STRING, amount NUMBER(10,2), updated_at TIMESTAMP_NTZ)
--     and COPY the matching stage folders into them. Check the row counts.

-- 3.4 TODO: run the ORDERS copy again. How many files were loaded, and why?

-------------------------------------------------------------------------------
-- 4. Bad rows and load history
-------------------------------------------------------------------------------
-- 4.1 TODO: dry-run the orders_bad folder into ORDERS with
--     VALIDATION_MODE = RETURN_ERRORS. Read the errors.

-- 4.2 TODO: run the COPY for real without ON_ERROR. What is the default
--     behaviour, and how many rows loaded?

-- 4.3 TODO: load it with ON_ERROR = CONTINUE. Then list the rejected rows with
--     the VALIDATE table function for the last COPY job.

-- 4.4 TODO: show the load history of ORDERS for the last hour
--     (INFORMATION_SCHEMA.COPY_HISTORY).

-------------------------------------------------------------------------------
-- 5. JSON and FLATTEN
-------------------------------------------------------------------------------
-- 5.1 TODO: create EVENTS (v VARIANT, src_file STRING, loaded_at TIMESTAMP_LTZ)
--     and load the events folder using a COPY transformation that also
--     captures METADATA$FILENAME and METADATA$START_SCAN_TIME.

-- 5.2 TODO: select event_id, event_type, event_ts (as a timestamp), user id,
--     user country and device os as typed columns.

-- 5.3 TODO: one row per item: event_id, sku, qty, price, line_total
--     (LATERAL FLATTEN on v:items).

-- 5.4 TODO: revenue per sku for 'purchase' events only.

-- 5.5 TODO: number of items per event without flattening (ARRAY_SIZE).

-------------------------------------------------------------------------------
-- 6. MERGE upsert
-------------------------------------------------------------------------------
-- 6.1 TODO: create STAGING.ORDERS_CURRENT as a copy of RAW.ORDERS.

-- 6.2 TODO: load the orders_batch2 folder into a TEMPORARY table
--     ORDERS_BATCH2_TMP with the same columns as ORDERS.

-- 6.3 TODO: MERGE the batch into STAGING.ORDERS_CURRENT on order_id:
--       - matched and the batch row is newer (updated_at) -> update
--       - not matched -> insert
--     Note the inserted/updated counts in the result.

-- 6.4 TODO: run the same MERGE again. What are the counts now? Why does that
--     property (idempotency) matter for pipelines?

-------------------------------------------------------------------------------
-- 7. Table types, Time Travel, cloning
-------------------------------------------------------------------------------
-- 7.1 Record the status counts, then make a "mistake".
SELECT status, COUNT(*) FROM STAGING.ORDERS_CURRENT GROUP BY status;
UPDATE STAGING.ORDERS_CURRENT SET status = 'cancelled';
SET bad_query = LAST_QUERY_ID();

-- 7.2 TODO: query the table as it was BEFORE that statement and confirm the
--     old status counts are visible.

-- 7.3 TODO: restore the table to its pre-mistake state (CREATE OR REPLACE ...
--     CLONE ... BEFORE). Verify.

-- 7.4 TODO: drop STAGING.ORDERS_CURRENT, confirm it is gone, then UNDROP it.

-- 7.5 TODO: clone the whole RAW schema to RAW_DEV. Delete rows in
--     RAW_DEV.ORDERS and confirm RAW.ORDERS is unaffected. Drop RAW_DEV.

-- 7.6 TODO: create a TRANSIENT table STAGING.SCRATCH and compare its
--     retention_time with a permanent table's in SHOW TABLES. What do you give
--     up with transient?
