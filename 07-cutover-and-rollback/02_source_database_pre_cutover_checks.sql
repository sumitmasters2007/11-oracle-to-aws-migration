
-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 02_source_database_pre_cutover_checks.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/07-cutover-and-rollback/02_source_database_pre_cutover_checks.sql

-- Purpose:
-- Consolidated post-migration validation covering
--   06. Index validation
--   07. Invalid object validation
--   08. LOB data validation
--   09. Data integrity validation
--   10. Database performance validation
--   11. Application connectivity validation
--   12. Tablespace capacity validation
--   13. User privilege validation
--   14. Database job validation
--   15. Post-migration reconciliation

-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

 IMPORTANT:
   - Read-only diagnostic script.
   - Does not terminate sessions or stop jobs.
   - Does not modify database parameters.
   - V$ and DBA_ view access is required.
   - Review production workload impact before execution.
============================================================


SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 500
SET LINESIZE 250
SET TRIMSPOOL ON
SET TAB OFF
SET SERVEROUTPUT ON
SET LONG 200000
SET TIMING ON

ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD HH24:MI:SS';

DEFINE SCHEMA_NAME = PORTAL

SPOOL 02_source_database_pre_cutover_checks.log

PROMPT
PROMPT ================================================================
PROMPT 1. DATABASE IDENTITY AND AVAILABILITY
PROMPT ================================================================

SELECT
    NAME,
    DBID,
    DATABASE_ROLE,
    OPEN_MODE,
    LOG_MODE,
    FORCE_LOGGING,
    FLASHBACK_ON,
    CDB
FROM V$DATABASE;

PROMPT
PROMPT ================================================================
PROMPT 2. INSTANCE STATUS AND UPTIME
PROMPT ================================================================

SELECT
    INSTANCE_NAME,
    HOST_NAME,
    VERSION,
    STATUS,
    DATABASE_STATUS,
    STARTUP_TIME,
    ROUND(SYSDATE - STARTUP_TIME, 2) AS UPTIME_DAYS
FROM V$INSTANCE;

PROMPT
PROMPT ================================================================
PROMPT 3. ARCHIVE LOGGING CONFIGURATION
PROMPT ================================================================

SELECT
    LOG_MODE,
    FORCE_LOGGING,
    FLASHBACK_ON
FROM V$DATABASE;

PROMPT Archive destinations:

SELECT
    DEST_ID,
    STATUS,
    BINDING,
    TARGET,
    DESTINATION,
    ERROR
FROM V$ARCHIVE_DEST
WHERE STATUS <> 'INACTIVE'
ORDER BY DEST_ID;

PROMPT
PROMPT ================================================================
PROMPT 4. ARCHIVE LOG GENERATION - LAST 24 HOURS
PROMPT ================================================================

SELECT
    THREAD#,
    COUNT(*) AS ARCHIVE_LOG_COUNT,
    MIN(FIRST_TIME) AS FIRST_ARCHIVE_TIME,
    MAX(FIRST_TIME) AS LAST_ARCHIVE_TIME,
    ROUND(SUM(BLOCKS * BLOCK_SIZE) / 1024 / 1024, 2) AS GENERATED_MB
FROM V$ARCHIVED_LOG
WHERE FIRST_TIME >= SYSDATE - 1
  AND ARCHIVED = 'YES'
GROUP BY THREAD#
ORDER BY THREAD#;

PROMPT Recent archive log details:

SELECT
    THREAD#,
    SEQUENCE#,
    FIRST_TIME,
    NEXT_TIME,
    ROUND(BLOCKS * BLOCK_SIZE / 1024 / 1024, 2) AS SIZE_MB
FROM (
    SELECT
        THREAD#,
        SEQUENCE#,
        FIRST_TIME,
        NEXT_TIME,
        BLOCKS,
        BLOCK_SIZE
    FROM V$ARCHIVED_LOG
    WHERE FIRST_TIME >= SYSDATE - 1
      AND ARCHIVED = 'YES'
    ORDER BY FIRST_TIME DESC
)
WHERE ROWNUM <= 50;

PROMPT
PROMPT ================================================================
PROMPT 5. ARCHIVE DESTINATION ERRORS
PROMPT ================================================================

SELECT
    DEST_ID,
    STATUS,
    ERROR,
    DESTINATION,
    FAILURE_COUNT,
    MAX_FAILURE
FROM V$ARCHIVE_DEST
WHERE STATUS <> 'INACTIVE'
  AND (ERROR IS NOT NULL OR FAILURE_COUNT > 0)
ORDER BY DEST_ID;

PROMPT
PROMPT ================================================================
PROMPT 6. ACTIVE APPLICATION SESSIONS
PROMPT ================================================================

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
    LOGON_TIME,
    LAST_CALL_ET
