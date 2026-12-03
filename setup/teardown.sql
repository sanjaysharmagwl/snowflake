-- DESTRUCTIVE: removes everything the labs created, including all your lab data.
-- Run only when you are finished (or want a completely clean restart).
-- Dropping the database also drops its tasks, streams, pipes and dynamic tables.

USE ROLE ACCOUNTADMIN;

DROP DATABASE IF EXISTS LEARN_DB;
DROP WAREHOUSE IF EXISTS LEARN_WH;
DROP RESOURCE MONITOR IF EXISTS LEARN_RM;
DROP ROLE IF EXISTS LEARN_ANALYST;
DROP ROLE IF EXISTS LEARN_ROLE;
