- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : table_inventory.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/01-source-assessment/table_inventory.sql
-- Purpose      : Collect Oracle source database inventory
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access
-- Important: NUM_ROWS comes from Oracle optimizer statistics; it is not necessarily the current exact row count, Segment size represents allocated storage, not -- -- actual row data size.Partitioning and compression capabilities differ between Oracle and PostgreSQL targets, The query in section 8 should use parentheses to -- -- ensure both stale-statistics conditions apply only to ordinary tables
-- ============================================================


SET PAGESIZE 100
SET LINESIZE 240
SET FEEDBACK ON
SET VERIFY OFF
SET TRIMSPOOL ON

COLUMN OWNER FORMAT A25
COLUMN TABLE_NAME FORMAT A40
COLUMN TABLESPACE_NAME FORMAT A25
COLUMN PARTITIONED FORMAT A12
COLUMN COMPRESSION FORMAT A15
COLUMN NUM_ROWS FORMAT 999,999,999,999
COLUMN SIZE_GB FORMAT 999,999,990.99
COLUMN LAST_ANALYZED FORMAT A20

SPOOL table_inventory.lst

PROMPT ============================================================
PROMPT 1. TOTAL TABLE COUNT BY SCHEMA
PROMPT ============================================================

SELECT
    OWNER,
    COUNT(*) AS TOTAL_TABLES
FROM DBA_TABLES
WHERE NESTED = 'NO'
AND SECONDARY = 'N'
GROUP BY OWNER
ORDER BY TOTAL_TABLES DESC;

PROMPT
PROMPT ============================================================
PROMPT 2. TABLE INVENTORY AND STATISTICS
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    TABLESPACE_NAME,
    NUM_ROWS,
    BLOCKS,
    AVG_ROW_LEN,
    PARTITIONED,
    COMPRESSION,
    LAST_ANALYZED
FROM DBA_TABLES
WHERE NESTED = 'NO'
AND SECONDARY = 'N'
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT ============================================================
PROMPT 3. TABLE STORAGE BY SCHEMA
PROMPT ============================================================

SELECT
    OWNER,
    ROUND(SUM(BYTES) / POWER(1024,3), 2) AS SIZE_GB,
    COUNT(DISTINCT SEGMENT_NAME) AS TABLE_SEGMENTS
FROM DBA_SEGMENTS
WHERE SEGMENT_TYPE IN ('TABLE', 'TABLE PARTITION',
                       'TABLE SUBPARTITION')
GROUP BY OWNER
ORDER BY SIZE_GB DESC;

PROMPT
PROMPT ============================================================
PROMPT 4. LARGEST TABLES BY ALLOCATED STORAGE
PROMPT ============================================================

SELECT *
FROM (
    SELECT
        OWNER,
        SEGMENT_NAME AS TABLE_NAME,
        ROUND(SUM(BYTES) / POWER(1024,3), 2) AS SIZE_GB
    FROM DBA_SEGMENTS
    WHERE SEGMENT_TYPE IN (
        'TABLE',
        'TABLE PARTITION',
        'TABLE SUBPARTITION'
    )
    GROUP BY OWNER, SEGMENT_NAME
    ORDER BY SUM(BYTES) DESC
)
WHERE ROWNUM <= 30;

PROMPT
PROMPT ============================================================
PROMPT 5. PARTITIONED TABLE INVENTORY
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    PARTITIONING_TYPE,
    SUBPARTITIONING_TYPE,
    PARTITION_COUNT
FROM DBA_PART_TABLES
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT ============================================================
PROMPT 6. TABLE PARTITION COUNTS
PROMPT ============================================================

SELECT
    TABLE_OWNER AS OWNER,
    TABLE_NAME,
    COUNT(*) AS PARTITION_COUNT
FROM DBA_TAB_PARTITIONS
GROUP BY TABLE_OWNER, TABLE_NAME
ORDER BY PARTITION_COUNT DESC;

PROMPT
PROMPT ============================================================
PROMPT 7. TABLE COMPRESSION SUMMARY
PROMPT ============================================================

SELECT
    OWNER,
    COMPRESSION,
    COMPRESS_FOR,
    COUNT(*) AS TABLE_COUNT
FROM DBA_TABLES
WHERE NESTED = 'NO'
AND SECONDARY = 'N'
GROUP BY OWNER, COMPRESSION, COMPRESS_FOR
ORDER BY OWNER, COMPRESSION;

PROMPT
PROMPT ============================================================
PROMPT 8. TABLES WITHOUT RECENT STATISTICS
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    NUM_ROWS,
    LAST_ANALYZED
FROM DBA_TABLES
WHERE LAST_ANALYZED IS NULL
   OR LAST_ANALYZED < SYSDATE - 30
AND NESTED = 'NO'
AND SECONDARY = 'N'
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT ============================================================
PROMPT 9. TABLES WITH LOB COLUMNS
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    SEGMENT_NAME,
    TABLESPACE_NAME,
    SECUREFILE
FROM DBA_LOBS
ORDER BY OWNER, TABLE_NAME, COLUMN_NAME;

PROMPT
PROMPT ============================================================
PROMPT 10. TABLES WITH EMPTY OR ZERO ROW ESTIMATES
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    NUM_ROWS,
    LAST_ANALYZED
FROM DBA_TABLES
WHERE NUM_ROWS = 0
   OR NUM_ROWS IS NULL
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT ============================================================
PROMPT 11. TABLE INVENTORY SUMMARY
PROMPT ============================================================

SELECT
    COUNT(*) AS TOTAL_TABLES,
    SUM(CASE WHEN PARTITIONED = 'YES'
             THEN 1 ELSE 0 END) AS PARTITIONED_TABLES,
    SUM(CASE WHEN COMPRESSION = 'ENABLED'
             THEN 1 ELSE 0 END) AS COMPRESSED_TABLES,
    SUM(CASE WHEN LAST_ANALYZED IS NULL
             THEN 1 ELSE 0 END) AS TABLES_WITHOUT_STATS
FROM DBA_TABLES
WHERE NESTED = 'NO'
AND SECONDARY = 'N';

PROMPT
PROMPT ============================================================
PROMPT TABLE INVENTORY COMPLETED
PROMPT ============================================================

SPOOL OFF
