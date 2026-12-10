
-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 01_post_migration_database_health_check.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/06-post-migration-validation/01_post_migration_database_health_check.sql
-- Purpose:
-- Perform comprehensive post-migration Oracle database health checks.-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Important:
--   This script is read-only.
--   Some views or columns may be unavailable or restricted on RDS.
--   Run only the sections supported by the target environment.
============================================================


SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 220
SET PAGESIZE 100
SET VERIFY OFF
SET FEEDBACK ON
SET TRIMSPOOL ON

PROMPT
PROMPT ================================================================
PROMPT POST-MIGRATION ORACLE DATABASE HEALTH CHECK
PROMPT ================================================================

-- =====================================================================
-- 01. DATABASE IDENTITY
-- =====================================================================

PROMPT
PROMPT 01. DATABASE IDENTITY

SELECT
    NAME,
    DBID,
    DATABASE_ROLE,
    OPEN_MODE,
    LOG_MODE,
    FORCE_LOGGING,
    SUPPLEMENTAL_LOG_DATA_MIN
FROM V$DATABASE;

-- =====================================================================
-- 02. DATABASE VERSION
-- =====================================================================

PROMPT
PROMPT 02. DATABASE VERSION

SELECT
    BANNER
FROM V$VERSION
ORDER BY BANNER;

-- =====================================================================
-- 03. INSTANCE STATUS
-- =====================================================================

PROMPT
PROMPT 03. INSTANCE STATUS

SELECT
    INSTANCE_NAME,
    HOST_NAME,
    VERSION,
    STATUS,
    DATABASE_STATUS,
    STARTUP_TIME
FROM V$INSTANCE;

-- =====================================================================
-- 04. DATABASE UPTIME
-- =====================================================================

PROMPT
PROMPT 04. DATABASE UPTIME

SELECT
    INSTANCE_NAME,
    STARTUP_TIME,
    SYSDATE AS CURRENT_TIME,
    FLOOR(SYSDATE - STARTUP_TIME) AS UPTIME_DAYS,
    FLOOR(MOD((SYSDATE - STARTUP_TIME) * 24, 24))
        AS UPTIME_HOURS,
    FLOOR(MOD((SYSDATE - STARTUP_TIME) * 1440, 60))
        AS UPTIME_MINUTES
FROM V$INSTANCE;

-- =====================================================================
-- 05. DATABASE CHARACTER SET
-- =====================================================================

PROMPT
PROMPT 05. DATABASE CHARACTER SET

SELECT
    PARAMETER,
    VALUE
FROM NLS_DATABASE_PARAMETERS
WHERE PARAMETER IN (
    'NLS_CHARACTERSET',
    'NLS_NCHAR_CHARACTERSET',
    'NLS_LENGTH_SEMANTICS',
    'NLS_TERRITORY',
    'NLS_LANGUAGE',
    'NLS_DATE_FORMAT',
    'NLS_TIMESTAMP_FORMAT'
)
ORDER BY PARAMETER;

-- =====================================================================
-- 06. DATABASE SIZE
-- =====================================================================

PROMPT
PROMPT 06. DATABASE SIZE

SELECT
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS TOTAL_SIZE_MB,
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2) AS TOTAL_SIZE_GB
FROM DBA_DATA_FILES;

-- =====================================================================
-- 07. TEMPORARY TABLESPACE SIZE
-- =====================================================================

PROMPT
PROMPT 07. TEMPORARY TABLESPACE SIZE

SELECT
    TABLESPACE_NAME,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS TEMP_SIZE_MB,
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2) AS TEMP_SIZE_GB
FROM DBA_TEMP_FILES
GROUP BY TABLESPACE_NAME
ORDER BY TABLESPACE_NAME;

-- =====================================================================
-- 08. TABLESPACE USAGE
-- =====================================================================

PROMPT
PROMPT 08. TABLESPACE USAGE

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
ORDER BY USED_PERCENT DESC NULLS LAST;

-- =====================================================================
-- 09. INVALID DATABASE OBJECTS
-- =====================================================================

PROMPT
PROMPT 09. INVALID DATABASE OBJECTS

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS INVALID_OBJECT_COUNT
FROM DBA_OBJECTS
WHERE STATUS <> 'VALID'
GROUP BY OWNER, OBJECT_TYPE
ORDER BY INVALID_OBJECT_COUNT DESC;

-- =====================================================================
-- 10. DATABASE SESSION SUMMARY
-- =====================================================================

PROMPT
PROMPT 10. DATABASE SESSION SUMMARY

SELECT
    STATUS,
    COUNT(*) AS SESSION_COUNT
FROM V$SESSION
WHERE TYPE = 'USER'
GROUP BY STATUS
ORDER BY STATUS;

-- =====================================================================
-- 11. ACTIVE USER SESSIONS
-- =====================================================================

PROMPT
PROMPT 11. ACTIVE USER SESSIONS

SELECT
    SID,
    SERIAL#,
    USERNAME,
    STATUS,
    SQL_ID,
    EVENT,
    WAIT_CLASS,
    LAST_CALL_ET
FROM V$SESSION
WHERE TYPE = 'USER'
  AND STATUS = 'ACTIVE'
ORDER BY LAST_CALL_ET DESC;

-- =====================================================================
-- 12. TOP DATABASE WAIT EVENTS
-- =====================================================================

PROMPT
PROMPT 12. TOP DATABASE WAIT EVENTS

