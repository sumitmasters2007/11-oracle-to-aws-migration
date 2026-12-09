-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 04_oracle_performance_baseline_all.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/03-performance-baseline/04_oracle_performance_baseline_all.sql
-- Purpose      : Consolidated Oracle Database Performance Baseline Collection
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Consolidates source database metrics, configuration, SQL workload,
-- wait events, I/O, CPU, memory, sessions, tablespace usage, throughput,
-- execution plans, resource utilization, undo/redo, TEMP, indexes,
-- segment inventory, and performance collection information.

-- Important    :
-- 1. Statistics are generally cumulative since instance startup or
--    cursor loading. Capture repeated snapshots for trend analysis.
-- 2. AWR / DBA_HIST views are intentionally excluded from this
--    default script because Diagnostics Pack licensing may apply.
-- ============================================================

SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 500
SET LINESIZE 250
SET TRIMSPOOL ON
SET TAB OFF
SET NUMWIDTH 18
SET LONG 2000
SET LONGCHUNKSIZE 2000

COLUMN NAME FORMAT A35
COLUMN VALUE FORMAT A45
COLUMN DISPLAY_VALUE FORMAT A45
COLUMN SQL_ID FORMAT A13
COLUMN SQL_TEXT FORMAT A90 WORD_WRAPPED
COLUMN EVENT FORMAT A45
COLUMN WAIT_CLASS FORMAT A20
COLUMN TABLESPACE_NAME FORMAT A25
COLUMN FILE_NAME FORMAT A70
COLUMN SEGMENT_NAME FORMAT A35
COLUMN OWNER FORMAT A20
COLUMN OBJECT_NAME FORMAT A35
COLUMN HOST_NAME FORMAT A35
COLUMN INSTANCE_NAME FORMAT A20
COLUMN COLLECTION_TIMESTAMP FORMAT A35

PROMPT
PROMPT ============================================================================
PROMPT ORACLE 19C - CONSOLIDATED PERFORMANCE BASELINE
PROMPT ============================================================================

PROMPT
PROMPT 01. SOURCE DATABASE METRICS
PROMPT ============================================================================

SELECT
    NAME,
    DBID,
    DB_UNIQUE_NAME,
    DATABASE_ROLE,
    OPEN_MODE,
    LOG_MODE,
    FORCE_LOGGING,
    FLASHBACK_ON,
    PLATFORM_NAME,
    CDB
FROM V$DATABASE;

SELECT
    INSTANCE_NUMBER,
    INSTANCE_NAME,
    HOST_NAME,
    VERSION,
    STATUS,
    DATABASE_STATUS,
    STARTUP_TIME,
    PARALLEL,
    THREAD#
FROM V$INSTANCE;

SELECT
    BANNER
FROM V$VERSION;

PROMPT
PROMPT 02. DATABASE CONFIGURATION BASELINE
PROMPT ============================================================================

SELECT
    NAME,
    DISPLAY_VALUE,
    ISDEFAULT,
    ISSYS_MODIFIABLE,
    ISMODIFIED
FROM V$SYSTEM_PARAMETER
WHERE NAME IN (
    'compatible',
    'db_name',
    'db_unique_name',
    'db_block_size',
    'db_files',
    'processes',
    'sessions',
    'transactions',
    'open_cursors',
    'cursor_sharing',
    'optimizer_mode',
    'optimizer_features_enable',
    'statistics_level',
    'cluster_database',
    'thread',
    'undo_management',
    'undo_tablespace',
    'undo_retention',
    'job_queue_processes',
    'resource_manager_plan',
    'audit_trail',
    'parallel_degree_policy',
    'parallel_max_servers',
    'parallel_servers_target'
)
ORDER BY NAME;

SELECT
    PROPERTY_NAME,
    PROPERTY_VALUE,
    DESCRIPTION
FROM DATABASE_PROPERTIES
WHERE PROPERTY_NAME IN (
    'NLS_CHARACTERSET',
    'NLS_NCHAR_CHARACTERSET',
    'NLS_LENGTH_SEMANTICS',
    'DEFAULT_TBS_TYPE',
    'DEFAULT_TEMP_TABLESPACE',
    'DEFAULT_PERMANENT_TABLESPACE',
    'LOCAL_UNDO_ENABLED',
    'DST_PRIMARY_TT_VERSION',
    'DST_SECONDARY_TT_VERSION'
)
ORDER BY PROPERTY_NAME;

