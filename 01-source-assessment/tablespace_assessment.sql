-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : tablespace_assessment.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/01-source-assessment/tablespace_assessment.sql
-- Purpose      : Assess Oracle tablespace configuration for AWS
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access
-- Important: Oracle tablespaces do not map one-to-one to PostgreSQL tablespaces, DBA_FREE_SPACE reports free extents, not necessarily all unused space inside   - -- allocated segments
-- ============================================================


SET PAGESIZE 100
SET LINESIZE 240
SET FEEDBACK ON
SET VERIFY OFF
SET TRIMSPOOL ON

COLUMN TABLESPACE_NAME FORMAT A30
COLUMN CONTENTS FORMAT A15
COLUMN STATUS FORMAT A15
COLUMN EXTENT_MANAGEMENT FORMAT A20
COLUMN ALLOCATION_TYPE FORMAT A20
COLUMN FILE_NAME FORMAT A75
COLUMN AUTOEXTENSIBLE FORMAT A15
COLUMN SIZE_GB FORMAT 999,999,990.99
COLUMN USED_GB FORMAT 999,999,990.99
COLUMN FREE_GB FORMAT 999,999,990.99
COLUMN USED_PERCENT FORMAT 990.99

SPOOL tablespace_assessment.lst

PROMPT ============================================================
PROMPT 1. TABLESPACE CONFIGURATION
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    BLOCK_SIZE,
    STATUS,
    CONTENTS,
    EXTENT_MANAGEMENT,
    ALLOCATION_TYPE,
    BIGFILE,
    LOGGING
FROM DBA_TABLESPACES
ORDER BY TABLESPACE_NAME;

PROMPT
PROMPT ============================================================
PROMPT 2. PERMANENT TABLESPACE ALLOCATION
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    ROUND(SUM(BYTES) / POWER(1024,3), 2) AS SIZE_GB,
    COUNT(*) AS DATAFILE_COUNT
FROM DBA_DATA_FILES
GROUP BY TABLESPACE_NAME
ORDER BY SIZE_GB DESC;

PROMPT
PROMPT ============================================================
PROMPT 3. PERMANENT TABLESPACE USED AND FREE SPACE
PROMPT ============================================================

SELECT
    D.TABLESPACE_NAME,
    ROUND(D.TOTAL_BYTES / POWER(1024,3), 2) AS SIZE_GB,
    ROUND(
        (D.TOTAL_BYTES - NVL(F.FREE_BYTES,0))
        / POWER(1024,3), 2
    ) AS USED_GB,
    ROUND(NVL(F.FREE_BYTES,0) / POWER(1024,3), 2) AS FREE_GB,
    ROUND(
        (D.TOTAL_BYTES - NVL(F.FREE_BYTES,0))
        / NULLIF(D.TOTAL_BYTES,0) * 100, 2
    ) AS USED_PERCENT
FROM
    (
        SELECT TABLESPACE_NAME, SUM(BYTES) AS TOTAL_BYTES
        FROM DBA_DATA_FILES
        GROUP BY TABLESPACE_NAME
    ) D
LEFT JOIN
    (
        SELECT TABLESPACE_NAME, SUM(BYTES) AS FREE_BYTES
        FROM DBA_FREE_SPACE
        GROUP BY TABLESPACE_NAME
    ) F
ON D.TABLESPACE_NAME = F.TABLESPACE_NAME
ORDER BY USED_PERCENT DESC;

PROMPT
PROMPT ============================================================
PROMPT 4. DATAFILE DETAILS
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    FILE_ID,
    FILE_NAME,
    ROUND(BYTES / POWER(1024,3), 2) AS SIZE_GB,
    AUTOEXTENSIBLE,
    ROUND(MAXBYTES / POWER(1024,3), 2) AS MAX_SIZE_GB,
    INCREMENT_BY,
    STATUS
FROM DBA_DATA_FILES
ORDER BY TABLESPACE_NAME, FILE_ID;

