-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 04_tablespace_usage_monitoring.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/08-post-migration-operations/04_tablespace_usage_monitoring.sql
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
SET LINESIZE 250
SET TRIMSPOOL ON
SET TAB OFF
SET NUMWIDTH 15
SET SERVEROUTPUT ON

DEFINE WARNING_PCT  = 85
DEFINE CRITICAL_PCT = 95

SPOOL 04_tablespace_usage_monitoring.log

PROMPT
PROMPT ============================================================
PROMPT 04 - TABLESPACE USAGE MONITORING
PROMPT ============================================================

PROMPT
PROMPT 1. DATABASE INFORMATION
PROMPT ============================================================

SELECT
    NAME,
    DB_UNIQUE_NAME,
    OPEN_MODE,
    DATABASE_ROLE
FROM V$DATABASE;

PROMPT
PROMPT 2. TABLESPACE UTILIZATION SUMMARY
PROMPT ============================================================

WITH tablespace_allocation AS
(
    SELECT
        TABLESPACE_NAME,
        SUM(BYTES) AS ALLOCATED_BYTES,
        SUM(
            CASE
                WHEN AUTOEXTENSIBLE = 'YES'
                THEN GREATEST(MAXBYTES, BYTES)
                ELSE BYTES
            END
        ) AS MAX_POTENTIAL_BYTES,
        COUNT(*) AS DATAFILE_COUNT
    FROM DBA_DATA_FILES
    GROUP BY TABLESPACE_NAME
),
tablespace_free AS
(
    SELECT
        TABLESPACE_NAME,
        SUM(BYTES) AS FREE_BYTES,
        MAX(BYTES) AS LARGEST_FREE_EXTENT_BYTES,
        COUNT(*) AS FREE_EXTENT_COUNT
    FROM DBA_FREE_SPACE
    GROUP BY TABLESPACE_NAME
)
SELECT
    T.TABLESPACE_NAME,
    T.STATUS,
    T.CONTENTS,
    T.BLOCK_SIZE,
    T.EXTENT_MANAGEMENT,
    T.BIGFILE,
    ROUND(A.ALLOCATED_BYTES / 1024 / 1024, 2)
        AS ALLOCATED_MB,
    ROUND(NVL(F.FREE_BYTES, 0) / 1024 / 1024, 2)
        AS FREE_MB,
    ROUND(
        (A.ALLOCATED_BYTES - NVL(F.FREE_BYTES, 0))
        / NULLIF(A.ALLOCATED_BYTES, 0) * 100,
        2
    ) AS USED_PCT,
    ROUND(A.MAX_POTENTIAL_BYTES / 1024 / 1024, 2)
        AS MAX_POTENTIAL_MB,
    A.DATAFILE_COUNT,
    NVL(F.FREE_EXTENT_COUNT, 0)
        AS FREE_EXTENT_COUNT,
    ROUND(
        NVL(F.LARGEST_FREE_EXTENT_BYTES, 0)
        / 1024 / 1024,
        2
    ) AS LARGEST_FREE_EXTENT_MB,
    CASE
        WHEN
            (A.ALLOCATED_BYTES - NVL(F.FREE_BYTES, 0))
            / NULLIF(A.ALLOCATED_BYTES, 0) * 100
            >= TO_NUMBER('&CRITICAL_PCT')
        THEN 'CRITICAL'
        WHEN
            (A.ALLOCATED_BYTES - NVL(F.FREE_BYTES, 0))
            / NULLIF(A.ALLOCATED_BYTES, 0) * 100
            >= TO_NUMBER('&WARNING_PCT')
        THEN 'WARNING'
        ELSE 'NORMAL'
    END AS CAPACITY_STATUS
FROM DBA_TABLESPACES T
JOIN tablespace_allocation A
    ON A.TABLESPACE_NAME = T.TABLESPACE_NAME
LEFT JOIN tablespace_free F
    ON F.TABLESPACE_NAME = T.TABLESPACE_NAME
ORDER BY USED_PCT DESC NULLS LAST;

PROMPT
PROMPT 3. TABLESPACES ABOVE WARNING THRESHOLD
PROMPT ============================================================

