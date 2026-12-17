-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 05_target_database_post_cutover_checks.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/07-cutover-and-rollback/05_target_database_post_cutover_checks.sql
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
SET HEADING ON
SET PAGESIZE 100
SET LINESIZE 240
SET TRIMSPOOL ON
SET TAB OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET SQLBLANKLINES ON

DEFINE SCHEMA_NAME = PORTAL

SPOOL 05_target_database_post_cutover_checks.log

PROMPT
PROMPT ================================================================
PROMPT 1. TARGET DATABASE IDENTITY AND STATUS
PROMPT ================================================================

SELECT
NAME,
DBID,
DB_UNIQUE_NAME,
OPEN_MODE,
DATABASE_ROLE,
LOG_MODE,
FORCE_LOGGING,
CDB
FROM V$DATABASE;

PROMPT
PROMPT ================================================================
PROMPT 2. TARGET INSTANCE STATUS
PROMPT ================================================================

SELECT
INSTANCE_NAME,
HOST_NAME,
VERSION,
STATUS,
DATABASE_STATUS,
INSTANCE_ROLE,
STARTUP_TIME
FROM V$INSTANCE;

PROMPT
PROMPT ================================================================
PROMPT 3. DATABASE UPTIME
PROMPT ================================================================

SELECT
INSTANCE_NAME,
STARTUP_TIME,
SYSDATE - STARTUP_TIME AS UPTIME_DAYS
FROM V$INSTANCE;

PROMPT
PROMPT ================================================================
PROMPT 4. DATABASE SIZE
PROMPT ================================================================

SELECT
ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2) AS TOTAL_DATAFILE_GB
FROM DBA_DATA_FILES;

SELECT
ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2) AS TOTAL_TEMPFILE_GB
FROM DBA_TEMP_FILES;

PROMPT
PROMPT ================================================================
PROMPT 5. PERMANENT TABLESPACE CAPACITY
PROMPT ================================================================

SELECT
DF.TABLESPACE_NAME,
ROUND(DF.ALLOCATED_BYTES / 1024 / 1024 / 1024, 2) AS ALLOCATED_GB,
ROUND(NVL(FS.FREE_BYTES, 0) / 1024 / 1024 / 1024, 2) AS FREE_GB,
ROUND(
(DF.ALLOCATED_BYTES - NVL(FS.FREE_BYTES, 0))
/ 1024 / 1024 / 1024,
2
) AS USED_GB,
ROUND(
(DF.ALLOCATED_BYTES - NVL(FS.FREE_BYTES, 0))
/ NULLIF(DF.ALLOCATED_BYTES, 0) * 100,
2
) AS USED_PCT
FROM
(
SELECT
TABLESPACE_NAME,
SUM(BYTES) AS ALLOCATED_BYTES
FROM DBA_DATA_FILES
GROUP BY TABLESPACE_NAME
) DF
LEFT JOIN
(
SELECT
TABLESPACE_NAME,
SUM(BYTES) AS FREE_BYTES
FROM DBA_FREE_SPACE
GROUP BY TABLESPACE_NAME
) FS
ON DF.TABLESPACE_NAME = FS.TABLESPACE_NAME
ORDER BY USED_PCT DESC NULLS LAST;

PROMPT
PROMPT ================================================================
PROMPT 6. DATAFILE AUTOEXTEND STATUS
PROMPT ================================================================

SELECT
TABLESPACE_NAME,
FILE_NAME,
AUTOEXTENSIBLE,
ROUND(BYTES / 1024 / 1024, 2) AS CURRENT_SIZE_MB,
ROUND(MAXBYTES / 1024 / 1024, 2) AS MAX_SIZE_MB,
INCREMENT_BY
FROM DBA_DATA_FILES
ORDER BY TABLESPACE_NAME, FILE_NAME;

PROMPT
PROMPT ================================================================
PROMPT 7. TEMP TABLESPACE CAPACITY
PROMPT ================================================================

SELECT
TABLESPACE_NAME,
ROUND(SUM(BYTES) / 1024 / 1024, 2) AS TEMPFILE_SIZE_MB
FROM DBA_TEMP_FILES
GROUP BY TABLESPACE_NAME
ORDER BY TABLESPACE_NAME;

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
PROMPT 8. APPLICATION SCHEMA USER STATUS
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
PROMPT 9. APPLICATION SCHEMA OBJECT SUMMARY
PROMPT ================================================================

SELECT
OWNER,
OBJECT_TYPE,
COUNT(*) AS OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&SCHEMA_NAME')
GROUP BY OWNER, OBJECT_TYPE
ORDER BY OBJECT_TYPE;