PROMPT
PROMPT 03. TOP SQL BY ELAPSED TIME
PROMPT ============================================================================

SELECT *
FROM (
    SELECT
        SQL_ID,
        PLAN_HASH_VALUE,
        EXECUTIONS,
        ROUND(ELAPSED_TIME / 1000000, 2) ELAPSED_SEC,
        ROUND(CPU_TIME / 1000000, 2) CPU_SEC,
        ROUND(
            ELAPSED_TIME / NULLIF(EXECUTIONS, 0) / 1000000,
            4
        ) AVG_ELAPSED_SEC,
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
PROMPT TOP SQL BY CPU TIME
PROMPT ============================================================================

SELECT *
FROM (
    SELECT
        SQL_ID,
        PLAN_HASH_VALUE,
        EXECUTIONS,
        ROUND(CPU_TIME / 1000000, 2) CPU_SEC,
        ROUND(ELAPSED_TIME / 1000000, 2) ELAPSED_SEC,
        BUFFER_GETS,
        DISK_READS,
        SQL_TEXT
    FROM V$SQLSTATS
    WHERE EXECUTIONS > 0
    ORDER BY CPU_TIME DESC
)
WHERE ROWNUM <= 20;

PROMPT
PROMPT TOP SQL BY BUFFER GETS
PROMPT ============================================================================

SELECT *
FROM (
    SELECT
        SQL_ID,
        EXECUTIONS,
        BUFFER_GETS,
        ROUND(
            BUFFER_GETS / NULLIF(EXECUTIONS, 0),
            2
        ) AVG_BUFFER_GETS,
        DISK_READS,
        ROUND(ELAPSED_TIME / 1000000, 2) ELAPSED_SEC,
        SQL_TEXT
    FROM V$SQLSTATS
    WHERE EXECUTIONS > 0
    ORDER BY BUFFER_GETS DESC
)
WHERE ROWNUM <= 20;

PROMPT
PROMPT TOP SQL BY PHYSICAL READS
PROMPT ============================================================================

SELECT *
FROM (
    SELECT
        SQL_ID,
        EXECUTIONS,
        DISK_READS,
        BUFFER_GETS,
        ROUND(ELAPSED_TIME / 1000000, 2) ELAPSED_SEC,
        SQL_TEXT
    FROM V$SQLSTATS
    WHERE EXECUTIONS > 0
    ORDER BY DISK_READS DESC
)
WHERE ROWNUM <= 20;

PROMPT
PROMPT 04. DATABASE WAIT EVENT ANALYSIS
PROMPT ============================================================================

SELECT *
FROM (
    SELECT
        EVENT,
        WAIT_CLASS,
        TOTAL_WAITS,
        ROUND(TIME_WAITED_MICRO / 1000000, 2) WAIT_SEC,
        ROUND(
            TIME_WAITED_MICRO / NULLIF(TOTAL_WAITS, 0) / 1000,
            3
        ) AVG_WAIT_MS
    FROM V$SYSTEM_EVENT
    WHERE WAIT_CLASS <> 'Idle'
    ORDER BY TIME_WAITED_MICRO DESC
)
WHERE ROWNUM <= 30;

PROMPT
PROMPT WAIT CLASS SUMMARY
PROMPT ============================================================================

SELECT
    WAIT_CLASS,
    TOTAL_WAITS,
    ROUND(TIME_WAITED / 100, 2) WAIT_SEC
FROM V$SYSTEM_WAIT_CLASS
WHERE WAIT_CLASS <> 'Idle'
ORDER BY TIME_WAITED DESC;

PROMPT
PROMPT 05. I/O PERFORMANCE BASELINE
PROMPT ============================================================================

SELECT
    DF.FILE_ID,
    DF.TABLESPACE_NAME,
    DF.FILE_NAME,
    ROUND(DF.BYTES / 1024 / 1024, 2) SIZE_MB,
    FS.PHYRDS,
    FS.PHYWRTS,
    FS.READTIM,
    FS.WRITETIM,
    FS.PHYBLKRD,
    FS.PHYBLKWRT
FROM DBA_DATA_FILES DF
LEFT JOIN V$FILESTAT FS
    ON DF.FILE_ID = FS.FILE#
ORDER BY DF.TABLESPACE_NAME, DF.FILE_ID;

PROMPT
PROMPT DATAFILE I/O SUMMARY
PROMPT ============================================================================

SELECT
    SUM(PHYRDS) PHYSICAL_READS,
    SUM(PHYWRTS) PHYSICAL_WRITES,
    SUM(READTIM) READ_TIME,
    SUM(WRITETIM) WRITE_TIME
FROM V$FILESTAT;

PROMPT
PROMPT 06. CPU AND MEMORY BASELINE
PROMPT ============================================================================

SELECT
    STAT_NAME,
    VALUE
FROM V$OSSTAT
WHERE STAT_NAME IN (
    'NUM_CPUS',
    'NUM_CPU_CORES',
    'NUM_CPU_SOCKETS',
    'BUSY_TIME',
    'IDLE_TIME',
    'LOAD'
)
ORDER BY STAT_NAME;

SELECT
    COMPONENT,
    ROUND(CURRENT_SIZE / 1024 / 1024, 2) CURRENT_MB,
    ROUND(MIN_SIZE / 1024 / 1024, 2) MIN_MB,
    ROUND(MAX_SIZE / 1024 / 1024, 2) MAX_MB,
    OPER_COUNT
FROM V$SGA_DYNAMIC_COMPONENTS
ORDER BY CURRENT_SIZE DESC;

SELECT
    NAME,
    ROUND(VALUE / 1024 / 1024, 2) VALUE_MB,
    UNIT
FROM V$PGASTAT
WHERE NAME IN (
    'aggregate PGA target parameter',
    'total PGA allocated',
    'maximum PGA allocated',
    'total PGA inuse',
    'over allocation count'
)
ORDER BY NAME;

PROMPT
PROMPT 07. SESSION LOAD BASELINE
PROMPT ============================================================================

SELECT
    STATUS,
    TYPE,
    COUNT(*) SESSION_COUNT
FROM V$SESSION
GROUP BY STATUS, TYPE
ORDER BY STATUS, TYPE;

SELECT
    USERNAME,
    STATUS,
    COUNT(*) SESSION_COUNT
FROM V$SESSION
WHERE USERNAME IS NOT NULL
GROUP BY USERNAME, STATUS
ORDER BY SESSION_COUNT DESC;

SELECT
    SID,
    SERIAL#,
    USERNAME,
    STATUS,
    MACHINE,
    PROGRAM,
    MODULE,
    SQL_ID,
    EVENT,
    WAIT_CLASS,
    LOGON_TIME
FROM V$SESSION
WHERE TYPE = 'USER'
ORDER BY LOGON_TIME;

PROMPT
PROMPT 08. TABLESPACE CAPACITY AND GROWTH BASELINE
PROMPT ============================================================================

SELECT
    DF.TABLESPACE_NAME,
    ROUND(SUM(DF.BYTES) / 1024 / 1024, 2) ALLOCATED_MB,
    ROUND(
        SUM(NVL(FS.FREE_BYTES, 0)) / 1024 / 1024,
        2
    ) FREE_MB,
    ROUND(
        (SUM(DF.BYTES) - SUM(NVL(FS.FREE_BYTES, 0)))
        / 1024 / 1024,
        2
    ) USED_MB,
    ROUND(
        100 * (SUM(DF.BYTES) - SUM(NVL(FS.FREE_BYTES, 0)))
        / NULLIF(SUM(DF.BYTES), 0),
        2
    ) USED_PCT
FROM DBA_DATA_FILES DF
LEFT JOIN (
    SELECT
        TABLESPACE_NAME,
        SUM(BYTES) FREE_BYTES
    FROM DBA_FREE_SPACE
    GROUP BY TABLESPACE_NAME
) FS
    ON DF.TABLESPACE_NAME = FS.TABLESPACE_NAME
GROUP BY DF.TABLESPACE_NAME
ORDER BY USED_PCT DESC;

PROMPT
PROMPT DATAFILE AUTOEXTEND CONFIGURATION
PROMPT ============================================================================

SELECT
    TABLESPACE_NAME,
    FILE_NAME,
    ROUND(BYTES / 1024 / 1024, 2) SIZE_MB,
    AUTOEXTENSIBLE,
    ROUND(MAXBYTES / 1024 / 1024, 2) MAX_SIZE_MB,
    INCREMENT_BY
FROM DBA_DATA_FILES
ORDER BY TABLESPACE_NAME, FILE_ID;

PROMPT
PROMPT 09. DATABASE THROUGHPUT AND SYSTEM STATISTICS
PROMPT ============================================================================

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
    'session logical reads',
    'physical reads',
    'physical writes',
    'redo size',
    'redo entries',
    'sorts (memory)',
    'sorts (disk)',
    'table scans (long tables)',
    'table scans (short tables)'
)
ORDER BY NAME;

