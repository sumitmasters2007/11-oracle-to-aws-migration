-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 01_pre_cutover_readiness_checks.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/07-cutover-and-rollback/01_pre_cutover_readiness_checks.sql

-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

 IMPORTANT:
   - Read-only assessment; no database objects are modified.
   - Some V$ and DBA_ views require additional privileges.
   - Review query impact before production execution.
============================================================


SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 500
SET LINESIZE 250
SET TRIMSPOOL ON
SET SERVEROUTPUT ON
SET TIMING ON

ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD HH24:MI:SS';

DEFINE SCHEMA_NAME = PORTAL

SPOOL 01_pre_cutover_readiness_checks.log

PROMPT ================================================================
PROMPT 1. DATABASE STATUS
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

PROMPT ================================================================
PROMPT 2. INSTANCE STATUS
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

PROMPT ================================================================
PROMPT 3. IMPORTANT DATABASE PARAMETERS
PROMPT ================================================================

SELECT
    NAME,
    VALUE,
    ISDEFAULT,
    ISMODIFIED
FROM V$PARAMETER
WHERE NAME IN (
    'compatible',
    'db_name',
    'db_unique_name',
    'processes',
    'sessions',
    'open_cursors',
    'job_queue_processes',
    'undo_tablespace',
    'undo_retention',
    'db_recovery_file_dest',
    'db_recovery_file_dest_size'
)
ORDER BY NAME;

PROMPT ================================================================
PROMPT 4. TABLESPACE UTILIZATION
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

PROMPT ================================================================
PROMPT 5. TEMPORARY TABLESPACE UTILIZATION
PROMPT ================================================================

SELECT
    TABLESPACE_NAME,
    ROUND(SUM(BYTES_USED) / 1024 / 1024, 2) AS USED_MB,
    ROUND(SUM(BYTES_FREE) / 1024 / 1024, 2) AS FREE_MB
FROM V$TEMP_SPACE_HEADER
GROUP BY TABLESPACE_NAME;

PROMPT ================================================================
PROMPT 6. ACTIVE SESSIONS
PROMPT ================================================================

SELECT
    USERNAME,
    STATUS,
    COUNT(*) AS SESSION_COUNT
FROM V$SESSION
WHERE USERNAME IS NOT NULL
GROUP BY USERNAME, STATUS
ORDER BY SESSION_COUNT DESC;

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
ORDER BY T.START_TIME;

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

PROMPT ================================================================
PROMPT 9. INVALID APPLICATION OBJECTS
PROMPT ================================================================

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS INVALID_COUNT
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&SCHEMA_NAME')
  AND STATUS = 'INVALID'
GROUP BY OWNER, OBJECT_TYPE
ORDER BY OBJECT_TYPE;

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

PROMPT ================================================================
PROMPT 11. UNUSABLE INDEXES
PROMPT ================================================================

SELECT
    OWNER,
    INDEX_NAME,
    TABLE_NAME,
    INDEX_TYPE,
    STATUS
FROM DBA_INDEXES
WHERE OWNER = UPPER('&SCHEMA_NAME')
  AND STATUS = 'UNUSABLE'
ORDER BY TABLE_NAME, INDEX_NAME;

PROMPT Unusable index partitions:

SELECT
    INDEX_OWNER,
    INDEX_NAME,
    PARTITION_NAME,
    STATUS
FROM DBA_IND_PARTITIONS
WHERE INDEX_OWNER = UPPER('&SCHEMA_NAME')
  AND STATUS = 'UNUSABLE'
ORDER BY INDEX_NAME, PARTITION_NAME;

PROMPT Unusable index subpartitions:

SELECT
    INDEX_OWNER,
    INDEX_NAME,
    SUBPARTITION_NAME,
    STATUS
FROM DBA_IND_SUBPARTITIONS
WHERE INDEX_OWNER = UPPER('&SCHEMA_NAME')
  AND STATUS = 'UNUSABLE'
ORDER BY INDEX_NAME, SUBPARTITION_NAME;

PROMPT ================================================================
PROMPT 12. SCHEDULER JOB FAILURES
PROMPT ================================================================

SELECT
    OWNER,
    JOB_NAME,
    STATUS,
    ACTUAL_START_DATE,
    RUN_DURATION,
    ERROR#
FROM DBA_SCHEDULER_JOB_RUN_DETAILS
WHERE OWNER = UPPER('&SCHEMA_NAME')
  AND LOG_DATE >= SYSTIMESTAMP - INTERVAL '7' DAY
  AND STATUS = 'FAILED'
ORDER BY LOG_DATE DESC;

PROMPT ================================================================
PROMPT 13. RECENT RMAN BACKUP HISTORY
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

PROMPT ================================================================
PROMPT 14. DATAFILE CAPACITY AND AUTOEXTEND
PROMPT ================================================================

SELECT
    TABLESPACE_NAME,
    FILE_ID,
    FILE_NAME,
    ROUND(BYTES / 1024 / 1024, 2) AS CURRENT_SIZE_MB,
    AUTOEXTENSIBLE,
    ROUND(MAXBYTES / 1024 / 1024, 2) AS MAX_SIZE_MB,
    INCREMENT_BY
FROM DBA_DATA_FILES
ORDER BY TABLESPACE_NAME, FILE_ID;

PROMPT ================================================================
PROMPT 15. REDO LOG CONFIGURATION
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

PROMPT ================================================================
PROMPT 16. SOURCE DATABASE READINESS SUMMARY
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
    'UNUSABLE INDEX PARTITIONS',
    COUNT(*)
FROM DBA_IND_PARTITIONS
WHERE INDEX_OWNER = UPPER('&SCHEMA_NAME')
  AND STATUS = 'UNUSABLE'

UNION ALL

SELECT
    'UNUSABLE INDEX SUBPARTITIONS',
    COUNT(*)
FROM DBA_IND_SUBPARTITIONS
WHERE INDEX_OWNER = UPPER('&SCHEMA_NAME')
  AND STATUS = 'UNUSABLE'

UNION ALL

SELECT
    'FAILED SCHEDULER JOBS - LAST 7 DAYS',
    COUNT(*)
FROM DBA_SCHEDULER_JOB_RUN_DETAILS
WHERE OWNER = UPPER('&SCHEMA_NAME')
  AND LOG_DATE >= SYSTIMESTAMP - INTERVAL '7' DAY
  AND STATUS = 'FAILED';

PROMPT ================================================================
PROMPT PRE-CUTOVER READINESS ASSESSMENT COMPLETED
PROMPT ================================================================

SPOOL OFF

SET TIMING OFF