PROMPT
PROMPT ================================================================
PROMPT 10. INVALID OBJECTS
PROMPT ================================================================

SELECT
OWNER,
OBJECT_NAME,
OBJECT_TYPE,
STATUS,
LAST_DDL_TIME
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&SCHEMA_NAME')
AND STATUS <> 'VALID'
ORDER BY OBJECT_TYPE, OBJECT_NAME;

PROMPT
PROMPT ================================================================
PROMPT 11. INVALID OBJECT COUNTS
PROMPT ================================================================

SELECT
OWNER,
OBJECT_TYPE,
COUNT(*) AS INVALID_OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&SCHEMA_NAME')
AND STATUS <> 'VALID'
GROUP BY OWNER, OBJECT_TYPE
ORDER BY OBJECT_TYPE;

PROMPT
PROMPT ================================================================
PROMPT 12. DISABLED OR UNVALIDATED CONSTRAINTS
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
PROMPT 13. CONSTRAINT SUMMARY
PROMPT ================================================================

SELECT
CONSTRAINT_TYPE,
STATUS,
VALIDATED,
COUNT(*) AS CONSTRAINT_COUNT
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&SCHEMA_NAME')
GROUP BY CONSTRAINT_TYPE, STATUS, VALIDATED
ORDER BY CONSTRAINT_TYPE, STATUS, VALIDATED;

PROMPT
PROMPT ================================================================
PROMPT 14. UNUSABLE INDEXES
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
AND STATUS <> 'VALID'
ORDER BY TABLE_NAME, INDEX_NAME;

PROMPT
PROMPT ================================================================
PROMPT 15. UNUSABLE INDEX PARTITIONS
PROMPT ================================================================

SELECT
INDEX_OWNER,
INDEX_NAME,
PARTITION_NAME,
STATUS
FROM DBA_IND_PARTITIONS
WHERE INDEX_OWNER = UPPER('&SCHEMA_NAME')
AND STATUS <> 'USABLE'
ORDER BY INDEX_NAME, PARTITION_POSITION;

PROMPT
PROMPT ================================================================
PROMPT 16. UNUSABLE INDEX SUBPARTITIONS
PROMPT ================================================================

SELECT
INDEX_OWNER,
INDEX_NAME,
SUBPARTITION_NAME,
STATUS
FROM DBA_IND_SUBPARTITIONS
WHERE INDEX_OWNER = UPPER('&SCHEMA_NAME')
AND STATUS <> 'USABLE'
ORDER BY INDEX_NAME, SUBPARTITION_NAME;

PROMPT
PROMPT ================================================================
PROMPT 17. TABLES WITHOUT PRIMARY KEYS
PROMPT ================================================================

SELECT
T.OWNER,
T.TABLE_NAME
FROM DBA_TABLES T
WHERE T.OWNER = UPPER('&SCHEMA_NAME')
AND NOT EXISTS
(
SELECT 1
FROM DBA_CONSTRAINTS C
WHERE C.OWNER = T.OWNER
AND C.TABLE_NAME = T.TABLE_NAME
AND C.CONSTRAINT_TYPE = 'P'
)
ORDER BY T.TABLE_NAME;

PROMPT
PROMPT ================================================================
PROMPT 18. ACTIVE DATABASE SESSIONS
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
PROMPT 19. APPLICATION SCHEMA SESSIONS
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
EVENT,
WAIT_CLASS
FROM V$SESSION
WHERE USERNAME = UPPER('&SCHEMA_NAME')
ORDER BY LOGON_TIME;

PROMPT
PROMPT ================================================================
PROMPT 20. BLOCKING SESSIONS
PROMPT ================================================================

SELECT
SID,
SERIAL#,
USERNAME,
BLOCKING_SESSION,
EVENT,
WAIT_CLASS,
SECONDS_IN_WAIT,
SQL_ID
FROM V$SESSION
WHERE BLOCKING_SESSION IS NOT NULL
ORDER BY SECONDS_IN_WAIT DESC;

PROMPT
PROMPT ================================================================
PROMPT 21. LONG-RUNNING ACTIVE SESSIONS
PROMPT ================================================================

SELECT
SID,
SERIAL#,
USERNAME,
SQL_ID,
STATUS,
LAST_CALL_ET AS ELAPSED_SECONDS,
MACHINE,
PROGRAM,
MODULE
FROM V$SESSION
WHERE STATUS = 'ACTIVE'
AND USERNAME IS NOT NULL
AND LAST_CALL_ET > 300
ORDER BY LAST_CALL_ET DESC;