FROM V$SESSION
WHERE USERNAME = UPPER('&SCHEMA_NAME')
ORDER BY LAST_CALL_ET DESC;

PROMPT Active application sessions by module:

SELECT
    MODULE,
    PROGRAM,
    STATUS,
    COUNT(*) AS SESSION_COUNT
FROM V$SESSION
WHERE USERNAME = UPPER('&SCHEMA_NAME')
GROUP BY MODULE, PROGRAM, STATUS
ORDER BY SESSION_COUNT DESC;

PROMPT
PROMPT ================================================================
PROMPT 7. LONG-RUNNING TRANSACTIONS
PROMPT ================================================================

SELECT
    S.SID,
    S.SERIAL#,
    S.USERNAME,
    S.MACHINE,
    S.PROGRAM,
    S.SQL_ID,
    T.START_TIME,
    T.USED_UBLK,
    T.USED_UREC
FROM V$TRANSACTION T
JOIN V$SESSION S
    ON T.SES_ADDR = S.SADDR
WHERE S.USERNAME = UPPER('&SCHEMA_NAME')
ORDER BY T.START_TIME;

PROMPT
PROMPT ================================================================
PROMPT 8. BLOCKING SESSIONS
PROMPT ================================================================

SELECT
    SID,
    SERIAL#,
    USERNAME,
    BLOCKING_SESSION,
    BLOCKING_INSTANCE,
    EVENT,
    WAIT_CLASS,
    SECONDS_IN_WAIT,
    SQL_ID
FROM V$SESSION
WHERE BLOCKING_SESSION IS NOT NULL
ORDER BY SECONDS_IN_WAIT DESC;

PROMPT
PROMPT ================================================================
PROMPT 9. UNCOMMITTED TRANSACTION INVENTORY
PROMPT ================================================================

SELECT
    S.SID,
    S.SERIAL#,
    S.USERNAME,
    S.STATUS,
    S.MACHINE,
    S.PROGRAM,
    T.START_TIME,
    T.USED_UBLK,
    T.USED_UREC,
    S.SQL_ID
FROM V$TRANSACTION T
JOIN V$SESSION S
    ON T.SES_ADDR = S.SADDR
ORDER BY T.START_TIME;

PROMPT
PROMPT ================================================================
PROMPT 10. SCHEDULER JOB STATUS
PROMPT ================================================================

SELECT
    OWNER,
    JOB_NAME,
    ENABLED,
    STATE,
    LAST_START_DATE,
    NEXT_RUN_DATE,
    FAILURE_COUNT
FROM DBA_SCHEDULER_JOBS
WHERE OWNER = UPPER('&SCHEMA_NAME')
ORDER BY JOB_NAME;

PROMPT Scheduler failures in the last 7 days:

SELECT
    OWNER,
    JOB_NAME,
    STATUS,
    ACTUAL_START_DATE,
    RUN_DURATION,
    ERROR#,
    ADDITIONAL_INFO
FROM DBA_SCHEDULER_JOB_RUN_DETAILS
WHERE OWNER = UPPER('&SCHEMA_NAME')
  AND LOG_DATE >= SYSTIMESTAMP - INTERVAL '7' DAY
  AND STATUS = 'FAILED'
ORDER BY LOG_DATE DESC;

PROMPT
PROMPT ================================================================
PROMPT 11. LEGACY DBMS_JOB STATUS
PROMPT ================================================================

SELECT
    SCHEMA_USER,
    JOB,
    LAST_DATE,
    NEXT_DATE,
    BROKEN,
    FAILURES,
    INTERVAL,
    WHAT
FROM DBA_JOBS
WHERE SCHEMA_USER = UPPER('&SCHEMA_NAME')
ORDER BY JOB;

PROMPT
PROMPT ================================================================
PROMPT 12. RECENT RMAN BACKUP HISTORY
PROMPT ================================================================

SELECT
    SESSION_KEY,
    INPUT_TYPE,
    STATUS,
    START_TIME,
    END_TIME,
    ELAPSED_SECONDS,
    ROUND(OUTPUT_BYTES / 1024 / 1024, 2) AS OUTPUT_MB
FROM (
    SELECT
        SESSION_KEY,
        INPUT_TYPE,
        STATUS,
        START_TIME,
        END_TIME,
        ELAPSED_SECONDS,
        OUTPUT_BYTES
    FROM V$RMAN_BACKUP_JOB_DETAILS
    WHERE START_TIME >= SYSDATE - 14
    ORDER BY START_TIME DESC
)
WHERE ROWNUM <= 30;

PROMPT
PROMPT ================================================================
PROMPT 13. FAST RECOVERY AREA UTILIZATION
PROMPT ================================================================

