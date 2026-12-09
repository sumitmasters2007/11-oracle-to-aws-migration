-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : partitioning_assessment.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/01-source-assessment/partitioning_assessment.sql
-- Purpose      : Assess Oracle partitioning for AWS migration
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Important:
--   Segment bytes represent allocated space, not exact data volume.
--   Review target-engine partitioning capabilities before migration.
-- ============================================================


SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 100
SET LINESIZE 250
SET TRIMSPOOL ON
SET TAB OFF

COLUMN OWNER FORMAT A25
COLUMN TABLE_NAME FORMAT A40
COLUMN PARTITIONING_TYPE FORMAT A20
COLUMN SUBPARTITIONING_TYPE FORMAT A22
COLUMN PARTITION_NAME FORMAT A35
COLUMN SUBPARTITION_NAME FORMAT A35
COLUMN HIGH_VALUE FORMAT A65 WORD_WRAPPED
COLUMN INTERVAL FORMAT A30
COLUMN INDEX_NAME FORMAT A40
COLUMN INDEX_TYPE FORMAT A25
COLUMN STATUS FORMAT A15
COLUMN TABLESPACE_NAME FORMAT A30

SPOOL partitioning_assessment_output.txt

PROMPT
PROMPT ============================================================
PROMPT 1. PARTITIONED TABLE INVENTORY
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    PARTITIONING_TYPE,
    SUBPARTITIONING_TYPE,
    PARTITION_COUNT,
    DEF_SUBPARTITION_COUNT,
    INTERVAL
FROM DBA_PART_TABLES
WHERE OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT ============================================================
PROMPT 2. PARTITIONING STRATEGY SUMMARY
PROMPT ============================================================

SELECT
    PARTITIONING_TYPE,
    SUBPARTITIONING_TYPE,
    COUNT(*) AS PARTITIONED_TABLES
FROM DBA_PART_TABLES
WHERE OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
GROUP BY PARTITIONING_TYPE, SUBPARTITIONING_TYPE
ORDER BY PARTITIONED_TABLES DESC;

PROMPT
PROMPT ============================================================
PROMPT 3. PARTITION COUNTS BY TABLE
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    COUNT(*) AS ACTUAL_PARTITION_COUNT
FROM DBA_TAB_PARTITIONS
WHERE TABLE_OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
GROUP BY OWNER, TABLE_NAME
ORDER BY ACTUAL_PARTITION_COUNT DESC, OWNER, TABLE_NAME;

PROMPT
PROMPT ============================================================
PROMPT 4. PARTITION DETAILS
PROMPT ============================================================

SELECT
    TABLE_OWNER AS OWNER,
    TABLE_NAME,
    PARTITION_NAME,
    PARTITION_POSITION,
    HIGH_VALUE,
    TABLESPACE_NAME,
    NUM_ROWS,
    BLOCKS,
    LAST_ANALYZED
FROM DBA_TAB_PARTITIONS
WHERE TABLE_OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
ORDER BY TABLE_OWNER, TABLE_NAME, PARTITION_POSITION;

PROMPT
PROMPT ============================================================
PROMPT 5. SUBPARTITION INVENTORY
PROMPT ============================================================

SELECT
    TABLE_OWNER AS OWNER,
    TABLE_NAME,
    PARTITION_NAME,
    SUBPARTITION_NAME,
    SUBPARTITION_POSITION,
    TABLESPACE_NAME,
    NUM_ROWS,
    BLOCKS,
    LAST_ANALYZED
FROM DBA_TAB_SUBPARTITIONS
WHERE TABLE_OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
ORDER BY TABLE_OWNER, TABLE_NAME,
         PARTITION_NAME, SUBPARTITION_POSITION;

PROMPT
PROMPT ============================================================
PROMPT 6. PARTITION STORAGE ALLOCATION
PROMPT ============================================================

SELECT
    P.TABLE_OWNER AS OWNER,
    P.TABLE_NAME,
    COUNT(DISTINCT P.PARTITION_NAME) AS PARTITION_COUNT,
    ROUND(SUM(S.BYTES) / 1024 / 1024, 2) AS ALLOCATED_MB,
    ROUND(SUM(S.BYTES) / 1024 / 1024 / 1024, 2) AS ALLOCATED_GB
