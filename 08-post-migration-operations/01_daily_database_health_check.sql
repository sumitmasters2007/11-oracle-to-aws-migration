-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 01_daily_database_health_check.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/08-post-migration-operations/01_daily_database_health_check.sql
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
SET SERVEROUTPUT ON
SET NUMWIDTH 15
SET LONG 10000

DEFINE SCHEMA_NAME = PORTAL

SPOOL 01_daily_database_health_check.log

PROMPT
PROMPT ================================================================
PROMPT 01. DATABASE IDENTITY AND AVAILABILITY
PROMPT ================================================================

SELECT
    NAME,
    DBID,
    OPEN_MODE,
    DATABASE_ROLE,
    LOG_MODE,
    FORCE_LOGGING,
    CDB
FROM V$DATABASE;

PROMPT
PROMPT ================================================================
PROMPT 02. DATABASE INSTANCE STATUS
PROMPT ================================================================

SELECT
    INSTANCE_NAME,
    INSTANCE_NUMBER,
    HOST_NAME,
    VERSION,
    STATUS,
    DATABASE_STATUS,
    STARTUP_TIME
FROM V$INSTANCE;

PROMPT
PROMPT ================================================================
PROMPT 03. DATABASE UPTIME
PROMPT ================================================================

SELECT
    INSTANCE_NAME,
    STARTUP_TIME,
    SYSDATE AS CURRENT_TIME,
    ROUND(SYSDATE - STARTUP_TIME, 2) AS UPTIME_DAYS
FROM V$INSTANCE;

PROMPT
PROMPT ================================================================
PROMPT 04. DATABASE STORAGE SUMMARY
PROMPT ================================================================

SELECT
    'DATAFILES' AS FILE_TYPE,
    COUNT(*) AS FILE_COUNT,
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2) AS SIZE_GB
FROM DBA_DATA_FILES

UNION ALL

SELECT
    'TEMPFILES',
    COUNT(*),
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2)
FROM DBA_TEMP_FILES;

PROMPT
PROMPT ================================================================
PROMPT 05. PERMANENT TABLESPACE USAGE
PROMPT ================================================================

SELECT
    D.TABLESPACE_NAME,
    ROUND(D.TOTAL_MB, 2) AS TOTAL_MB,
    ROUND(NVL(F.FREE_MB, 0), 2) AS FREE_MB,
    ROUND(D.TOTAL_MB - NVL(F.FREE_MB, 0), 2) AS USED_MB,
    ROUND(
        (D.TOTAL_MB - NVL(F.FREE_MB, 0))
        / NULLIF(D.TOTAL_MB, 0) * 100,
        2
    ) AS USED_PCT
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
ORDER BY USED_PCT DESC;

PROMPT
PROMPT ================================================================
PROMPT 06. TEMP TABLESPACE CAPACITY
PROMPT ================================================================

SELECT
    TABLESPACE_NAME,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS TOTAL_TEMP_MB
FROM DBA_TEMP_FILES
GROUP BY TABLESPACE_NAME
ORDER BY TABLESPACE_NAME;

PROMPT
PROMPT ================================================================
PROMPT 06A. CURRENT TEMP TABLESPACE USAGE
PROMPT ================================================================

SELECT
    U.TABLESPACE,
    ROUND(SUM(U.BLOCKS * T.BLOCK_SIZE) / 1024 / 1024, 2)
        AS USED_TEMP_MB
FROM V$TEMPSEG_USAGE U
JOIN DBA_TABLESPACES T
    ON T.TABLESPACE_NAME = U.TABLESPACE
GROUP BY U.TABLESPACE
ORDER BY USED_TEMP_MB DESC;

PROMPT
PROMPT ================================================================
PROMPT 07. APPLICATION SCHEMA ACCOUNT STATUS
PROMPT ================================================================

SELECT
    USERNAME,
    ACCOUNT_STATUS,
    CREATED,
    DEFAULT_TABLESPACE,
    TEMPORARY_TABLESPACE,
    PROFILE,
    EXPIRY_DATE,
    LOCK_DATE
FROM DBA_USERS
WHERE USERNAME = UPPER('&SCHEMA_NAME');

PROMPT
PROMPT ================================================================
PROMPT 08. SCHEMA OBJECT COUNTS
PROMPT ================================================================

SELECT
    OBJECT_TYPE,
    STATUS,
    COUNT(*) AS OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&SCHEMA_NAME')
GROUP BY OBJECT_TYPE, STATUS
ORDER BY OBJECT_TYPE, STATUS;

PROMPT
PROMPT ================================================================
PROMPT 09. INVALID OBJECTS
PROMPT ================================================================

SELECT
    OWNER,
    OBJECT_NAME,
    OBJECT_TYPE,
    STATUS,
    LAST_DDL_TIME
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&SCHEMA_NAME')
  AND STATUS = 'INVALID'
