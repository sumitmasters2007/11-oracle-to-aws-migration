-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : database_size_assessment.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/01-source-assessment/database_size_assessment.sql
-- Purpose      : Collect Oracle source database inventory
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access
-- Important: Allocated datafile size is not the same as actual data volume or required AWS storage. For Aurora PostgreSQL, account for differences in storage architecture, indexes, data types, compression, and migration overhead. The report is an assessment baseline, not a final AWS sizing recommendation.
-- ============================================================


SET PAGESIZE 100
SET LINESIZE 220
SET FEEDBACK ON
SET VERIFY OFF
SET TRIMSPOOL ON

COLUMN METRIC FORMAT A40
COLUMN TABLESPACE_NAME FORMAT A30
COLUMN FILE_NAME FORMAT A75
COLUMN STATUS FORMAT A15
COLUMN CONTENTS FORMAT A15
COLUMN SIZE_GB FORMAT 999,999,990.99
COLUMN USED_GB FORMAT 999,999,990.99
COLUMN FREE_GB FORMAT 999,999,990.99
COLUMN USED_PERCENT FORMAT 990.99

SPOOL database_size_assessment.lst

PROMPT ============================================================
PROMPT 1. TOTAL DATABASE DATAFILE ALLOCATION
PROMPT ============================================================

SELECT
    'Total Datafile Allocation' AS METRIC,
    ROUND(SUM(BYTES) / POWER(1024,3), 2) AS SIZE_GB
FROM DBA_DATA_FILES;

PROMPT
PROMPT ============================================================
PROMPT 2. TOTAL DATAFILE ALLOCATION BY TABLESPACE
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    ROUND(SUM(BYTES) / POWER(1024,3), 2) AS SIZE_GB
FROM DBA_DATA_FILES
GROUP BY TABLESPACE_NAME
ORDER BY SIZE_GB DESC;

PROMPT
PROMPT ============================================================
PROMPT 3. TABLESPACE USED AND FREE SPACE
PROMPT ============================================================

SELECT
    D.TABLESPACE_NAME,
    ROUND(D.TOTAL_BYTES / POWER(1024,3), 2) AS SIZE_GB,
    ROUND((D.TOTAL_BYTES - NVL(F.FREE_BYTES,0))
          / POWER(1024,3), 2) AS USED_GB,
    ROUND(NVL(F.FREE_BYTES,0) / POWER(1024,3), 2) AS FREE_GB,
    ROUND(
        (D.TOTAL_BYTES - NVL(F.FREE_BYTES,0))
        / NULLIF(D.TOTAL_BYTES,0) * 100, 2
    ) AS USED_PERCENT
FROM
    (SELECT TABLESPACE_NAME, SUM(BYTES) TOTAL_BYTES
     FROM DBA_DATA_FILES
     GROUP BY TABLESPACE_NAME) D
LEFT JOIN
    (SELECT TABLESPACE_NAME, SUM(BYTES) FREE_BYTES
     FROM DBA_FREE_SPACE
     GROUP BY TABLESPACE_NAME) F
ON D.TABLESPACE_NAME = F.TABLESPACE_NAME
ORDER BY USED_PERCENT DESC;

PROMPT
PROMPT ============================================================
PROMPT 4. INDIVIDUAL DATAFILE DETAILS
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    FILE_ID,
    FILE_NAME,
    ROUND(BYTES / POWER(1024,3), 2) AS SIZE_GB,
    AUTOEXTENSIBLE,
    ROUND(MAXBYTES / POWER(1024,3), 2) AS MAX_SIZE_GB,
    STATUS
FROM DBA_DATA_FILES
ORDER BY TABLESPACE_NAME, FILE_ID;

PROMPT
PROMPT ============================================================
PROMPT 5. DATAFILE AUTOEXTEND CONFIGURATION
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
PROMPT 6. TEMPORARY TABLESPACE ALLOCATION
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    ROUND(SUM(BYTES) / POWER(1024,3), 2) AS TEMP_SIZE_GB
FROM DBA_TEMP_FILES
GROUP BY TABLESPACE_NAME
ORDER BY TEMP_SIZE_GB DESC;

PROMPT
PROMPT ============================================================
PROMPT 7. TOTAL TEMPORARY FILE ALLOCATION
PROMPT ============================================================

SELECT
    ROUND(SUM(BYTES) / POWER(1024,3), 2) AS TOTAL_TEMP_GB
FROM DBA_TEMP_FILES;

PROMPT
PROMPT ============================================================
PROMPT 8. DATABASE SEGMENT SIZE BY OWNER
PROMPT ============================================================

SELECT
    OWNER,
    ROUND(SUM(BYTES) / POWER(1024,3), 2) AS SEGMENT_SIZE_GB
FROM DBA_SEGMENTS
GROUP BY OWNER
ORDER BY SEGMENT_SIZE_GB DESC;

PROMPT
PROMPT ============================================================
PROMPT 9. DATABASE SEGMENT SIZE BY SEGMENT TYPE
PROMPT ============================================================

SELECT
    SEGMENT_TYPE,
    ROUND(SUM(BYTES) / POWER(1024,3), 2) AS SIZE_GB
FROM DBA_SEGMENTS
GROUP BY SEGMENT_TYPE
ORDER BY SIZE_GB DESC;

PROMPT
PROMPT ============================================================
PROMPT 10. TOTAL ALLOCATED DATA AND TEMPORARY FILE SPACE
PROMPT ============================================================

SELECT
    ROUND(
        (SELECT NVL(SUM(BYTES),0) FROM DBA_DATA_FILES)
        / POWER(1024,3), 2
    ) AS DATAFILE_GB,
    ROUND(
        (SELECT NVL(SUM(BYTES),0) FROM DBA_TEMP_FILES)
        / POWER(1024,3), 2
    ) AS TEMPFILE_GB,
    ROUND(
        ((SELECT NVL(SUM(BYTES),0) FROM DBA_DATA_FILES) +
         (SELECT NVL(SUM(BYTES),0) FROM DBA_TEMP_FILES))
        / POWER(1024,3), 2
    ) AS TOTAL_ALLOCATED_GB
FROM DUAL;

PROMPT
PROMPT ============================================================
PROMPT DATABASE SIZE ASSESSMENT COMPLETED
PROMPT ============================================================

SPOOL OFF