FROM DBA_TAB_PARTITIONS P
JOIN DBA_SEGMENTS S
    ON S.OWNER = P.TABLE_OWNER
   AND S.SEGMENT_NAME = P.TABLE_NAME
   AND S.PARTITION_NAME = P.PARTITION_NAME
   AND S.SEGMENT_TYPE = 'TABLE PARTITION'
WHERE P.TABLE_OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
GROUP BY P.TABLE_OWNER, P.TABLE_NAME
ORDER BY ALLOCATED_MB DESC;

PROMPT
PROMPT ============================================================
PROMPT 7. LARGEST TABLE PARTITIONS
PROMPT ============================================================

SELECT *
FROM (
    SELECT
        OWNER,
        SEGMENT_NAME AS TABLE_NAME,
        PARTITION_NAME,
        TABLESPACE_NAME,
        ROUND(BYTES / 1024 / 1024, 2) AS ALLOCATED_MB,
        ROUND(BYTES / 1024 / 1024 / 1024, 2) AS ALLOCATED_GB
    FROM DBA_SEGMENTS
    WHERE SEGMENT_TYPE = 'TABLE PARTITION'
      AND OWNER NOT IN (
          'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
          'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
      )
    ORDER BY BYTES DESC
)
WHERE ROWNUM <= 50;

PROMPT
PROMPT ============================================================
PROMPT 8. PARTITIONED INDEX INVENTORY
PROMPT ============================================================

SELECT
    OWNER,
    INDEX_NAME,
    TABLE_OWNER,
    TABLE_NAME,
    PARTITIONING_TYPE,
    SUBPARTITIONING_TYPE,
    LOCALITY,
    ALIGNMENT
FROM DBA_PART_INDEXES
WHERE OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
ORDER BY OWNER, TABLE_NAME, INDEX_NAME;

PROMPT
PROMPT ============================================================
PROMPT 9. INDEX PARTITION STATUS
PROMPT ============================================================

SELECT
    INDEX_OWNER AS OWNER,
    INDEX_NAME,
    PARTITION_NAME,
    STATUS,
    TABLESPACE_NAME,
    NUM_ROWS,
    LAST_ANALYZED
FROM DBA_IND_PARTITIONS
WHERE INDEX_OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
ORDER BY INDEX_OWNER, INDEX_NAME, PARTITION_NAME;

PROMPT
PROMPT ============================================================
PROMPT 10. INTERVAL PARTITIONING ASSESSMENT
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    PARTITIONING_TYPE,
    SUBPARTITIONING_TYPE,
    PARTITION_COUNT,
    INTERVAL
FROM DBA_PART_TABLES
WHERE INTERVAL IS NOT NULL
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT ============================================================
PROMPT 11. PARTITION TABLES WITHOUT RECENT STATISTICS
PROMPT ============================================================

SELECT
    TABLE_OWNER AS OWNER,
    TABLE_NAME,
    PARTITION_NAME,
    NUM_ROWS,
    LAST_ANALYZED
FROM DBA_TAB_PARTITIONS
WHERE LAST_ANALYZED IS NULL
   OR LAST_ANALYZED < SYSDATE - 30
ORDER BY TABLE_OWNER, TABLE_NAME, PARTITION_POSITION;

PROMPT
PROMPT ============================================================
PROMPT 12. PARTITIONING ASSESSMENT SUMMARY
PROMPT ============================================================

SELECT
    COUNT(*) AS TOTAL_PARTITIONED_TABLES,
    SUM(CASE
        WHEN PARTITIONING_TYPE = 'RANGE' THEN 1 ELSE 0
    END) AS RANGE_PARTITIONED_TABLES,
    SUM(CASE
        WHEN PARTITIONING_TYPE = 'LIST' THEN 1 ELSE 0
    END) AS LIST_PARTITIONED_TABLES,
    SUM(CASE
        WHEN PARTITIONING_TYPE = 'HASH' THEN 1 ELSE 0
    END) AS HASH_PARTITIONED_TABLES,
    SUM(CASE
        WHEN SUBPARTITIONING_TYPE <> 'NONE' THEN 1 ELSE 0
    END) AS SUBPARTITIONED_TABLES
FROM DBA_PART_TABLES
WHERE OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
);

PROMPT
PROMPT ============================================================
PROMPT PARTITIONING ASSESSMENT COMPLETED
PROMPT ============================================================

SPOOL OFF

SET ECHO OFF
