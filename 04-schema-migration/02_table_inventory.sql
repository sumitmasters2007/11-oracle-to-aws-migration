-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 02_table_inventory.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/04-schema-migration/02_table_inventory.sql
-- Purpose      : Collect Oracle table inventory and metadata
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Description  :
--   * NUM_ROWS is based on table statistics and may be stale.
--   * COUNT(*) is intentionally not executed because it can
--     cause significant workload on production tables.
--   * Segment bytes represent allocated storage, not necessarily
--     actual exported data size.
-- ============================================================


SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 100
SET LINESIZE 240
SET TRIMSPOOL ON
SET TAB OFF

COLUMN OWNER FORMAT A25
COLUMN TABLE_NAME FORMAT A40
COLUMN TABLESPACE_NAME FORMAT A25
COLUMN TEMPORARY FORMAT A10
COLUMN PARTITIONED FORMAT A12
COLUMN IOT_TYPE FORMAT A15
COLUMN LOGGING FORMAT A10
COLUMN COMPRESSION FORMAT A15
COLUMN ROW_MOVEMENT FORMAT A15

PROMPT
PROMPT =========================================================
PROMPT 01. TOTAL TABLE COUNT BY SCHEMA
PROMPT =========================================================

SELECT
    OWNER,
    COUNT(*) AS TABLE_COUNT
FROM DBA_TABLES
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER
ORDER BY TABLE_COUNT DESC;

PROMPT
PROMPT =========================================================
PROMPT 02. COMPLETE TABLE INVENTORY
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    TABLESPACE_NAME,
    NUM_ROWS,
    BLOCKS,
    AVG_ROW_LEN,
    LAST_ANALYZED,
    TEMPORARY,
    PARTITIONED,
    IOT_TYPE,
    LOGGING,
    COMPRESSION,
    ROW_MOVEMENT
FROM DBA_TABLES
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT =========================================================
PROMPT 03. TABLE COUNTS BY TABLESPACE
PROMPT =========================================================

SELECT
    OWNER,
    TABLESPACE_NAME,
    COUNT(*) AS TABLE_COUNT
FROM DBA_TABLES
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, TABLESPACE_NAME
ORDER BY OWNER, TABLESPACE_NAME;

PROMPT
PROMPT =========================================================
PROMPT 04. TABLE PARTITIONING SUMMARY
PROMPT =========================================================

SELECT
    OWNER,
    PARTITIONED,
    COUNT(*) AS TABLE_COUNT
FROM DBA_TABLES
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, PARTITIONED
ORDER BY OWNER, PARTITIONED;

PROMPT
PROMPT =========================================================
PROMPT 05. PARTITIONED TABLE INVENTORY
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    PARTITIONING_TYPE,
    SUBPARTITIONING_TYPE,
    PARTITION_COUNT,
    DEF_SUBPARTITION_COUNT
FROM DBA_PART_TABLES
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT =========================================================
PROMPT 06. TABLE PARTITION DETAILS
PROMPT =========================================================

SELECT
    TABLE_OWNER,
    TABLE_NAME,
    PARTITION_NAME,
    PARTITION_POSITION,
    TABLESPACE_NAME,
    NUM_ROWS,
    BLOCKS,
    LAST_ANALYZED,
    HIGH_VALUE_LENGTH
FROM DBA_TAB_PARTITIONS
WHERE TABLE_OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY TABLE_OWNER, TABLE_NAME, PARTITION_POSITION;

PROMPT
PROMPT =========================================================
PROMPT 07. SUBPARTITIONED TABLE DETAILS
PROMPT =========================================================

SELECT
    TABLE_OWNER,
    TABLE_NAME,
    PARTITION_NAME,
    SUBPARTITION_NAME,
    SUBPARTITION_POSITION,
    TABLESPACE_NAME,
    NUM_ROWS,
    BLOCKS
FROM DBA_TAB_SUBPARTITIONS
WHERE TABLE_OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY
    TABLE_OWNER,
    TABLE_NAME,
    PARTITION_NAME,
    SUBPARTITION_POSITION;

PROMPT
PROMPT =========================================================
PROMPT 08. TABLE STORAGE ALLOCATION
PROMPT =========================================================

SELECT
    OWNER,
    SEGMENT_NAME AS TABLE_NAME,
    TABLESPACE_NAME,
    COUNT(*) AS SEGMENT_COUNT,
    ROUND(SUM(BYTES) / 1024 / 1024, 2)
        AS ALLOCATED_MB,
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2)
        AS ALLOCATED_GB
