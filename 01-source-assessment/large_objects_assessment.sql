-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : large_objects_assessment.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/01-source-assessment/large_objects_assessment.sql
-- Purpose      : Assess Oracle LOB storage for AWS migration
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access
-- Important: Oracle BLOB and CLOB columns generally require appropriate mapping to PostgreSQL BYTEA, TEXT, or other target representations, - For partitioned LOBs, -- review partition and subpartition storage separately. Avoid treating the LOB column count as the number of physical LOB segments.
-- ============================================================



SET PAGESIZE 100
SET LINESIZE 240
SET FEEDBACK ON
SET VERIFY OFF
SET TRIMSPOOL ON

COLUMN OWNER FORMAT A25
COLUMN TABLE_NAME FORMAT A35
COLUMN COLUMN_NAME FORMAT A30
COLUMN SEGMENT_NAME FORMAT A40
COLUMN TABLESPACE_NAME FORMAT A25
COLUMN SECUREFILE FORMAT A12
COLUMN IN_ROW FORMAT A10
COLUMN LOB_TYPE FORMAT A15
COLUMN SIZE_GB FORMAT 999,999,990.99

SPOOL large_objects_assessment.lst

PROMPT ============================================================
PROMPT 1. TOTAL LOB COLUMNS BY SCHEMA AND TYPE
PROMPT ============================================================

SELECT
    OWNER,
    COLUMN_NAME,
    DATA_TYPE,
    COUNT(*) AS LOB_COLUMN_COUNT
FROM DBA_LOBS
GROUP BY OWNER, COLUMN_NAME, DATA_TYPE
ORDER BY OWNER, COLUMN_NAME;

PROMPT
PROMPT ============================================================
PROMPT 2. LOB COLUMN INVENTORY
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    SEGMENT_NAME,
    TABLESPACE_NAME,
    SECUREFILE,
    IN_ROW,
    CHUNK,
    RETENTION,
    CACHE
FROM DBA_LOBS
ORDER BY OWNER, TABLE_NAME, COLUMN_NAME;

PROMPT
PROMPT ============================================================
PROMPT 3. LOB STORAGE BY SCHEMA
PROMPT ============================================================

SELECT
    OWNER,
    ROUND(SUM(BYTES) / POWER(1024,3), 2) AS LOB_SIZE_GB,
    COUNT(*) AS LOB_SEGMENTS
FROM DBA_SEGMENTS
WHERE SEGMENT_TYPE IN (
    'LOBSEGMENT',
    'LOB PARTITION',
    'LOB SUBPARTITION'
)
GROUP BY OWNER
ORDER BY LOB_SIZE_GB DESC;

PROMPT
PROMPT ============================================================
PROMPT 4. LARGEST LOB SEGMENTS
PROMPT ============================================================

SELECT *
FROM (
    SELECT
        OWNER,
        SEGMENT_NAME,
        PARTITION_NAME,
        TABLESPACE_NAME,
        SEGMENT_TYPE,
        ROUND(BYTES / POWER(1024,3), 2) AS SIZE_GB
    FROM DBA_SEGMENTS
    WHERE SEGMENT_TYPE IN (
        'LOBSEGMENT',
        'LOB PARTITION',
        'LOB SUBPARTITION'
    )
    ORDER BY BYTES DESC
)
WHERE ROWNUM <= 30;

PROMPT
PROMPT ============================================================
PROMPT 5. SECUREFILE AND BASICFILE SUMMARY
PROMPT ============================================================

SELECT
    OWNER,
    SECUREFILE,
    COUNT(*) AS LOB_COLUMN_COUNT
FROM DBA_LOBS
GROUP BY OWNER, SECUREFILE
ORDER BY OWNER, SECUREFILE;

PROMPT
PROMPT ============================================================
PROMPT 6. LOB STORAGE BY TABLE
PROMPT ============================================================

SELECT
    L.OWNER,
    L.TABLE_NAME,
    COUNT(*) AS LOB_COLUMN_COUNT,
    ROUND(NVL(SUM(S.BYTES),0) / POWER(1024,3), 2)
        AS LOB_SIZE_GB
FROM DBA_LOBS L
LEFT JOIN DBA_SEGMENTS S
    ON S.OWNER = L.OWNER
   AND S.SEGMENT_NAME = L.SEGMENT_NAME
   AND S.SEGMENT_TYPE IN (
       'LOBSEGMENT',
       'LOB PARTITION',
       'LOB SUBPARTITION'
   )
GROUP BY L.OWNER, L.TABLE_NAME
ORDER BY LOB_SIZE_GB DESC;

PROMPT
PROMPT ============================================================
PROMPT 7. LOB TABLESPACE DISTRIBUTION
PROMPT ============================================================

SELECT
    TABLESPACE_NAME,
    SECUREFILE,
    COUNT(*) AS LOB_COLUMN_COUNT
FROM DBA_LOBS
GROUP BY TABLESPACE_NAME, SECUREFILE
ORDER BY TABLESPACE_NAME, SECUREFILE;

PROMPT
PROMPT ============================================================
PROMPT 8. LOB RETENTION AND CACHE CONFIGURATION
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    RETENTION,
    PCTVERSION,
    CACHE,
    LOGGING,
    IN_ROW
FROM DBA_LOBS
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT ============================================================
PROMPT 9. BFILE COLUMN INVENTORY
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME
FROM DBA_TAB_COLUMNS
WHERE DATA_TYPE = 'BFILE'
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT ============================================================
PROMPT 10. TOTAL LOB SEGMENT ALLOCATION
PROMPT ============================================================

SELECT
    ROUND(SUM(BYTES) / POWER(1024,3), 2)
        AS TOTAL_LOB_SIZE_GB,
    COUNT(*) AS TOTAL_LOB_SEGMENTS
FROM DBA_SEGMENTS
WHERE SEGMENT_TYPE IN (
    'LOBSEGMENT',
    'LOB PARTITION',
    'LOB SUBPARTITION'
);

PROMPT
PROMPT ============================================================
PROMPT LOB ASSESSMENT COMPLETED
PROMPT ============================================================

SPOOL OFF