ORDER BY OBJECT_TYPE, OBJECT_NAME;

PROMPT
PROMPT ================================================================
PROMPT 10. DISABLED OR UNVALIDATED CONSTRAINTS
PROMPT ================================================================

SELECT
    OWNER,
    TABLE_NAME,
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE,
    STATUS,
    VALIDATED
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&SCHEMA_NAME')
  AND (STATUS <> 'ENABLED' OR VALIDATED <> 'VALIDATED')
ORDER BY TABLE_NAME, CONSTRAINT_NAME;

PROMPT
PROMPT ================================================================
PROMPT 11. UNUSABLE INDEXES
PROMPT ================================================================

SELECT
    OWNER,
    INDEX_NAME,
    TABLE_NAME,
    INDEX_TYPE,
    STATUS,
    TABLESPACE_NAME
FROM DBA_INDEXES
WHERE OWNER = UPPER('&SCHEMA_NAME')
  AND STATUS = 'UNUSABLE'
ORDER BY TABLE_NAME, INDEX_NAME;

PROMPT
PROMPT ================================================================
PROMPT 11A. UNUSABLE INDEX PARTITIONS
PROMPT ================================================================

SELECT
    INDEX_OWNER,
    INDEX_NAME,
    PARTITION_NAME,
    STATUS
FROM DBA_IND_PARTITIONS
WHERE INDEX_OWNER = UPPER('&SCHEMA_NAME')
  AND STATUS = 'UNUSABLE'
ORDER BY INDEX_NAME, PARTITION_NAME;

PROMPT
PROMPT ================================================================
PROMPT 11B. UNUSABLE INDEX SUBPARTITIONS
PROMPT ================================================================

SELECT
    INDEX_OWNER,
    INDEX_NAME,
    SUBPARTITION_NAME,
    STATUS
FROM DBA_IND_SUBPARTITIONS
WHERE INDEX_OWNER = UPPER('&SCHEMA_NAME')
  AND STATUS = 'UNUSABLE'
ORDER BY INDEX_NAME, SUBPARTITION_NAME;

PROMPT
PROMPT ================================================================
PROMPT 12. ACTIVE SESSION SUMMARY
PROMPT ================================================================

SELECT
    USERNAME,
    STATUS,
    COUNT(*) AS SESSION_COUNT
FROM V$SESSION
WHERE USERNAME IS NOT NULL
GROUP BY USERNAME, STATUS
ORDER BY SESSION_COUNT DESC;

PROMPT
PROMPT ================================================================
PROMPT 13. APPLICATION SCHEMA SESSIONS
PROMPT ================================================================

SELECT
    SID,
    SERIAL#,
    USERNAME,
    STATUS,
    MACHINE,
    PROGRAM,
    MODULE,
    LOGON_TIME,
    SQL_ID,
    EVENT
FROM V$SESSION
WHERE USERNAME = UPPER('&SCHEMA_NAME')
ORDER BY LOGON_TIME;

PROMPT
PROMPT ================================================================
PROMPT 14. BLOCKING SESSION ANALYSIS
PROMPT ================================================================

SELECT
    SID,
    SERIAL#,
    USERNAME,
    BLOCKING_SESSION_STATUS,
    BLOCKING_INSTANCE,
    BLOCKING_SESSION,
    EVENT,
    SECONDS_IN_WAIT
FROM V$SESSION
WHERE BLOCKING_SESSION IS NOT NULL
ORDER BY SECONDS_IN_WAIT DESC;

PROMPT
PROMPT ================================================================
PROMPT 15. LONG-RUNNING ACTIVE SESSIONS
PROMPT ================================================================

SELECT
    SID,
    SERIAL#,
    USERNAME,
    SQL_ID,
    STATUS,
    MODULE,
    MACHINE,
    EVENT,
    LAST_CALL_ET AS ELAPSED_SECONDS
FROM V$SESSION
WHERE STATUS = 'ACTIVE'
  AND USERNAME IS NOT NULL
  AND LAST_CALL_ET > 300
ORDER BY LAST_CALL_ET DESC;

PROMPT
PROMPT ================================================================
PROMPT 16. TOP NON-IDLE WAIT EVENTS
PROMPT ================================================================

SELECT *
FROM
(
    SELECT
        EVENT,
        WAIT_CLASS,
        TOTAL_WAITS,
        ROUND(TIME_WAITED_MICRO / 1000000, 2) AS WAITED_SECONDS,
        AVERAGE_WAIT
    FROM V$SYSTEM_EVENT
    WHERE WAIT_CLASS <> 'Idle'
    ORDER BY TIME_WAITED_MICRO DESC
)
WHERE ROWNUM <= 20;

PROMPT
PROMPT ================================================================
PROMPT 17. SGA MEMORY SUMMARY
PROMPT ================================================================