SELECT
    NAME,
    SPACE_LIMIT / 1024 / 1024 AS SPACE_LIMIT_MB,
    SPACE_USED / 1024 / 1024 AS SPACE_USED_MB,
    SPACE_RECLAIMABLE / 1024 / 1024 AS RECLAIMABLE_MB,
    NUMBER_OF_FILES
FROM V$RECOVERY_FILE_DEST;

PROMPT
PROMPT ================================================================
PROMPT 14. DATAFILE AND TABLESPACE CAPACITY
PROMPT ================================================================

SELECT
    TABLESPACE_NAME,
    FILE_ID,
    FILE_NAME,
    ROUND(BYTES / 1024 / 1024, 2) AS CURRENT_SIZE_MB,
    AUTOEXTENSIBLE,
    ROUND(MAXBYTES / 1024 / 1024, 2) AS MAX_SIZE_MB
FROM DBA_DATA_FILES
ORDER BY TABLESPACE_NAME, FILE_ID;

PROMPT Tablespace utilization:

SELECT
    D.TABLESPACE_NAME,
    ROUND(D.TOTAL_MB, 2) AS TOTAL_MB,
    ROUND(NVL(F.FREE_MB, 0), 2) AS FREE_MB,
    ROUND(D.TOTAL_MB - NVL(F.FREE_MB, 0), 2) AS USED_MB,
    ROUND(
        (D.TOTAL_MB - NVL(F.FREE_MB, 0))
        / NULLIF(D.TOTAL_MB, 0) * 100,
        2
    ) AS USED_PERCENT
FROM (
    SELECT
        TABLESPACE_NAME,
        SUM(BYTES) / 1024 / 1024 AS TOTAL_MB
    FROM DBA_DATA_FILES
    GROUP BY TABLESPACE_NAME
) D
LEFT JOIN (
    SELECT
        TABLESPACE_NAME,
        SUM(BYTES) / 1024 / 1024 AS FREE_MB
    FROM DBA_FREE_SPACE
    GROUP BY TABLESPACE_NAME
) F
    ON D.TABLESPACE_NAME = F.TABLESPACE_NAME
ORDER BY USED_PERCENT DESC;

PROMPT
PROMPT ================================================================
PROMPT 15. DATABASE ALERT LOG ERRORS
PROMPT ================================================================

SELECT
    ORIGINATING_TIMESTAMP,
    MESSAGE_TYPE,
    MESSAGE_LEVEL,
    MESSAGE_TEXT
FROM V$DIAG_ALERT_EXT
WHERE ORIGINATING_TIMESTAMP >= SYSTIMESTAMP - INTERVAL '24' HOUR
  AND MESSAGE_TYPE IN (2, 3)
ORDER BY ORIGINATING_TIMESTAMP DESC
FETCH FIRST 100 ROWS ONLY;

PROMPT
PROMPT ================================================================
PROMPT 16. PRE-CUTOVER ISSUE SUMMARY
PROMPT ================================================================

SELECT
    'INVALID OBJECTS' AS CHECK_NAME,
    COUNT(*) AS ISSUE_COUNT
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&SCHEMA_NAME')
  AND STATUS = 'INVALID'

UNION ALL

SELECT
    'DISABLED OR UNVALIDATED CONSTRAINTS',
    COUNT(*)
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&SCHEMA_NAME')
  AND (STATUS <> 'ENABLED' OR VALIDATED <> 'VALIDATED')

UNION ALL

SELECT
    'UNUSABLE INDEXES',
    COUNT(*)
FROM DBA_INDEXES
WHERE OWNER = UPPER('&SCHEMA_NAME')
  AND STATUS = 'UNUSABLE'

UNION ALL

SELECT
    'FAILED SCHEDULER JOBS - LAST 7 DAYS',
    COUNT(*)
FROM DBA_SCHEDULER_JOB_RUN_DETAILS
WHERE OWNER = UPPER('&SCHEMA_NAME')
  AND LOG_DATE >= SYSTIMESTAMP - INTERVAL '7' DAY
  AND STATUS = 'FAILED'

UNION ALL

SELECT
    'ACTIVE APPLICATION SESSIONS',
    COUNT(*)
FROM V$SESSION
WHERE USERNAME = UPPER('&SCHEMA_NAME')
  AND STATUS = 'ACTIVE'

UNION ALL

SELECT
    'OPEN APPLICATION TRANSACTIONS',
    COUNT(*)
FROM V$TRANSACTION T
JOIN V$SESSION S
    ON T.SES_ADDR = S.SADDR
WHERE S.USERNAME = UPPER('&SCHEMA_NAME');

PROMPT
PROMPT ================================================================
PROMPT SOURCE DATABASE PRE-CUTOVER CHECKS COMPLETED
PROMPT ================================================================

SPOOL OFF

SET TIMING OFF
