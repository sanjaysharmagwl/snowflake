-- Week 5, Part A solutions: SCD Type 2 by hand.

USE ROLE LEARN_ROLE;
USE WAREHOUSE LEARN_WH;
USE DATABASE LEARN_DB;

-- 1.1
CREATE OR REPLACE TABLE CURATED.DIM_CUSTOMER_SCD2 (
    customer_id INT, name STRING, email STRING, country STRING,
    valid_from TIMESTAMP_NTZ, valid_to TIMESTAMP_NTZ, is_current BOOLEAN);

INSERT INTO CURATED.DIM_CUSTOMER_SCD2
SELECT customer_id, name, email, country, CURRENT_TIMESTAMP()::TIMESTAMP_NTZ, NULL, TRUE
FROM RAW.CUSTOMERS;

-- (run section 1.2 from exercises.sql here)

-- Use one timestamp for both steps so closed and new rows line up exactly.
SET run_ts = CURRENT_TIMESTAMP()::TIMESTAMP_NTZ;

-- 1.3
UPDATE CURATED.DIM_CUSTOMER_SCD2
SET valid_to = $run_ts, is_current = FALSE
FROM RAW.CUSTOMERS s
WHERE DIM_CUSTOMER_SCD2.customer_id = s.customer_id
  AND DIM_CUSTOMER_SCD2.is_current
  AND (DIM_CUSTOMER_SCD2.name    IS DISTINCT FROM s.name
    OR DIM_CUSTOMER_SCD2.email   IS DISTINCT FROM s.email
    OR DIM_CUSTOMER_SCD2.country IS DISTINCT FROM s.country);

-- 1.4  After step 1, changed customers have no current row, same as new ones.
INSERT INTO CURATED.DIM_CUSTOMER_SCD2
SELECT s.customer_id, s.name, s.email, s.country, $run_ts, NULL, TRUE
FROM RAW.CUSTOMERS s
LEFT JOIN CURATED.DIM_CUSTOMER_SCD2 d
       ON d.customer_id = s.customer_id AND d.is_current
WHERE d.customer_id IS NULL;

-- 1.5
SELECT * FROM CURATED.DIM_CUSTOMER_SCD2 WHERE customer_id = 1 ORDER BY valid_from;

SELECT customer_id, COUNT(*) AS current_rows
FROM CURATED.DIM_CUSTOMER_SCD2
WHERE is_current
GROUP BY customer_id
HAVING COUNT(*) > 1;                                   -- expect no rows

SELECT (SELECT COUNT(*) FROM RAW.CUSTOMERS) AS source_customers,
       (SELECT COUNT(*) FROM CURATED.DIM_CUSTOMER_SCD2 WHERE is_current) AS current_rows;  -- equal

-- 1.6  Re-running 1.3 and 1.4 changes nothing: nothing differs, and everyone
--      has a current row. An idempotent load can be retried safely.

-- 1.7  Half-open interval: valid_from <= ts < valid_to.
SET as_of = DATEADD('minute', -1, $run_ts);
SELECT customer_id, name, country
FROM CURATED.DIM_CUSTOMER_SCD2
WHERE valid_from <= $as_of
  AND (valid_to > $as_of OR valid_to IS NULL)
ORDER BY customer_id;