SELECT
    NAME,
    ROUND(VALUE / 1024 / 1024, 2) AS VALUE_MB
FROM V$SGA
ORDER BY NAME;

PROMPT
PROMPT ================================================================
PROMPT 18. PGA MEMORY SUMMARY
PROMPT ================================================================

SELECT
    NAME,
    VALUE,
    UNIT
FROM V$PGASTAT
ORDER BY NAME;

PROMPT
PROMPT ================================================================
PROMPT 19. SCHEDULER JOB STATUS
PROMPT ================================================================

SELECT
    OWNER,
    JOB_NAME,
    ENABLED,
    STATE,
    LAST_START_DATE,
    NEXT_RUN_DATE,
    FAILURE_COUNT,
    RUN_COUNT
FROM DBA_SCHEDULER_JOBS
WHERE OWNER = UPPER('&SCHEMA_NAME')
ORDER BY JOB_NAME;

PROMPT
PROMPT ================================================================
PROMPT 20. SCHEDULER JOB FAILURES - LAST 24 HOURS
PROMPT ================================================================

SELECT
    OWNER,
    JOB_NAME,
    STATUS,
    ERROR#,
    ACTUAL_START_DATE,
    RUN_DURATION,
    ADDITIONAL_INFO
FROM DBA_SCHEDULER_JOB_RUN_DETAILS
WHERE OWNER = UPPER('&SCHEMA_NAME')
  AND LOG_DATE >= SYSTIMESTAMP - INTERVAL '1' DAY
  AND STATUS NOT IN ('SUCCEEDED', 'RUNNING')
ORDER BY LOG_DATE DESC;

PROMPT
PROMPT ================================================================
PROMPT 21. RECENT RMAN BACKUP HISTORY
PROMPT ================================================================

SELECT
    SESSION_KEY,
    INPUT_TYPE,
    STATUS,
    START_TIME,
    END_TIME,
    ELAPSED_SECONDS,
    OUTPUT_BYTES_DISPLAY
FROM V$RMAN_BACKUP_JOB_DETAILS
WHERE START_TIME >= SYSDATE - 7
ORDER BY START_TIME DESC;

PROMPT
PROMPT ================================================================
PROMPT 22. FAST RECOVERY AREA USAGE
PROMPT ================================================================

SELECT
    NAME,
    SPACE_LIMIT,
    SPACE_USED,
    SPACE_RECLAIMABLE,
    NUMBER_OF_FILES,
    ROUND(
        SPACE_USED / NULLIF(SPACE_LIMIT, 0) * 100,
        2
    ) AS USED_PERCENT
FROM V$RECOVERY_FILE_DEST;

PROMPT
PROMPT ================================================================
PROMPT 23. ARCHIVE DESTINATION STATUS
PROMPT ================================================================

SELECT
    DEST_ID,
    STATUS,
    TARGET,
    DESTINATION,
    ERROR
FROM V$ARCHIVE_DEST
WHERE STATUS NOT IN ('INACTIVE', 'DEFERRED')
ORDER BY DEST_ID;

PROMPT
PROMPT ================================================================
PROMPT 24. RECENT ARCHIVE LOG ACTIVITY
PROMPT ================================================================

SELECT
    THREAD#,
    DEST_ID,
    COUNT(*) AS ARCHIVE_LOG_COUNT,
    MAX(FIRST_TIME) AS LATEST_ARCHIVE_TIME
FROM V$ARCHIVED_LOG
WHERE FIRST_TIME >= SYSDATE - 1
  AND DELETED = 'NO'
GROUP BY THREAD#, DEST_ID
ORDER BY THREAD#, DEST_ID;

PROMPT
PROMPT ================================================================
PROMPT 25. REDO LOG STATUS
PROMPT ================================================================

SELECT
    GROUP#,
    THREAD#,
    SEQUENCE#,
    ROUND(BYTES / 1024 / 1024, 2) AS SIZE_MB,
    MEMBERS,
    ARCHIVED,
    STATUS
FROM V$LOG
ORDER BY THREAD#, GROUP#;

PROMPT
PROMPT ================================================================
PROMPT 26. DATABASE SERVICE STATUS
PROMPT ================================================================

SELECT
    NAME,
    NETWORK_NAME,
    CREATION_DATE
FROM V$SERVICES
ORDER BY NAME;

PROMPT
PROMPT ================================================================
PROMPT 27. TABLE STATISTICS FRESHNESS
PROMPT ================================================================

SELECT
    OWNER,
    TABLE_NAME,
    NUM_ROWS,
    LAST_ANALYZED,
    STALE_STATS,
    GLOBAL_STATS
FROM DBA_TAB_STATISTICS
WHERE OWNER = UPPER('&SCHEMA_NAME')
  AND OBJECT_TYPE = 'TABLE'
