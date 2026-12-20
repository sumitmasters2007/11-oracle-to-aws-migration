-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 02_database_instance_status.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/08-post-migration-operations/02_database_instance_status.sql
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
SET NUMWIDTH 15

SPOOL 02_database_instance_status.log

PROMPT
PROMPT ================================================================
PROMPT 01. DATABASE IDENTITY
PROMPT ================================================================

SELECT
    NAME,
    DBID,
    DB_UNIQUE_NAME,
    DATABASE_ROLE,
    OPEN_MODE,
    LOG_MODE,
    FORCE_LOGGING,
    CDB
FROM V$DATABASE;

PROMPT
PROMPT ================================================================
PROMPT 02. INSTANCE STATUS
PROMPT ================================================================

SELECT
    INSTANCE_NAME,
    INSTANCE_NUMBER,
    HOST_NAME,
    VERSION,
    STATUS,
    DATABASE_STATUS,
    INSTANCE_ROLE,
    ACTIVE_STATE,
    STARTUP_TIME
FROM V$INSTANCE;

PROMPT
PROMPT ================================================================
PROMPT 03. INSTANCE UPTIME
PROMPT ================================================================

SELECT
    INSTANCE_NAME,
    STARTUP_TIME,
    SYSDATE AS CURRENT_TIME,
    ROUND(SYSDATE - STARTUP_TIME, 2) AS UPTIME_DAYS,
    ROUND((SYSDATE - STARTUP_TIME) * 24, 2) AS UPTIME_HOURS
FROM V$INSTANCE;

PROMPT
PROMPT ================================================================
PROMPT 04. ORACLE DATABASE VERSION
PROMPT ================================================================

SELECT
    BANNER,
    BANNER_FULL
FROM V$VERSION
WHERE BANNER LIKE 'Oracle Database%';

PROMPT
PROMPT ================================================================
PROMPT 05. INSTANCE PARAMETERS
PROMPT ================================================================

SELECT
    NAME,
    VALUE,
    ISDEFAULT,
    ISMODIFIED
FROM V$PARAMETER
WHERE NAME IN
(
    'instance_name',
    'instance_number',
    'db_name',
    'db_unique_name',
    'service_names',
    'compatible',
    'cluster_database',
    'processes',
    'sessions',
    'open_cursors',
    'job_queue_processes',
    'undo_tablespace',
    'control_files',
    'db_block_size'
)
ORDER BY NAME;

PROMPT
PROMPT ================================================================
PROMPT 06. DATABASE OPEN MODE AND ROLE
PROMPT ================================================================

SELECT
    NAME,
    DATABASE_ROLE,
    OPEN_MODE,
    SWITCHOVER_STATUS,
    PROTECTION_MODE,
    PROTECTION_LEVEL,
    FLASHBACK_ON
FROM V$DATABASE;

PROMPT
PROMPT ================================================================
PROMPT 07. INSTANCE RECOVERY INFORMATION
PROMPT ================================================================

SELECT
    INSTANCE_NAME,
    STATUS,
    DATABASE_STATUS,
    LOGINS,
    SHUTDOWN_PENDING,
    PARALLEL,
    THREAD#
FROM V$INSTANCE;

PROMPT
PROMPT ================================================================
PROMPT 08. DATABASE SERVICE INFORMATION
PROMPT ================================================================

SELECT
    NAME,
    NETWORK_NAME,
    CREATION_DATE
FROM V$SERVICES
ORDER BY NAME;

PROMPT
PROMPT ================================================================
PROMPT 09. SERVICE SESSION COUNTS
PROMPT ================================================================

SELECT
    SERVICE_NAME,
    COUNT(*) AS SESSION_COUNT,
    SUM(CASE WHEN STATUS = 'ACTIVE' THEN 1 ELSE 0 END)
        AS ACTIVE_SESSIONS,
    SUM(CASE WHEN STATUS = 'INACTIVE' THEN 1 ELSE 0 END)
        AS INACTIVE_SESSIONS
FROM V$SESSION
WHERE TYPE = 'USER'
GROUP BY SERVICE_NAME
ORDER BY SESSION_COUNT DESC;

PROMPT
PROMPT ================================================================
PROMPT 10. INSTANCE PROCESS AND SESSION USAGE
PROMPT ================================================================

SELECT
    RESOURCE_NAME,
    CURRENT_UTILIZATION,
    MAX_UTILIZATION,
    LIMIT_VALUE
FROM V$RESOURCE_LIMIT
WHERE RESOURCE_NAME IN ('processes', 'sessions', 'transactions')
ORDER BY RESOURCE_NAME;

PROMPT
PROMPT ================================================================
PROMPT 11. INSTANCE STARTUP AND RESTART HISTORY
PROMPT ================================================================

SELECT
    INSTANCE_NAME,
    STARTUP_TIME,
    ROUND(SYSDATE - STARTUP_TIME, 2) AS UPTIME_DAYS
FROM V$INSTANCE;

PROMPT
PROMPT ================================================================
PROMPT 12. DATABASE AVAILABILITY REVIEW
PROMPT ================================================================

PROMPT Expected review conditions:
PROMPT 1. DATABASE OPEN_MODE should match the approved production state.
PROMPT 2. DATABASE_ROLE should match the expected database role.
PROMPT 3. INSTANCE STATUS should normally be OPEN.
PROMPT 4. DATABASE_STATUS should normally be ACTIVE.
PROMPT 5. Application services should be available.
PROMPT 6. Process and session utilization should remain within limits.
PROMPT 7. Startup time should be reviewed for unexpected restarts.

PROMPT
PROMPT ================================================================
PROMPT DATABASE INSTANCE STATUS CHECK COMPLETED
PROMPT ================================================================

SPOOL OFF