PROMPT
PROMPT 10. AWR BASELINE STATUS
PROMPT ============================================================================

PROMPT AWR report generation is not executed by this script.
PROMPT Check Oracle Diagnostics Pack licensing and privileges
PROMPT before using DBMS_WORKLOAD_REPOSITORY or DBA_HIST views.
PROMPT Use V$ performance views for the default baseline.

PROMPT
PROMPT 11. SQL EXECUTION PLAN BASELINE
PROMPT ============================================================================

SELECT *
FROM (
    SELECT
        SQL_ID,
        PLAN_HASH_VALUE,
        ID,
        PARENT_ID,
        OPERATION,
        OPTIONS,
        OBJECT_OWNER,
        OBJECT_NAME,
        COST,
        CARDINALITY,
        BYTES
    FROM V$SQL_PLAN
    WHERE SQL_ID IN (
        SELECT SQL_ID
        FROM (
            SELECT SQL_ID
            FROM V$SQLSTATS
            WHERE EXECUTIONS > 0
            ORDER BY ELAPSED_TIME DESC
        )
        WHERE ROWNUM <= 10
    )
    ORDER BY SQL_ID, PLAN_HASH_VALUE, ID
)
WHERE ROWNUM <= 500;

PROMPT
PROMPT 12. DATABASE RESOURCE UTILIZATION
PROMPT ============================================================================