PROMPT
PROMPT ============================================================
PROMPT 5. AUTOEXTEND CONFIGURATION
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    COUNT(*) AS TOTAL_FILES,
    SUM(CASE WHEN AUTOEXTENSIBLE = 'YES'
             THEN 1 ELSE 0 END) AS AUTOEXTEND_FILES,
    SUM(CASE WHEN AUTOEXTENSIBLE = 'NO'
             THEN 1 ELSE 0 END) AS NON_AUTOEXTEND_FILES,
    ROUND(SUM(BYTES) / POWER(1024,3), 2) AS CURRENT_SIZE_GB,
    ROUND(SUM(MAXBYTES) / POWER(1024,3), 2) AS MAX_SIZE_GB
FROM DBA_DATA_FILES
GROUP BY TABLESPACE_NAME
ORDER BY CURRENT_SIZE_GB DESC;

PROMPT
PROMPT ============================================================
PROMPT 6. TEMPORARY TABLESPACE CONFIGURATION
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    BLOCK_SIZE,
    STATUS,
    CONTENTS,
    EXTENT_MANAGEMENT
FROM DBA_TABLESPACES
WHERE CONTENTS = 'TEMPORARY'
ORDER BY TABLESPACE_NAME;

PROMPT
PROMPT ============================================================
PROMPT 7. TEMPORARY TABLESPACE FILE ALLOCATION
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    COUNT(*) AS TEMPFILE_COUNT,
    ROUND(SUM(BYTES) / POWER(1024,3), 2) AS TEMP_SIZE_GB,
    SUM(CASE WHEN AUTOEXTENSIBLE = 'YES'
             THEN 1 ELSE 0 END) AS AUTOEXTEND_FILES,
    ROUND(SUM(MAXBYTES) / POWER(1024,3), 2) AS MAX_SIZE_GB
FROM DBA_TEMP_FILES
GROUP BY TABLESPACE_NAME
ORDER BY TEMP_SIZE_GB DESC;

PROMPT
PROMPT ============================================================
PROMPT 8. DEFAULT USER TABLESPACE ASSIGNMENT
PROMPT ============================================================

SELECT
    DEFAULT_TABLESPACE,
    COUNT(*) AS USER_COUNT
FROM DBA_USERS
WHERE ORACLE_MAINTAINED = 'N'
GROUP BY DEFAULT_TABLESPACE
ORDER BY USER_COUNT DESC;

PROMPT
PROMPT ============================================================
PROMPT 9. TABLESPACE ENCRYPTION
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    ENCRYPTED
FROM DBA_TABLESPACES
ORDER BY TABLESPACE_NAME;

PROMPT
PROMPT ============================================================
PROMPT 10. TABLESPACE USAGE ALERTS
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    ROUND(USED_SPACE * BLOCK_SIZE / POWER(1024,3), 2)
        AS USED_GB,
    ROUND(TABLESPACE_SIZE * BLOCK_SIZE / POWER(1024,3), 2)
        AS MAX_CAPACITY_GB,
    ROUND(USED_PERCENT, 2) AS USED_PERCENT,
    CASE
        WHEN USED_PERCENT >= 90 THEN 'CRITICAL'
        WHEN USED_PERCENT >= 80 THEN 'WARNING'
        ELSE 'NORMAL'
    END AS CAPACITY_STATUS
FROM DBA_TABLESPACE_USAGE_METRICS
ORDER BY USED_PERCENT DESC;

PROMPT
PROMPT ============================================================
PROMPT 11. TOTAL PERMANENT AND TEMPORARY ALLOCATION
PROMPT ============================================================

SELECT
    ROUND(
        (SELECT NVL(SUM(BYTES),0) FROM DBA_DATA_FILES)
        / POWER(1024,3), 2
    ) AS PERMANENT_SIZE_GB,
    ROUND(
        (SELECT NVL(SUM(BYTES),0) FROM DBA_TEMP_FILES)
        / POWER(1024,3), 2
    ) AS TEMPORARY_SIZE_GB
FROM DUAL;

PROMPT
PROMPT ============================================================
PROMPT TABLESPACE ASSESSMENT COMPLETED
PROMPT ============================================================

SPOOL OFF
