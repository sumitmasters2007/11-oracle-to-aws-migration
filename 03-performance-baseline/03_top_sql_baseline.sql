- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 03_top_sql_baseline.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/03-performance-baseline/03_top_sql_baseline.sql
-- Purpose      : Identify top resource-consuming SQL statements
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Description  :
-- Captures top SQL statements by elapsed time, CPU time,
-- buffer gets, physical reads, execution count, and I/O wait.
-- ============================================================

SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 500
SET LINESIZE 250
SET TRIMSPOOL ON
SET TAB OFF
SET NUMWIDTH 18

COLUMN SQL_ID FORMAT A13
COLUMN SQL_TEXT FORMAT A100 WORD_WRAPPED
COLUMN PLAN_HASH_VALUE FORMAT 999999999999999
COLUMN LAST_ACTIVE_TIME FORMAT A20
COLUMN ELAPSED_SEC FORMAT 999999999.99
COLUMN CPU_SEC FORMAT 999999999.99
COLUMN AVG_ELAPSED_SEC FORMAT 999999999.99
COLUMN AVG_CPU_SEC FORMAT 999999999.99
COLUMN AVG_BUFFER_GETS FORMAT 999999999999999.99
COLUMN AVG_DISK_READS FORMAT 999999999999999.99
COLUMN BUFFER_GETS FORMAT 999999999999999
COLUMN DISK_READS FORMAT 999999999999999
COLUMN EXECUTIONS FORMAT 999999999999999
COLUMN ROWS_PROCESSED FORMAT 999999999999999
COLUMN USER_IO_WAIT_SEC FORMAT 999999999.99

PROMPT
PROMPT ============================================================
PROMPT ORACLE TOP SQL PERFORMANCE BASELINE
PROMPT ============================================================

PROMPT
PROMPT 1. TOP 20 SQL BY TOTAL ELAPSED TIME
PROMPT ============================================================

SELECT *
FROM (
    SELECT
        SQL_ID,
        PLAN_HASH_VALUE,
        EXECUTIONS,
        ROUND(ELAPSED_TIME / 1000000, 2) AS ELAPSED_SEC,
        ROUND(CPU_TIME / 1000000, 2) AS CPU_SEC,
        ROUND(
            ELAPSED_TIME / NULLIF(EXECUTIONS, 0) / 1000000,
            4
        ) AS AVG_ELAPSED_SEC,
        BUFFER_GETS,
        DISK_READS,
        LAST_ACTIVE_TIME,
        SQL_TEXT
    FROM V$SQLSTATS
    WHERE EXECUTIONS > 0
    ORDER BY ELAPSED_TIME DESC
)
WHERE ROWNUM <= 20;

PROMPT
PROMPT 2. TOP 20 SQL BY TOTAL CPU TIME
PROMPT ============================================================

SELECT *
FROM (
    SELECT
        SQL_ID,
        PLAN_HASH_VALUE,
        EXECUTIONS,
        ROUND(CPU_TIME / 1000000, 2) AS CPU_SEC,
        ROUND(
            CPU_TIME / NULLIF(EXECUTIONS, 0) / 1000000,
            4
        ) AS AVG_CPU_SEC,
        ROUND(ELAPSED_TIME / 1000000, 2) AS ELAPSED_SEC,
        BUFFER_GETS,
        DISK_READS,
        LAST_ACTIVE_TIME,
        SQL_TEXT
    FROM V$SQLSTATS
    WHERE EXECUTIONS > 0
    ORDER BY CPU_TIME DESC
)
WHERE ROWNUM <= 20;

PROMPT
PROMPT 3. TOP 20 SQL BY BUFFER GETS
PROMPT ============================================================

SELECT *
FROM (
    SELECT
        SQL_ID,
        PLAN_HASH_VALUE,
        EXECUTIONS,
        BUFFER_GETS,
        ROUND(
            BUFFER_GETS / NULLIF(EXECUTIONS, 0),
            2
        ) AS AVG_BUFFER_GETS,
        ROUND(ELAPSED_TIME / 1000000, 2) AS ELAPSED_SEC,
        ROUND(CPU_TIME / 1000000, 2) AS CPU_SEC,
        DISK_READS,
        LAST_ACTIVE_TIME,
        SQL_TEXT
    FROM V$SQLSTATS
    WHERE EXECUTIONS > 0
    ORDER BY BUFFER_GETS DESC
)
WHERE ROWNUM <= 20;

PROMPT
PROMPT 4. TOP 20 SQL BY PHYSICAL DISK READS
PROMPT ============================================================

SELECT *
FROM (
    SELECT
        SQL_ID,
        PLAN_HASH_VALUE,
        EXECUTIONS,
        DISK_READS,
        ROUND(
            DISK_READS / NULLIF(EXECUTIONS, 0),
            2
        ) AS AVG_DISK_READS,
        BUFFER_GETS,
        ROUND(ELAPSED_TIME / 1000000, 2) AS ELAPSED_SEC,
        ROUND(USER_IO_WAIT_TIME / 1000000, 2)
            AS USER_IO_WAIT_SEC,
        LAST_ACTIVE_TIME,
        SQL_TEXT
    FROM V$SQLSTATS
    WHERE EXECUTIONS > 0
    ORDER BY DISK_READS DESC
)
WHERE ROWNUM <= 20;

PROMPT
PROMPT 5. TOP 20 SQL BY EXECUTION COUNT
PROMPT ============================================================