SELECT
    RESOURCE_NAME,
    CURRENT_UTILIZATION,
    MAX_UTILIZATION,
    INITIAL_ALLOCATION,
    LIMIT_VALUE
FROM V$RESOURCE_LIMIT
ORDER BY RESOURCE_NAME;

PROMPT
PROMPT 13. UNDO AND REDO BASELINE
PROMPT ============================================================================

SELECT
    TABLESPACE_NAME,
    STATUS,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) SIZE_MB
FROM DBA_DATA_FILES
WHERE TABLESPACE_NAME IN (
    SELECT VALUE
    FROM V$PARAMETER
    WHERE NAME = 'undo_tablespace'
)
GROUP BY TABLESPACE_NAME, STATUS;

SELECT
    BEGIN_TIME,
    END_TIME,
    UNDOBLKS,
    TXNCOUNT,
    MAXQUERYLEN,
    MAXCONCURRENCY,
    SSOLDERRCNT,
    NOSPACEERRCNT
FROM V$UNDOSTAT
ORDER BY BEGIN_TIME DESC;

SELECT
    GROUP#,
    THREAD#,
    SEQUENCE#,
    ROUND(BYTES / 1024 / 1024, 2) SIZE_MB,
    MEMBERS,
    ARCHIVED,
    STATUS
FROM V$LOG
ORDER BY THREAD#, GROUP#;

SELECT
    NAME,
    VALUE
FROM V$SYSSTAT
WHERE NAME IN (
    'redo size',
    'redo entries',
    'redo writes',
    'redo blocks written',
    'redo buffer allocation retries'
)
ORDER BY NAME;

PROMPT
PROMPT 14. TEMP TABLESPACE BASELINE
PROMPT ============================================================================

