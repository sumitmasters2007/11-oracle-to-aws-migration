-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 01_source_database_metrics.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/03-performance-baseline/01_source_database_metrics.sql
-- Purpose      : Identify top resource-consuming SQL statements for Oracle-to-AWS migration performance baseline
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access
-- IMPORTANT:
--   Execute during representative business workload.
--   Capture multiple samples during peak and off-peak hours.
--   This script does not modify database objects or settings.
--
-- ============================================================

SET LINESIZE 250
SET PAGESIZE 100
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD HH24:MI:SS';

-- ============================================================
-- SECTION 1: DATABASE IDENTIFICATION
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 1. DATABASE IDENTIFICATION
PROMPT ==========================================================

SELECT
    NAME,
    DBID,
    CREATED,
    DATABASE_ROLE,
    OPEN_MODE,
    LOG_MODE,
    PLATFORM_NAME,
    CDB
FROM V$DATABASE;

-- ============================================================
-- SECTION 2: INSTANCE INFORMATION
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 2. INSTANCE INFORMATION
PROMPT ==========================================================

SELECT
    INSTANCE_NUMBER,
    INSTANCE_NAME,
    HOST_NAME,
    VERSION,
    STATUS,
    STARTUP_TIME,
    THREAD#,
    ARCHIVER
FROM V$INSTANCE;

-- ============================================================
-- SECTION 3: DATABASE VERSION
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 3. DATABASE VERSION
PROMPT ==========================================================

SELECT
    BANNER
FROM V$VERSION
ORDER BY BANNER;

-- ============================================================
-- SECTION 4: DATABASE SIZE
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 4. DATABASE SIZE
PROMPT ==========================================================

SELECT
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2)
        AS ALLOCATED_DATAFILE_SIZE_GB
FROM DBA_DATA_FILES;

-- ============================================================
-- SECTION 5: TEMPORARY TABLESPACE SIZE
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 5. TEMPORARY TABLESPACE SIZE
PROMPT ==========================================================

SELECT
    TABLESPACE_NAME,
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2)
        AS TEMP_SIZE_GB
FROM DBA_TEMP_FILES
GROUP BY TABLESPACE_NAME
ORDER BY TABLESPACE_NAME;

-- ============================================================
-- SECTION 6: TABLESPACE UTILIZATION
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 6. TABLESPACE UTILIZATION
PROMPT ==========================================================

SELECT
    DF.TABLESPACE_NAME,
    ROUND(DF.ALLOCATED_MB, 2) AS ALLOCATED_MB,
    ROUND(NVL(FS.FREE_MB, 0), 2) AS FREE_MB,
    ROUND(DF.ALLOCATED_MB - NVL(FS.FREE_MB, 0), 2)
        AS USED_MB,
    ROUND(
        (DF.ALLOCATED_MB - NVL(FS.FREE_MB, 0))
        / NULLIF(DF.ALLOCATED_MB, 0) * 100, 2
    ) AS USED_PERCENT
FROM
    (
        SELECT
            TABLESPACE_NAME,
            SUM(BYTES) / 1024 / 1024 AS ALLOCATED_MB
        FROM DBA_DATA_FILES
        GROUP BY TABLESPACE_NAME
    ) DF
LEFT JOIN
    (
        SELECT
            TABLESPACE_NAME,
            SUM(BYTES) / 1024 / 1024 AS FREE_MB
        FROM DBA_FREE_SPACE
        GROUP BY TABLESPACE_NAME
    ) FS
ON DF.TABLESPACE_NAME = FS.TABLESPACE_NAME
ORDER BY USED_PERCENT DESC;

-- ============================================================
-- SECTION 7: DATABASE SYSTEM METRICS
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 7. DATABASE SYSTEM METRICS
PROMPT ==========================================================

SELECT
    METRIC_NAME,
    ROUND(VALUE, 2) AS METRIC_VALUE,
    METRIC_UNIT,
    BEGIN_TIME,
    END_TIME
FROM V$SYSMETRIC
WHERE GROUP_ID = 2
ORDER BY METRIC_NAME;

-- ============================================================
-- SECTION 8: DATABASE WORKLOAD STATISTICS
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 8. DATABASE WORKLOAD STATISTICS
PROMPT ==========================================================

SELECT
    NAME,
    VALUE
FROM V$SYSSTAT
WHERE NAME IN (
    'user commits',
    'user rollbacks',
    'user calls',
    'execute count',
    'parse count (total)',
    'parse count (hard)',
    'physical reads',
    'physical writes',
    'session logical reads',
    'db block gets',
    'consistent gets',
    'redo size',
    'sorts (memory)',
    'sorts (disk)'
)
ORDER BY NAME;

-- ============================================================
-- SECTION 9: CPU AND MEMORY CONFIGURATION
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 9. CPU AND MEMORY CONFIGURATION
PROMPT ==========================================================

SELECT
    NAME,
    DISPLAY_VALUE
FROM V$PARAMETER
WHERE NAME IN (
    'cpu_count',
    'sga_target',
    'sga_max_size',
    'pga_aggregate_target',
    'pga_aggregate_limit',
    'memory_target',
    'memory_max_target',
    'db_cache_size',
    'shared_pool_size',
    'processes',
    'sessions'
)
ORDER BY NAME;

-- ============================================================
-- SECTION 10: SGA COMPONENT UTILIZATION
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 10. SGA COMPONENT UTILIZATION
PROMPT ==========================================================