SELECT
    EVENT,
    WAIT_CLASS,
    TOTAL_WAITS,
    ROUND(TIME_WAITED_MICRO / 1000000, 2) AS WAIT_TIME_SECONDS
FROM V$SYSTEM_EVENT
WHERE WAIT_CLASS <> 'Idle'
ORDER BY TIME_WAITED_MICRO DESC
FETCH FIRST 20 ROWS ONLY;

-- =====================================================================
-- 13. SGA MEMORY
-- =====================================================================

PROMPT
PROMPT 13. SGA MEMORY

SELECT
    NAME,
    ROUND(VALUE / 1024 / 1024, 2) AS SIZE_MB
FROM V$SGA
ORDER BY NAME;

-- =====================================================================
-- 14. PGA MEMORY
-- =====================================================================

PROMPT
PROMPT 14. PGA MEMORY

SELECT
    NAME,
    VALUE,
    UNIT
FROM V$PGASTAT
WHERE NAME IN (
    'aggregate PGA target parameter',
    'total PGA allocated',
    'total PGA inuse',
    'maximum PGA allocated',
    'over allocation count'
)
ORDER BY NAME;

-- =====================================================================
-- 15. FAST RECOVERY AREA USAGE
-- =====================================================================

PROMPT
PROMPT 15. FAST RECOVERY AREA USAGE

SELECT
    NAME,
    ROUND(SPACE_LIMIT / 1024 / 1024, 2) AS SPACE_LIMIT_MB,
    ROUND(SPACE_USED / 1024 / 1024, 2) AS SPACE_USED_MB,
    ROUND(SPACE_RECLAIMABLE / 1024 / 1024, 2)
        AS SPACE_RECLAIMABLE_MB,
    ROUND(
        SPACE_USED / NULLIF(SPACE_LIMIT, 0) * 100,
        2
    ) AS USED_PERCENT
FROM V$RECOVERY_FILE_DEST;

-- =====================================================================
-- 16. ARCHIVE LOG STATUS
-- =====================================================================

PROMPT
PROMPT 16. ARCHIVE LOG STATUS

SELECT
    DEST_ID,
    STATUS,
    TARGET,
    DESTINATION,
    ERROR
FROM V$ARCHIVE_DEST_STATUS
WHERE STATUS <> 'INACTIVE'
ORDER BY DEST_ID;

-- =====================================================================
-- 17. RMAN BACKUP HISTORY
-- =====================================================================

PROMPT
PROMPT 17. RMAN BACKUP HISTORY

SELECT
    SESSION_KEY,
    INPUT_TYPE,
    STATUS,
    START_TIME,
    END_TIME,
    ROUND(ELAPSED_SECONDS / 60, 2) AS ELAPSED_MINUTES
FROM V$RMAN_BACKUP_JOB_DETAILS
ORDER BY START_TIME DESC
FETCH FIRST 20 ROWS ONLY;

-- =====================================================================
-- 18. INVALID OR UNUSABLE INDEXES
-- =====================================================================

PROMPT
PROMPT 18. INVALID OR UNUSABLE INDEXES

SELECT
    OWNER,
    INDEX_NAME,
    TABLE_NAME,
    STATUS,
    UNIQUENESS
FROM DBA_INDEXES
WHERE STATUS <> 'VALID'
ORDER BY OWNER, TABLE_NAME, INDEX_NAME;

-- =====================================================================
-- 19. DISABLED CONSTRAINTS
-- =====================================================================

PROMPT
PROMPT 19. DISABLED CONSTRAINTS

SELECT
    OWNER,
    TABLE_NAME,
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE,
    STATUS,
    VALIDATED
FROM DBA_CONSTRAINTS
WHERE STATUS <> 'ENABLED'
ORDER BY OWNER, TABLE_NAME, CONSTRAINT_NAME;

-- =====================================================================
-- 20. SCHEDULED JOB SUMMARY
-- =====================================================================

PROMPT
PROMPT 20. SCHEDULED JOB SUMMARY

SELECT
    OWNER,
    JOB_NAME,
    ENABLED,
    STATE,
    LAST_START_DATE,
    NEXT_RUN_DATE,
    FAILURE_COUNT
FROM DBA_SCHEDULER_JOBS
ORDER BY OWNER, JOB_NAME;

-- =====================================================================
-- 21. DATABASE HEALTH SUMMARY
-- =====================================================================

PROMPT
PROMPT 21. DATABASE HEALTH SUMMARY

SELECT
    'INVALID OBJECTS' AS CHECK_NAME,
    COUNT(*) AS ISSUE_COUNT
FROM DBA_OBJECTS
WHERE STATUS <> 'VALID'

UNION ALL

SELECT
    'UNUSABLE INDEXES',
    COUNT(*)
FROM DBA_INDEXES
WHERE STATUS <> 'VALID'

UNION ALL

SELECT
    'DISABLED CONSTRAINTS',
    COUNT(*)
FROM DBA_CONSTRAINTS
WHERE STATUS <> 'ENABLED'

UNION ALL

SELECT
    'DISABLED TRIGGERS',
    COUNT(*)
FROM DBA_TRIGGERS
WHERE STATUS <> 'ENABLED';

PROMPT
PROMPT ================================================================
PROMPT POST-MIGRATION DATABASE HEALTH CHECK COMPLETED
PROMPT ================================================================
PROMPT Review findings before production acceptance.
PROMPT ================================================================