SELECT
    TABLESPACE_NAME,
    FILE_NAME,
    ROUND(BYTES / 1024 / 1024, 2) SIZE_MB,
    AUTOEXTENSIBLE,
    ROUND(MAXBYTES / 1024 / 1024, 2) MAX_SIZE_MB
FROM DBA_TEMP_FILES
ORDER BY TABLESPACE_NAME, FILE_ID;

SELECT
    TABLESPACE_NAME,
    ROUND(SUM(BYTES_USED) / 1024 / 1024, 2) USED_MB,
    ROUND(SUM(BYTES_FREE) / 1024 / 1024, 2) FREE_MB
FROM V$TEMP_SPACE_HEADER
GROUP BY TABLESPACE_NAME
ORDER BY TABLESPACE_NAME;

SELECT
    USERNAME,
    TABLESPACE,
    SEGTYPE,
    SQL_ID,
    COUNT(*) EXTENT_COUNT,
    ROUND(SUM(BLOCKS) * (
        SELECT VALUE
        FROM V$PARAMETER
        WHERE NAME = 'db_block_size'
    ) / 1024 / 1024, 2) TEMP_MB
FROM V$TEMPSEG_USAGE
GROUP BY USERNAME, TABLESPACE, SEGTYPE, SQL_ID
ORDER BY TEMP_MB DESC;

PROMPT
PROMPT 15. SQL WORKLOAD ANALYSIS
PROMPT ============================================================================

SELECT
    PARSING_SCHEMA_NAME,
    COUNT(*) SQL_COUNT,
    SUM(EXECUTIONS) EXECUTIONS,
    ROUND(SUM(ELAPSED_TIME) / 1000000, 2) ELAPSED_SEC,
    ROUND(SUM(CPU_TIME) / 1000000, 2) CPU_SEC,
    SUM(BUFFER_GETS) BUFFER_GETS,
    SUM(DISK_READS) DISK_READS
FROM V$SQL
GROUP BY PARSING_SCHEMA_NAME
ORDER BY SUM(ELAPSED_TIME) DESC;

SELECT
    SQL_ID,
    PLAN_HASH_VALUE,
    EXECUTIONS,
    PARSE_CALLS,
    LOADS,
    INVALIDATIONS,
    VERSION_COUNT,
    ROUND(SHARABLE_MEM / 1024 / 1024, 2) SHARABLE_MEM_MB
FROM V$SQLSTATS
ORDER BY INVALIDATIONS DESC, VERSION_COUNT DESC
FETCH FIRST 30 ROWS ONLY;

PROMPT
PROMPT 16. INDEX PERFORMANCE AND USAGE
PROMPT ============================================================================

SELECT
    OWNER,
    INDEX_NAME,
    TABLE_NAME,
    INDEX_TYPE,
    UNIQUENESS,
    STATUS,
    TABLESPACE_NAME,
    DISTINCT_KEYS,
    LEAF_BLOCKS,
    CLUSTERING_FACTOR,
    NUM_ROWS,
    LAST_ANALYZED
FROM DBA_INDEXES
ORDER BY OWNER, TABLE_NAME, INDEX_NAME;

SELECT
    OWNER,
    INDEX_NAME,
    TABLE_NAME,
    MONITORING,
    USED,
    START_MONITORING,
    END_MONITORING
FROM DBA_OBJECT_USAGE
ORDER BY OWNER, INDEX_NAME;

PROMPT
PROMPT 17. SEGMENT SIZE AND GROWTH INVENTORY
PROMPT ============================================================================

SELECT *
FROM (
    SELECT
        OWNER,
        SEGMENT_NAME,
        PARTITION_NAME,
        SEGMENT_TYPE,
        TABLESPACE_NAME,
        ROUND(BYTES / 1024 / 1024, 2) SIZE_MB,
        BLOCKS,
        EXTENTS
    FROM DBA_SEGMENTS
    ORDER BY BYTES DESC
)
WHERE ROWNUM <= 100;

SELECT
    OWNER,
    SEGMENT_TYPE,
    COUNT(*) SEGMENT_COUNT,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) TOTAL_SIZE_MB
FROM DBA_SEGMENTS
GROUP BY OWNER, SEGMENT_TYPE
ORDER BY TOTAL_SIZE_MB DESC;