WITH allocation AS
(
    SELECT
        TABLESPACE_NAME,
        SUM(BYTES) AS ALLOCATED_BYTES
    FROM DBA_DATA_FILES
    GROUP BY TABLESPACE_NAME
),
free_space AS
(
    SELECT
        TABLESPACE_NAME,
        SUM(BYTES) AS FREE_BYTES
    FROM DBA_FREE_SPACE
    GROUP BY TABLESPACE_NAME
)
SELECT
    T.TABLESPACE_NAME,
    T.STATUS,
    ROUND(A.ALLOCATED_BYTES / 1024 / 1024, 2)
        AS ALLOCATED_MB,
    ROUND(NVL(F.FREE_BYTES, 0) / 1024 / 1024, 2)
        AS FREE_MB,
    ROUND(
        (A.ALLOCATED_BYTES - NVL(F.FREE_BYTES, 0))
        / NULLIF(A.ALLOCATED_BYTES, 0) * 100,
        2
    ) AS USED_PCT,
    CASE
        WHEN
            (A.ALLOCATED_BYTES - NVL(F.FREE_BYTES, 0))
            / NULLIF(A.ALLOCATED_BYTES, 0) * 100
            >= TO_NUMBER('&CRITICAL_PCT')
        THEN 'CRITICAL'
        ELSE 'WARNING'
    END AS ALERT_STATUS
FROM DBA_TABLESPACES T
JOIN allocation A
    ON A.TABLESPACE_NAME = T.TABLESPACE_NAME
LEFT JOIN free_space F
    ON F.TABLESPACE_NAME = T.TABLESPACE_NAME
WHERE
    (A.ALLOCATED_BYTES - NVL(F.FREE_BYTES, 0))
    / NULLIF(A.ALLOCATED_BYTES, 0) * 100
    >= TO_NUMBER('&WARNING_PCT')
ORDER BY USED_PCT DESC;

PROMPT
PROMPT 4. DATAFILE ALLOCATION AND AUTOEXTEND DETAILS
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    FILE_ID,
    FILE_NAME,
    STATUS,
    ROUND(BYTES / 1024 / 1024, 2) AS CURRENT_SIZE_MB,
    AUTOEXTENSIBLE,
    ROUND(MAXBYTES / 1024 / 1024, 2) AS MAX_SIZE_MB,
    ROUND(INCREMENT_BY * BLOCK_SIZE / 1024 / 1024, 2)
        AS INCREMENT_MB,
    ROUND(
        GREATEST(MAXBYTES - BYTES, 0) / 1024 / 1024,
        2
    ) AS REMAINING_AUTOEXTEND_MB
FROM DBA_DATA_FILES
ORDER BY TABLESPACE_NAME, FILE_ID;

PROMPT
PROMPT 5. FREE EXTENT DETAILS
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    COUNT(*) AS FREE_EXTENT_COUNT,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS TOTAL_FREE_MB,
    ROUND(MAX(BYTES) / 1024 / 1024, 2) AS LARGEST_FREE_EXTENT_MB,
    ROUND(MIN(BYTES) / 1024 / 1024, 2) AS SMALLEST_FREE_EXTENT_MB
FROM DBA_FREE_SPACE
GROUP BY TABLESPACE_NAME
ORDER BY TOTAL_FREE_MB;

PROMPT
PROMPT 6. TABLESPACE CONFIGURATION
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    STATUS,
    CONTENTS,
    LOGGING,
    EXTENT_MANAGEMENT,
    ALLOCATION_TYPE,
    SEGMENT_SPACE_MANAGEMENT,
    BLOCK_SIZE,
    BIGFILE,
    ENCRYPTED
FROM DBA_TABLESPACES
ORDER BY TABLESPACE_NAME;

PROMPT
PROMPT 7. TEMPORARY TABLESPACE ALLOCATION
PROMPT ============================================================