PROMPT
PROMPT ================================================================
PROMPT 22. DATABASE WAIT EVENTS
PROMPT ================================================================

SELECT
EVENT,
WAIT_CLASS,
TOTAL_WAITS,
ROUND(TIME_WAITED_MICRO / 1000000, 2) AS TIME_WAITED_SECONDS
FROM V$SYSTEM_EVENT
WHERE WAIT_CLASS <> 'Idle'
ORDER BY TIME_WAITED_MICRO DESC
FETCH FIRST 25 ROWS ONLY;

PROMPT
PROMPT ================================================================
PROMPT 23. SGA MEMORY SUMMARY
PROMPT ================================================================

SELECT
NAME,
ROUND(VALUE / 1024 / 1024, 2) AS SIZE_MB
FROM V$SGA
ORDER BY NAME;

PROMPT
PROMPT ================================================================
PROMPT 24. PGA MEMORY SUMMARY
PROMPT ================================================================

SELECT
NAME,
VALUE,
UNIT
FROM V$PGASTAT
ORDER BY NAME;

PROMPT
PROMPT ================================================================
PROMPT 25. SCHEDULER JOB STATUS
PROMPT ================================================================

SELECT
OWNER,
JOB_NAME,
ENABLED,
STATE,
JOB_TYPE,
LAST_START_DATE,
NEXT_RUN_DATE
FROM DBA_SCHEDULER_JOBS
WHERE OWNER = UPPER('&SCHEMA_NAME')
ORDER BY JOB_NAME;

PROMPT
PROMPT ================================================================
PROMPT 26. RECENT SCHEDULER JOB FAILURES
PROMPT ================================================================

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
AND STATUS NOT IN ('SUCCEEDED', 'RUNNING')
AND LOG_DATE >= SYSDATE - 7
ORDER BY LOG_DATE DESC;

PROMPT
PROMPT ================================================================
PROMPT 27. LEGACY DBMS_JOB STATUS
PROMPT ================================================================

SELECT
LOG_USER,
JOB,
WHAT,
LAST_DATE,
NEXT_DATE,
BROKEN,
FAILURES,
INTERVAL
FROM DBA_JOBS
WHERE LOG_USER = UPPER('&SCHEMA_NAME')
ORDER BY JOB;

PROMPT
PROMPT ================================================================
PROMPT 28. RECENT RMAN BACKUP HISTORY
PROMPT ================================================================

SELECT
SESSION_KEY,
INPUT_TYPE,
STATUS,
START_TIME,
END_TIME,
ROUND(ELAPSED_SECONDS / 60, 2) AS ELAPSED_MINUTES,
OUTPUT_DEVICE_TYPE
FROM V$RMAN_BACKUP_JOB_DETAILS
WHERE START_TIME >= SYSDATE - 14
ORDER BY START_TIME DESC;

PROMPT
PROMPT ================================================================
PROMPT 29. FAST RECOVERY AREA USAGE
PROMPT ================================================================

SELECT
NAME,
SPACE_LIMIT / 1024 / 1024 / 1024 AS SPACE_LIMIT_GB,
SPACE_USED / 1024 / 1024 / 1024 AS SPACE_USED_GB,
SPACE_RECLAIMABLE / 1024 / 1024 / 1024 AS RECLAIMABLE_GB,
ROUND(
SPACE_USED / NULLIF(SPACE_LIMIT, 0) * 100,
2
) AS USED_PERCENT
FROM V$RECOVERY_FILE_DEST;

PROMPT
PROMPT ================================================================
PROMPT 30. ARCHIVE LOG MODE AND DESTINATION STATUS
PROMPT ================================================================

SELECT
LOG_MODE,
FORCE_LOGGING
FROM V$DATABASE;

SELECT
DEST_ID,
STATUS,
TARGET,
DESTINATION,
ERROR
FROM V$ARCHIVE_DEST
WHERE STATUS <> 'INACTIVE'
ORDER BY DEST_ID;

PROMPT
PROMPT ================================================================
PROMPT 31. REDO LOG GROUP STATUS
PROMPT ================================================================

SELECT
GROUP#,
THREAD#,
SEQUENCE#,
BYTES / 1024 / 1024 AS SIZE_MB,
MEMBERS,
STATUS,
ARCHIVED
FROM V$LOG
ORDER BY THREAD#, GROUP#;

PROMPT
PROMPT ================================================================
PROMPT 32. DATABASE SERVICE STATUS
PROMPT ================================================================

SELECT
NAME,
NETWORK_NAME,
CREATION_DATE
FROM V$SERVICES
ORDER BY NAME;