PROMPT
PROMPT 18. DATABASE WAIT STATISTICS
PROMPT ============================================================================

SELECT
    EVENT,
    TOTAL_WAITS,
    TOTAL_TIMEOUTS,
    TIME_WAITED_MICRO,
    AVERAGE_WAIT,
    MAX_WAIT
FROM V$SYSTEM_EVENT
WHERE WAIT_CLASS <> 'Idle'
ORDER BY TIME_WAITED_MICRO DESC
FETCH FIRST 50 ROWS ONLY;

SELECT
    NAME,
    BLOCK_GETS,
    CONSISTENT_GETS,
    GETS,
    MISSES,
    SLEEPS
FROM V$LATCH
ORDER BY SLEEPS DESC
FETCH FIRST 30 ROWS ONLY;

PROMPT
PROMPT 19. PERFORMANCE TREND COLLECTION DATA
PROMPT ============================================================================

PROMPT The following are current cumulative counters.
PROMPT Run this script at multiple intervals and retain each spool file.
PROMPT Compare counter deltas over equal measurement periods.
PROMPT Do not interpret cumulative totals as interval rates.

SELECT
    SYSTIMESTAMP COLLECTION_TIMESTAMP,
    NAME,
    VALUE
FROM V$SYSSTAT
WHERE NAME IN (
    'user commits',
    'user rollbacks',
    'execute count',
    'session logical reads',
    'physical reads',
    'physical writes',
    'redo size',
    'redo writes'
)
ORDER BY NAME;

SELECT
    METRIC_NAME,
    VALUE,
    METRIC_UNIT,
    BEGIN_TIME,
    END_TIME
FROM V$SYSMETRIC
WHERE GROUP_ID = 2
ORDER BY METRIC_NAME;

PROMPT
PROMPT 20. CONSOLIDATED PERFORMANCE SUMMARY
PROMPT ============================================================================

SELECT
    COUNT(*) SQL_STATEMENT_COUNT,
    SUM(EXECUTIONS) TOTAL_EXECUTIONS,
    ROUND(SUM(ELAPSED_TIME) / 1000000, 2) TOTAL_ELAPSED_SEC,
    ROUND(SUM(CPU_TIME) / 1000000, 2) TOTAL_CPU_SEC,
    SUM(BUFFER_GETS) TOTAL_BUFFER_GETS,
    SUM(DISK_READS) TOTAL_DISK_READS,
    SUM(ROWS_PROCESSED) TOTAL_ROWS_PROCESSED
FROM V$SQLSTATS
WHERE EXECUTIONS > 0;

SELECT
    COUNT(*) TOTAL_USER_SESSIONS,
    SUM(CASE WHEN STATUS = 'ACTIVE' THEN 1 ELSE 0 END)
        ACTIVE_SESSIONS,
    SUM(CASE WHEN STATUS = 'INACTIVE' THEN 1 ELSE 0 END)
        INACTIVE_SESSIONS
FROM V$SESSION
WHERE TYPE = 'USER';

SELECT
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2)
        TOTAL_DATAFILE_GB
FROM DBA_DATA_FILES;

SELECT
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2)
        TOTAL_TEMPFILE_GB
FROM DBA_TEMP_FILES;

PROMPT
PROMPT ============================================================================
PROMPT COLLECTION INFORMATION
PROMPT ============================================================================

SELECT
    SYSTIMESTAMP COLLECTION_TIMESTAMP,
    SYS_CONTEXT('USERENV', 'DB_NAME') DATABASE_NAME,
    SYS_CONTEXT('USERENV', 'INSTANCE_NAME') INSTANCE_NAME,
    SYS_CONTEXT('USERENV', 'CON_NAME') CONTAINER_NAME,
    SYS_CONTEXT('USERENV', 'SESSION_USER') EXECUTION_USER,
    SYS_CONTEXT('USERENV', 'SERVER_HOST') SERVER_HOST
FROM DUAL;

PROMPT
PROMPT ============================================================================
PROMPT ORACLE PERFORMANCE BASELINE COLLECTION COMPLETED
PROMPT ============================================================================
PROMPT Review the spool log for SQL errors and incomplete sections.
PROMPT ============================================================================
