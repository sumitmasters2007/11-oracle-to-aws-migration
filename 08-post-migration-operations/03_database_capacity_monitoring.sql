-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 03_database_capacity_monitoring.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/08-post-migration-operations/03_database_capacity_monitoring.sql
-- Purpose      : Asses primary key constraints across schemas
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Description  :
--   * Read-only assessment; no database objects are modified.
--   * Composite primary keys are reported in column order.
-- ============================================================

SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 100
SET LINESIZE 220
SET TRIMSPOOL ON
SET TAB OFF
SET NUMWIDTH 15

SPOOL 03_database_capacity_monitoring.log

PROMPT
PROMPT ================================================================
PROMPT 01. DATABASE IDENTITY
PROMPT ================================================================

SELECT
    NAME,
    DBID,
    OPEN_MODE,
    DATABASE_ROLE
FROM V$DATABASE;

PROMPT
PROMPT ================================================================
PROMPT 02. TOTAL DATAFILE ALLOCATION
PROMPT ================================================================

SELECT
    COUNT(*) AS DATAFILE_COUNT,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS ALLOCATED_MB,
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2) AS ALLOCATED_GB
FROM DBA_DATA_FILES;

PROMPT
PROMPT ================================================================
PROMPT 03. TOTAL TEMPFILE ALLOCATION
PROMPT ================================================================

SELECT
    COUNT(*) AS TEMPFILE_COUNT,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS ALLOCATED_TEMP_MB,
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2) AS ALLOCATED_TEMP_GB
FROM DBA_TEMP_FILES;

PROMPT
PROMPT ================================================================
PROMPT 04. PERMANENT TABLESPACE CAPACITY
PROMPT ================================================================

SELECT
    D.TABLESPACE_NAME,
    ROUND(D.TOTAL_MB, 2) AS ALLOCATED_MB,
    ROUND(NVL(F.FREE_MB, 0), 2) AS FREE_MB,
    ROUND(D.TOTAL_MB - NVL(F.FREE_MB, 0), 2) AS USED_MB,
    ROUND(
        (D.TOTAL_MB - NVL(F.FREE_MB, 0))
        / NULLIF(D.TOTAL_MB, 0) * 100,
        2
    ) AS USED_PERCENT
FROM
(
    SELECT
        TABLESPACE_NAME,
        SUM(BYTES) / 1024 / 1024 AS TOTAL_MB
    FROM DBA_DATA_FILES
    GROUP BY TABLESPACE_NAME
) D
LEFT JOIN
(
    SELECT
        TABLESPACE_NAME,
        SUM(BYTES) / 1024 / 1024 AS FREE_MB
    FROM DBA_FREE_SPACE
    GROUP BY TABLESPACE_NAME
) F
    ON D.TABLESPACE_NAME = F.TABLESPACE_NAME
ORDER BY USED_PERCENT DESC;

PROMPT
PROMPT ================================================================
PROMPT 05. TABLESPACE CAPACITY WITH AUTOEXTEND
PROMPT ================================================================

SELECT
    TABLESPACE_NAME,
    COUNT(*) AS DATAFILE_COUNT,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS CURRENT_SIZE_MB,
    ROUND(SUM(
        CASE
            WHEN AUTOEXTENSIBLE = 'YES' THEN MAXBYTES
            ELSE BYTES
        END
    ) / 1024 / 1024, 2) AS MAX_POTENTIAL_SIZE_MB,
    SUM(
        CASE
            WHEN AUTOEXTENSIBLE = 'YES' THEN 1
            ELSE 0
        END
    ) AS AUTOEXTEND_FILE_COUNT
FROM DBA_DATA_FILES
GROUP BY TABLESPACE_NAME
ORDER BY CURRENT_SIZE_MB DESC;

PROMPT
PROMPT ================================================================
PROMPT 06. DATAFILE DETAILS
PROMPT ================================================================

SELECT
    FILE_ID,
    TABLESPACE_NAME,
    FILE_NAME,
    ROUND(BYTES / 1024 / 1024, 2) AS CURRENT_SIZE_MB,
    AUTOEXTENSIBLE,
    ROUND(MAXBYTES / 1024 / 1024, 2) AS MAX_SIZE_MB,
    INCREMENT_BY,
    STATUS
FROM DBA_DATA_FILES
ORDER BY TABLESPACE_NAME, FILE_ID;

PROMPT
PROMPT ================================================================
PROMPT 07. TABLESPACE FREE SPACE DETAILS
PROMPT ================================================================