SELECT
    COMPONENT,
    ROUND(CURRENT_SIZE / 1024 / 1024, 2) AS CURRENT_MB,
    ROUND(MIN_SIZE / 1024 / 1024, 2) AS MIN_MB,
    ROUND(MAX_SIZE / 1024 / 1024, 2) AS MAX_MB
FROM V$SGA_DYNAMIC_COMPONENTS
WHERE CURRENT_SIZE > 0
ORDER BY CURRENT_SIZE DESC;

-- ============================================================
-- SECTION 11: PGA STATISTICS
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 11. PGA STATISTICS
PROMPT ==========================================================

SELECT
    NAME,
    VALUE,
    UNIT
FROM V$PGASTAT
ORDER BY NAME;

-- ============================================================
-- SECTION 12: SESSION UTILIZATION
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 12. SESSION UTILIZATION
PROMPT ==========================================================

SELECT
    STATUS,
    COUNT(*) AS SESSION_COUNT
FROM V$SESSION
GROUP BY STATUS
ORDER BY STATUS;

-- ============================================================
-- SECTION 13: DATABASE RESOURCE LIMITS
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 13. DATABASE RESOURCE LIMITS
PROMPT ==========================================================

SELECT
    RESOURCE_NAME,
    CURRENT_UTILIZATION,
    MAX_UTILIZATION,
    LIMIT_VALUE
FROM V$RESOURCE_LIMIT
WHERE RESOURCE_NAME IN (
    'processes',
    'sessions',
    'transactions'
)
ORDER BY RESOURCE_NAME;

-- ============================================================
-- SECTION 14: OPERATING SYSTEM STATISTICS
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 14. OPERATING SYSTEM STATISTICS
PROMPT ==========================================================

SELECT
    STAT_NAME,
    VALUE
FROM V$OSSTAT
WHERE STAT_NAME IN (
    'NUM_CPUS',
    'NUM_CPU_CORES',
    'NUM_CPU_SOCKETS',
    'PHYSICAL_MEMORY_BYTES',
    'LOAD',
    'BUSY_TIME',
    'IDLE_TIME'
)
ORDER BY STAT_NAME;

-- ============================================================
-- SECTION 15: DATABASE UPTIME
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 15. DATABASE UPTIME
PROMPT ==========================================================

SELECT
    INSTANCE_NAME,
    STARTUP_TIME,
    ROUND(
        (SYSDATE - STARTUP_TIME) * 24, 2
    ) AS UPTIME_HOURS,
    ROUND(
        SYSDATE - STARTUP_TIME, 2
    ) AS UPTIME_DAYS
FROM V$INSTANCE;

-- ============================================================
-- SECTION 16: DATABASE FILE COUNTS
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 16. DATABASE FILE COUNTS
PROMPT ==========================================================

SELECT
    'DATAFILES' AS FILE_TYPE,
    COUNT(*) AS FILE_COUNT
FROM DBA_DATA_FILES
UNION ALL
SELECT
    'TEMPFILES',
    COUNT(*)
FROM DBA_TEMP_FILES
UNION ALL
SELECT
    'CONTROLFILES',
    COUNT(*)
FROM V$CONTROLFILE
UNION ALL
SELECT
    'ONLINE REDO LOG GROUPS',
    COUNT(*)
FROM V$LOG;

-- ============================================================
-- SECTION 17: DATABASE REDO LOG CONFIGURATION
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 17. DATABASE REDO LOG CONFIGURATION
PROMPT ==========================================================

SELECT
    GROUP#,
    THREAD#,
    ROUND(BYTES / 1024 / 1024, 2) AS SIZE_MB,
    MEMBERS,
    STATUS,
    ARCHIVED
FROM V$LOG
ORDER BY THREAD#, GROUP#;

-- ============================================================
-- SECTION 18: DATABASE ARCHIVE CONFIGURATION
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 18. DATABASE ARCHIVE CONFIGURATION
PROMPT ==========================================================

SELECT
    LOG_MODE,
    FORCE_LOGGING,
    SUPPLEMENTAL_LOG_DATA_MIN,
    SUPPLEMENTAL_LOG_DATA_PK,
    SUPPLEMENTAL_LOG_DATA_UI
FROM V$DATABASE;

-- ============================================================
-- SECTION 19: DATABASE CHARACTER SET
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 19. DATABASE CHARACTER SET
PROMPT ==========================================================

SELECT
    PARAMETER,
    VALUE
FROM NLS_DATABASE_PARAMETERS
WHERE PARAMETER IN (
    'NLS_CHARACTERSET',
    'NLS_NCHAR_CHARACTERSET',
    'NLS_LENGTH_SEMANTICS'
)
ORDER BY PARAMETER;

-- ============================================================
-- SECTION 20: DATABASE PERFORMANCE COLLECTION SUMMARY
-- ============================================================

PROMPT
PROMPT ==========================================================
PROMPT 20. DATABASE PERFORMANCE COLLECTION SUMMARY
PROMPT ==========================================================

SELECT
    SYSDATE AS COLLECTION_TIMESTAMP,
    SYS_CONTEXT('USERENV', 'DB_NAME') AS DATABASE_NAME,
    SYS_CONTEXT('USERENV', 'INSTANCE_NAME') AS INSTANCE_NAME,
    SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') AS CURRENT_SCHEMA
FROM DUAL;

PROMPT
PROMPT ==========================================================
PROMPT SOURCE DATABASE METRICS COLLECTION COMPLETED
PROMPT ==========================================================

-- ============================================================
-- END OF SCRIPT
-- ============================================================