WITH temp_allocation AS
(
    SELECT
        TABLESPACE_NAME,
        SUM(BYTES) AS ALLOCATED_BYTES,
        SUM(
            CASE
                WHEN AUTOEXTENSIBLE = 'YES'
                THEN GREATEST(MAXBYTES, BYTES)
                ELSE BYTES
            END
        ) AS MAX_POTENTIAL_BYTES,
        COUNT(*) AS TEMPFILE_COUNT
    FROM DBA_TEMP_FILES
    GROUP BY TABLESPACE_NAME
)
SELECT
    T.TABLESPACE_NAME,
    T.STATUS,
    ROUND(A.ALLOCATED_BYTES / 1024 / 1024, 2)
        AS ALLOCATED_MB,
    ROUND(A.MAX_POTENTIAL_BYTES / 1024 / 1024, 2)
        AS MAX_POTENTIAL_MB,
    A.TEMPFILE_COUNT
FROM DBA_TABLESPACES T
JOIN temp_allocation A
    ON A.TABLESPACE_NAME = T.TABLESPACE_NAME
WHERE T.CONTENTS = 'TEMPORARY'
ORDER BY A.ALLOCATED_BYTES DESC;

PROMPT
PROMPT 8. ACTIVE TEMPORARY SPACE USAGE
PROMPT ============================================================

WITH temp_usage AS
(
    SELECT
        TABLESPACE,
        SUM(BLOCKS) AS USED_BLOCKS
    FROM V$TEMPSEG_USAGE
    GROUP BY TABLESPACE
),
temp_capacity AS
(
    SELECT
        TABLESPACE_NAME,
        SUM(BYTES) AS ALLOCATED_BYTES
    FROM DBA_TEMP_FILES
    GROUP BY TABLESPACE_NAME
)
SELECT
    C.TABLESPACE_NAME,
    ROUND(C.ALLOCATED_BYTES / 1024 / 1024, 2)
        AS ALLOCATED_MB,
    ROUND(
        NVL(U.USED_BLOCKS, 0) * T.BLOCK_SIZE / 1024 / 1024,
        2
    ) AS ACTIVE_TEMP_USED_MB,
    ROUND(
        NVL(U.USED_BLOCKS, 0) * T.BLOCK_SIZE
        / NULLIF(C.ALLOCATED_BYTES, 0) * 100,
        2
    ) AS ACTIVE_TEMP_USED_PCT
FROM temp_capacity C
JOIN DBA_TABLESPACES T
    ON T.TABLESPACE_NAME = C.TABLESPACE_NAME
LEFT JOIN temp_usage U
    ON U.TABLESPACE = C.TABLESPACE_NAME
ORDER BY ACTIVE_TEMP_USED_PCT DESC NULLS LAST;

PROMPT
PROMPT 9. TEMPFILE AUTOEXTEND CONFIGURATION
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    FILE_ID,
    FILE_NAME,
    ROUND(BYTES / 1024 / 1024, 2) AS CURRENT_SIZE_MB,
    AUTOEXTENSIBLE,
    ROUND(MAXBYTES / 1024 / 1024, 2) AS MAX_SIZE_MB,
    ROUND(INCREMENT_BY * BLOCK_SIZE / 1024 / 1024, 2)
        AS INCREMENT_MB
FROM DBA_TEMP_FILES
ORDER BY TABLESPACE_NAME, FILE_ID;

PROMPT
PROMPT 10. TABLESPACE CAPACITY REVIEW
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    STATUS,
    CONTENTS,
    CASE
        WHEN STATUS <> 'ONLINE'
        THEN 'REVIEW TABLESPACE STATUS'
        WHEN CONTENTS = 'UNDO'
        THEN 'REVIEW UNDO USING UNDO MONITORING SCRIPT'
        WHEN CONTENTS = 'TEMPORARY'
        THEN 'REVIEW TEMPORARY SPACE USAGE'
        ELSE 'REVIEW PERMANENT TABLESPACE CAPACITY'
    END AS REVIEW_ACTION
FROM DBA_TABLESPACES
ORDER BY TABLESPACE_NAME;

PROMPT
PROMPT ============================================================
PROMPT TABLESPACE MONITORING COMPLETED
PROMPT ============================================================

PROMPT Review WARNING and CRITICAL tablespaces.
PROMPT Check datafile autoextend limits and AWS storage capacity.
PROMPT Compare results over time to identify growth trends.

SPOOL OFF

UNDEFINE WARNING_PCT
UNDEFINE CRITICAL_PCT

SET VERIFY ON
```