ORDER BY LAST_ANALYZED NULLS FIRST, TABLE_NAME;

PROMPT
PROMPT ================================================================
PROMPT 28. STALE OR MISSING TABLE STATISTICS
PROMPT ================================================================

SELECT
    OWNER,
    TABLE_NAME,
    NUM_ROWS,
    LAST_ANALYZED,
    STALE_STATS
FROM DBA_TAB_STATISTICS
WHERE OWNER = UPPER('&SCHEMA_NAME')
  AND OBJECT_TYPE = 'TABLE'
  AND (STALE_STATS = 'YES' OR LAST_ANALYZED IS NULL)
ORDER BY TABLE_NAME;

PROMPT
PROMPT ================================================================
PROMPT 29. TOP TABLES BY ESTIMATED ROW COUNT
PROMPT ================================================================

SELECT *
FROM
(
    SELECT
        OWNER,
        TABLE_NAME,
        NUM_ROWS,
        BLOCKS,
        AVG_ROW_LEN,
        LAST_ANALYZED
    FROM DBA_TABLES
    WHERE OWNER = UPPER('&SCHEMA_NAME')
    ORDER BY NUM_ROWS DESC NULLS LAST
)
WHERE ROWNUM <= 20;

PROMPT
PROMPT ================================================================
PROMPT 30. TOP SCHEMA SEGMENTS BY SIZE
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
    WHERE OWNER = UPPER('&SCHEMA_NAME')
    ORDER BY BYTES DESC
)
WHERE ROWNUM <= 20;

PROMPT
PROMPT ================================================================
PROMPT 31. IMPORTANT DATABASE PARAMETERS
PROMPT ================================================================

SELECT
    NAME,
    VALUE,
    ISDEFAULT,
    ISMODIFIED
FROM V$PARAMETER
WHERE NAME IN
(
    'compatible',
    'db_block_size',
    'processes',
    'sessions',
    'open_cursors',
    'job_queue_processes',
    'undo_tablespace',
    'sga_target',
    'sga_max_size',
    'pga_aggregate_target',
    'memory_target',
    'optimizer_mode',
    'statistics_level',
    'audit_trail'
)
ORDER BY NAME;

PROMPT
PROMPT ================================================================
PROMPT 32. RECENT DATABASE ALERT LOG ERRORS
PROMPT ================================================================

SELECT
    ORIGINATING_TIMESTAMP,
    MESSAGE_TYPE,
    MESSAGE_LEVEL,
    MESSAGE_TEXT
FROM V$DIAG_ALERT_EXT
WHERE ORIGINATING_TIMESTAMP >= SYSTIMESTAMP - INTERVAL '1' DAY
  AND MESSAGE_TYPE IN (2, 3)
ORDER BY ORIGINATING_TIMESTAMP DESC;

PROMPT
PROMPT ================================================================
PROMPT 33. DAILY HEALTH REVIEW SUMMARY
PROMPT ================================================================

PROMPT Review the following manually:
PROMPT 1. Database must be OPEN and available.
PROMPT 2. Application schema must be in the expected account status.
PROMPT 3. No unexpected invalid schema objects.
PROMPT 4. No unexpected disabled or unvalidated constraints.
PROMPT 5. No unusable indexes or index partitions.
PROMPT 6. No unresolved blocking sessions.
PROMPT 7. Tablespace and TEMP usage must be within approved thresholds.
PROMPT 8. Scheduler jobs must complete successfully.
PROMPT 9. Backup and recovery arrangements must be verified.
PROMPT 10. Archive destinations must not report unexpected errors.
PROMPT 11. Application connectivity must be operational.
PROMPT 12. Application performance must meet approved service levels.

PROMPT
PROMPT ================================================================
PROMPT DAILY DATABASE HEALTH CHECK COMPLETED
PROMPT ================================================================

SPOOL OFF

UNDEFINE SCHEMA_NAME

/*
================================================================================
OPERATIONAL NOTES

1. V$SYSTEM_EVENT values are cumulative since instance startup. Compare
   periodic snapshots to identify changes in wait behavior.

2. DBA_TABLES.NUM_ROWS and DBA_TAB_STATISTICS.NUM_ROWS are optimizer
   statistics estimates, not exact live row counts.

3. AWS-managed automated backups may not appear in
   V$RMAN_BACKUP_JOB_DETAILS. Validate RDS backup status separately.

4. V$DIAG_ALERT_EXT access depends on deployment and privileges.

5. On AWS RDS, some DBA_ and V$ views may be restricted.

6. For Oracle RAC, consider GV$ views for instance-wide monitoring.

7. A missing FRA configuration or archive destination may be expected
   depending on the database deployment.

8. Review the output manually. This script does not automatically
   declare the database healthy or unhealthy.

================================================================================
*/