SELECT *
FROM (
    SELECT
        SQL_ID,
        PLAN_HASH_VALUE,
        EXECUTIONS,
        ROWS_PROCESSED,
        ROUND(
            ELAPSED_TIME / NULLIF(EXECUTIONS, 0) / 1000000,
            4
        ) AS AVG_ELAPSED_SEC,
        ROUND(
            CPU_TIME / NULLIF(EXECUTIONS, 0) / 1000000,
            4
        ) AS AVG_CPU_SEC,
        BUFFER_GETS,
        DISK_READS,
        LAST_ACTIVE_TIME,
        SQL_TEXT
    FROM V$SQLSTATS
    WHERE EXECUTIONS > 0
    ORDER BY EXECUTIONS DESC
)
WHERE ROWNUM <= 20;

PROMPT
PROMPT 6. TOP 20 SQL BY USER I/O WAIT TIME
PROMPT ============================================================

SELECT *
FROM (
    SELECT
        SQL_ID,
        PLAN_HASH_VALUE,
        EXECUTIONS,
        ROUND(USER_IO_WAIT_TIME / 1000000, 2)
            AS USER_IO_WAIT_SEC,
        ROUND(ELAPSED_TIME / 1000000, 2) AS ELAPSED_SEC,
        ROUND(CPU_TIME / 1000000, 2) AS CPU_SEC,
        DISK_READS,
        BUFFER_GETS,
        LAST_ACTIVE_TIME,
        SQL_TEXT
    FROM V$SQLSTATS
    WHERE EXECUTIONS > 0
    ORDER BY USER_IO_WAIT_TIME DESC
)
WHERE ROWNUM <= 20;

PROMPT
PROMPT 7. SQL WITH HIGH AVERAGE ELAPSED TIME
PROMPT ============================================================

SELECT *
FROM (
    SELECT
        SQL_ID,
        PLAN_HASH_VALUE,
        EXECUTIONS,
        ROUND(
            ELAPSED_TIME / NULLIF(EXECUTIONS, 0) / 1000000,
            4
        ) AS AVG_ELAPSED_SEC,
        ROUND(ELAPSED_TIME / 1000000, 2) AS TOTAL_ELAPSED_SEC,
        ROUND(
            CPU_TIME / NULLIF(EXECUTIONS, 0) / 1000000,
            4
        ) AS AVG_CPU_SEC,
        BUFFER_GETS,
        DISK_READS,
        LAST_ACTIVE_TIME,
        SQL_TEXT
    FROM V$SQLSTATS
    WHERE EXECUTIONS >= 5
    ORDER BY
        ELAPSED_TIME / NULLIF(EXECUTIONS, 0) DESC
)
WHERE ROWNUM <= 20;

PROMPT
PROMPT 8. SQL WITH HIGH BUFFER GETS PER EXECUTION
PROMPT ============================================================

SELECT *
FROM (
    SELECT
        SQL_ID,
        PLAN_HASH_VALUE,
        EXECUTIONS,
        BUFFER_GETS,
        ROUND(
            BUFFER_GETS / NULLIF(EXECUTIONS, 0),
            2
        ) AS AVG_BUFFER_GETS,
        ROUND(ELAPSED_TIME / 1000000, 2) AS ELAPSED_SEC,
        LAST_ACTIVE_TIME,
        SQL_TEXT
    FROM V$SQLSTATS
    WHERE EXECUTIONS >= 5
    ORDER BY
        BUFFER_GETS / NULLIF(EXECUTIONS, 0) DESC
)
WHERE ROWNUM <= 20;

PROMPT
PROMPT 9. SQL CURSOR AND PLAN INFORMATION
PROMPT ============================================================

SELECT *
FROM (
    SELECT
        SQL_ID,
        PLAN_HASH_VALUE,
        VERSION_COUNT,
        LOADS,
        INVALIDATIONS,
        PARSE_CALLS,
        EXECUTIONS,
        PX_SERVERS_EXECUTIONS,
        ROUND(SHARABLE_MEM / 1024 / 1024, 2)
            AS SHARABLE_MEM_MB,
        LAST_ACTIVE_TIME,
        SQL_TEXT
    FROM V$SQLSTATS
    ORDER BY INVALIDATIONS DESC, VERSION_COUNT DESC
)
WHERE ROWNUM <= 30;

PROMPT
PROMPT 10. SQL PERFORMANCE SUMMARY
PROMPT ============================================================

SELECT
    COUNT(*) AS SQL_STATEMENT_COUNT,
    SUM(EXECUTIONS) AS TOTAL_EXECUTIONS,
    ROUND(SUM(ELAPSED_TIME) / 1000000, 2)
        AS TOTAL_ELAPSED_SEC,
    ROUND(SUM(CPU_TIME) / 1000000, 2)
        AS TOTAL_CPU_SEC,
    SUM(BUFFER_GETS) AS TOTAL_BUFFER_GETS,
    SUM(DISK_READS) AS TOTAL_DISK_READS,
    SUM(ROWS_PROCESSED) AS TOTAL_ROWS_PROCESSED,
    ROUND(SUM(USER_IO_WAIT_TIME) / 1000000, 2)
        AS TOTAL_USER_IO_WAIT_SEC
FROM V$SQLSTATS
WHERE EXECUTIONS > 0;

PROMPT
PROMPT 11. SQL STATISTICS COLLECTION TIMESTAMP
PROMPT ============================================================

SELECT
    SYSTIMESTAMP AS COLLECTION_TIMESTAMP,
    SYS_CONTEXT('USERENV', 'DB_NAME') AS DATABASE_NAME,
    SYS_CONTEXT('USERENV', 'INSTANCE_NAME') AS INSTANCE_NAME,
    SYS_CONTEXT('USERENV', 'CON_NAME') AS CONTAINER_NAME,
    SYS_CONTEXT('USERENV', 'SESSION_USER') AS EXECUTION_USER
FROM DUAL;

PROMPT
PROMPT ============================================================
PROMPT TOP SQL BASELINE COLLECTION COMPLETED
PROMPT ============================================================

SET VERIFY ON