SELECT
    TABLESPACE_NAME,
    COUNT(*) AS FREE_EXTENT_COUNT,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS TOTAL_FREE_MB,
    ROUND(MAX(BYTES) / 1024 / 1024, 2) AS LARGEST_FREE_EXTENT_MB
FROM DBA_FREE_SPACE
GROUP BY TABLESPACE_NAME
ORDER BY TOTAL_FREE_MB;

PROMPT
PROMPT ================================================================
PROMPT 08. TABLESPACE CONFIGURATION
PROMPT ================================================================

SELECT
    TABLESPACE_NAME,
    BLOCK_SIZE,
    STATUS,
    CONTENTS,
    EXTENT_MANAGEMENT,
    ALLOCATION_TYPE,
    SEGMENT_SPACE_MANAGEMENT,
    BIGFILE
FROM DBA_TABLESPACES
ORDER BY TABLESPACE_NAME;

PROMPT
PROMPT ================================================================
PROMPT 09. TEMPFILE CAPACITY DETAILS
PROMPT ================================================================

SELECT
    FILE_ID,
    TABLESPACE_NAME,
    FILE_NAME,
    ROUND(BYTES / 1024 / 1024, 2) AS CURRENT_SIZE_MB,
    AUTOEXTENSIBLE,
    ROUND(MAXBYTES / 1024 / 1024, 2) AS MAX_SIZE_MB,
    INCREMENT_BY,
    STATUS
FROM DBA_TEMP_FILES
ORDER BY TABLESPACE_NAME, FILE_ID;

PROMPT
PROMPT ================================================================
PROMPT 10. CURRENT TEMP SPACE USAGE
PROMPT ================================================================

SELECT
    U.TABLESPACE,
    ROUND(SUM(U.BLOCKS * T.BLOCK_SIZE) / 1024 / 1024, 2)
        AS USED_TEMP_MB,
    COUNT(DISTINCT U.SESSION_ADDR || ':' || U.SESSION_NUM)
        AS SESSION_COUNT
FROM V$TEMPSEG_USAGE U
JOIN DBA_TABLESPACES T
    ON T.TABLESPACE_NAME = U.TABLESPACE
GROUP BY U.TABLESPACE
ORDER BY USED_TEMP_MB DESC;

PROMPT
PROMPT ================================================================
PROMPT 11. TOP SCHEMA SEGMENTS BY SIZE
PROMPT ================================================================

SELECT *
FROM
(
    SELECT
        OWNER,
        SEGMENT_NAME,
        PARTITION_NAME,
        SEGMENT_TYPE,
        TABLESPACE_NAME,
        ROUND(BYTES / 1024 / 1024, 2) AS SIZE_MB
    FROM DBA_SEGMENTS
    ORDER BY BYTES DESC
)
WHERE ROWNUM <= 30;

PROMPT
PROMPT ================================================================
PROMPT 12. DATABASE STORAGE BY SEGMENT TYPE
PROMPT ================================================================

SELECT
    SEGMENT_TYPE,
    COUNT(*) AS SEGMENT_COUNT,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS TOTAL_SIZE_MB,
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2) AS TOTAL_SIZE_GB
FROM DBA_SEGMENTS
GROUP BY SEGMENT_TYPE
ORDER BY TOTAL_SIZE_MB DESC;

PROMPT
PROMPT ================================================================
PROMPT 13. SCHEMA STORAGE SUMMARY
PROMPT ================================================================

SELECT
    OWNER,
    COUNT(*) AS SEGMENT_COUNT,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS TOTAL_SIZE_MB,
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2) AS TOTAL_SIZE_GB
FROM DBA_SEGMENTS
GROUP BY OWNER
ORDER BY TOTAL_SIZE_MB DESC;

PROMPT
PROMPT ================================================================
PROMPT 14. TABLESPACE CAPACITY REVIEW
PROMPT ================================================================

PROMPT Review the following manually:
PROMPT 1. Identify tablespaces with high used percentages.
PROMPT 2. Confirm sufficient free space for application growth.
PROMPT 3. Review datafile autoextend settings.
PROMPT 4. Check datafile maximum sizes.
PROMPT 5. Confirm tempfile capacity is adequate.
PROMPT 6. Review large segments and unexpected growth.
PROMPT 7. Compare database storage against AWS allocated storage.
PROMPT 8. Confirm AWS storage alarms and thresholds are configured.

PROMPT
PROMPT ================================================================
PROMPT DATABASE CAPACITY MONITORING COMPLETED
PROMPT ================================================================

SPOOL OFF