PROMPT
PROMPT ================================================================
PROMPT 33. TABLE STATISTICS FRESHNESS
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
PROMPT 34. TABLES WITH STALE OR MISSING STATISTICS
PROMPT ================================================================

SELECT
OWNER,
TABLE_NAME,
LAST_ANALYZED,
STALE_STATS
FROM DBA_TAB_STATISTICS
WHERE OWNER = UPPER('&SCHEMA_NAME')
AND OBJECT_TYPE = 'TABLE'
AND (STALE_STATS = 'YES' OR LAST_ANALYZED IS NULL)
ORDER BY TABLE_NAME;

PROMPT
PROMPT ================================================================
PROMPT 35. TOP APPLICATION SCHEMA TABLES BY ESTIMATED ROW COUNT
PROMPT ================================================================

SELECT
TABLE_NAME,
NUM_ROWS,
BLOCKS,
LAST_ANALYZED
FROM DBA_TABLES
WHERE OWNER = UPPER('&SCHEMA_NAME')
ORDER BY NUM_ROWS DESC NULLS LAST
FETCH FIRST 25 ROWS ONLY;

PROMPT
PROMPT ================================================================
PROMPT 36. TOP APPLICATION SCHEMA SEGMENTS BY SIZE
PROMPT ================================================================

SELECT
SEGMENT_NAME,
SEGMENT_TYPE,
TABLESPACE_NAME,
ROUND(BYTES / 1024 / 1024, 2) AS SIZE_MB
FROM DBA_SEGMENTS
WHERE OWNER = UPPER('&SCHEMA_NAME')
ORDER BY BYTES DESC
FETCH FIRST 25 ROWS ONLY;

PROMPT
PROMPT ================================================================
PROMPT 37. DATABASE PARAMETERS RELEVANT TO OPERATIONS
PROMPT ================================================================

SELECT
NAME,
VALUE,
ISDEFAULT,
ISMODIFIED
FROM V$PARAMETER
WHERE NAME IN
(
'db_name',
'db_unique_name',
'compatible',
'processes',
'sessions',
'open_cursors',
'sga_target',
'sga_max_size',
'pga_aggregate_target',
'pga_aggregate_limit',
'db_recovery_file_dest',
'db_recovery_file_dest_size',
'undo_tablespace',
'job_queue_processes'
)
ORDER BY NAME;

PROMPT
PROMPT ================================================================
PROMPT 38. DATABASE ERROR AND ALERT LOG REVIEW
PROMPT ================================================================

SELECT
ORIGINATING_TIMESTAMP,
MESSAGE_TYPE,
MESSAGE_LEVEL,
MESSAGE_TEXT
FROM V$DIAG_ALERT_EXT
WHERE ORIGINATING_TIMESTAMP >= SYSTIMESTAMP - INTERVAL '24' HOUR
AND MESSAGE_TYPE = 3
ORDER BY ORIGINATING_TIMESTAMP DESC
FETCH FIRST 100 ROWS ONLY;

PROMPT
PROMPT ================================================================
PROMPT 39. APPLICATION SCHEMA OBJECT COUNT SUMMARY
PROMPT ================================================================

SELECT
COUNT(*) AS TOTAL_OBJECTS,
SUM(CASE WHEN STATUS = 'VALID' THEN 1 ELSE 0 END) AS VALID_OBJECTS,
SUM(CASE WHEN STATUS <> 'VALID' THEN 1 ELSE 0 END) AS INVALID_OBJECTS
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&SCHEMA_NAME');

PROMPT
PROMPT ================================================================
PROMPT 40. POST-CUTOVER REVIEW SUMMARY
PROMPT ================================================================

PROMPT Review the preceding output and record:
PROMPT 1. Database availability and open mode.
PROMPT 2. Application schema account status.
PROMPT 3. Tablespace and tempfile capacity.
PROMPT 4. Invalid objects and disabled constraints.
PROMPT 5. Unusable indexes and partitions.
PROMPT 6. Application sessions and blocking sessions.
PROMPT 7. Scheduler job failures.
PROMPT 8. RMAN backup status and recovery configuration.
PROMPT 9. Archive destination and redo log status.
PROMPT 10. Alert log errors.
PROMPT 11. Application smoke-test and business acceptance results.

PROMPT
PROMPT ================================================================
PROMPT POST-CUTOVER DATABASE CHECKS COMPLETED
PROMPT ================================================================

SPOOL OFF

SET VERIFY ON
SET FEEDBACK ON
SET ECHO ON

/*