FROM DBA_SEGMENTS
WHERE SEGMENT_TYPE IN (
    'TABLE',
    'TABLE PARTITION',
    'TABLE SUBPARTITION'
)
AND OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, SEGMENT_NAME, TABLESPACE_NAME
ORDER BY SUM(BYTES) DESC;

PROMPT
PROMPT =========================================================
PROMPT 09. LARGEST TABLES - TOP 50
PROMPT =========================================================

SELECT *
FROM (
    SELECT
        OWNER,
        SEGMENT_NAME AS TABLE_NAME,
        ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2)
            AS ALLOCATED_GB
    FROM DBA_SEGMENTS
    WHERE SEGMENT_TYPE IN (
        'TABLE',
        'TABLE PARTITION',
        'TABLE SUBPARTITION'
    )
    AND OWNER NOT IN ('SYS', 'SYSTEM')
    GROUP BY OWNER, SEGMENT_NAME
    ORDER BY SUM(BYTES) DESC
)
WHERE ROWNUM <= 50;

PROMPT
PROMPT =========================================================
PROMPT 10. TABLE ROW COUNT STATISTICS
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    NUM_ROWS,
    BLOCKS,
    AVG_ROW_LEN,
    LAST_ANALYZED,
    STALE_STATS
FROM DBA_TAB_STATISTICS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
AND OBJECT_TYPE = 'TABLE'
AND PARTITION_NAME IS NULL
ORDER BY NUM_ROWS DESC NULLS LAST;

PROMPT
PROMPT =========================================================
PROMPT 11. TABLE COMPRESSION CONFIGURATION
PROMPT =========================================================

SELECT
    OWNER,
    COMPRESSION,
    COMPRESS_FOR,
    COUNT(*) AS TABLE_COUNT
FROM DBA_TABLES
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, COMPRESSION, COMPRESS_FOR
ORDER BY OWNER, COMPRESSION, COMPRESS_FOR;

PROMPT
PROMPT =========================================================
PROMPT 12. TEMPORARY TABLE INVENTORY
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    TABLESPACE_NAME,
    DURATION
FROM DBA_TABLES
WHERE TEMPORARY = 'Y'
AND OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT =========================================================
PROMPT 13. EXTERNAL TABLE INVENTORY
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    TYPE_NAME,
    DEFAULT_DIRECTORY_NAME,
    ACCESS_TYPE
FROM DBA_EXTERNAL_TABLES
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT =========================================================
PROMPT 14. TABLE COLUMN COUNT
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COUNT(*) AS COLUMN_COUNT
FROM DBA_TAB_COLUMNS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, TABLE_NAME
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT =========================================================
PROMPT 15. TABLES WITH LONG / LOB COLUMNS
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_LENGTH,
    CHAR_LENGTH,
    CHAR_USED
FROM DBA_TAB_COLUMNS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
AND DATA_TYPE IN (
    'LONG',
    'LONG RAW',
    'CLOB',
    'NCLOB',
    'BLOB',
    'BFILE'
)
ORDER BY OWNER, TABLE_NAME, COLUMN_ID;

PROMPT
PROMPT =========================================================
PROMPT 16. TABLES WITH MISSING STATISTICS
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    NUM_ROWS,
    LAST_ANALYZED,
    STALE_STATS
FROM DBA_TAB_STATISTICS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
AND OBJECT_TYPE = 'TABLE'
AND PARTITION_NAME IS NULL
AND LAST_ANALYZED IS NULL
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT =========================================================
PROMPT 17. TABLE LOGGING CONFIGURATION
PROMPT =========================================================

SELECT
    OWNER,
    LOGGING,
    COUNT(*) AS TABLE_COUNT
FROM DBA_TABLES
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, LOGGING
ORDER BY OWNER, LOGGING;

PROMPT
PROMPT =========================================================
PROMPT 18. TABLE INVENTORY COLLECTION METADATA
PROMPT =========================================================

SELECT
    SYS_CONTEXT('USERENV', 'DB_NAME') AS DATABASE_NAME,
    SYS_CONTEXT('USERENV', 'SESSION_USER') AS COLLECTION_USER,
    SYS_CONTEXT('USERENV', 'CON_NAME') AS CONTAINER_NAME,
    SYSDATE AS COLLECTION_DATE
FROM DUAL;

PROMPT
PROMPT =========================================================
PROMPT TABLE INVENTORY COMPLETED
PROMPT ============================================================

SET VERIFY ON
