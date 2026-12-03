-- Week 5, Part A: SCD Type 2 by hand.

USE ROLE LEARN_ROLE;
USE WAREHOUSE LEARN_WH;
USE DATABASE LEARN_DB;

-- 1.1 TODO: create CURATED.DIM_CUSTOMER_SCD2 with columns
--       customer_id, name, email, country,
--       valid_from TIMESTAMP_NTZ, valid_to TIMESTAMP_NTZ, is_current BOOLEAN
--     and load it from RAW.CUSTOMERS (valid_to NULL, is_current TRUE).

-- 1.2 Simulate source changes: one customer moves country, one new customer.
UPDATE RAW.CUSTOMERS SET country = IFF(country = 'SG', 'DE', 'SG') WHERE customer_id = 1;
INSERT INTO RAW.CUSTOMERS
SELECT 21, 'Uma', 'uma21@example.com', 'IN', CURRENT_DATE()
WHERE NOT EXISTS (SELECT 1 FROM RAW.CUSTOMERS WHERE customer_id = 21);

-- 1.3 TODO: step 1 of the SCD2 load - close the current row of every customer
--     whose name, email or country differs from the source
--     (set valid_to and is_current = FALSE).

-- 1.4 TODO: step 2 - insert a new current row for every source customer that
--     has no current row in the dimension (covers both changed and new).

-- 1.5 TODO: checks
--       - history for customer 1 (expect 2 rows)
--       - no customer has more than one current row
--       - every source customer has exactly one current row

-- 1.6 TODO: run 1.3 and 1.4 again without changing the source. Row counts
--     must not change. Why does that matter?

-- 1.7 TODO: write a query returning each customer's country as of a given
--     timestamp (a point-in-time lookup using valid_from / valid_to).
