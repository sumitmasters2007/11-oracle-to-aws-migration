
-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : Final_post_migration_validation.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/06-post-migration-validation/Final_post_migration_validation.sql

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

-- Important:
--   Run independently on source and target databases.
--   This script is primarily read-only. Actual COUNT(*) operations
--   can consume significant resources. Review before production execution.
============================================================



SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 250
SET PAGESIZE 50000
SET TRIMSPOOL ON
SET TAB OFF

DEFINE SCHEMA_NAME = PORTAL
DEFINE APP_USER = PORTAL

PROMPT
PROMPT ============================================================
PROMPT POST-MIGRATION VALIDATION STARTED
PROMPT ============================================================

-- ============================================================================
-- DATABASE IDENTIFICATION
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT DATABASE IDENTIFICATION
PROMPT ============================================================

SELECT
    NAME,
    DB_UNIQUE_NAME,
    OPEN_MODE,
    DATABASE_ROLE,
    PLATFORM_NAME
FROM V$DATABASE;

SELECT
    INSTANCE_NAME,
    HOST_NAME,
    VERSION,
    STATUS,
    STARTUP_TIME
FROM V$INSTANCE;

SELECT
    SYS_CONTEXT('USERENV','SESSION_USER') AS SESSION_USER,
    SYS_CONTEXT('USERENV','CURRENT_SCHEMA') AS CURRENT_SCHEMA,
    SYS_CONTEXT('USERENV','DB_NAME') AS DB_NAME,
    SYS_CONTEXT('USERENV','SERVICE_NAME') AS SERVICE_NAME
FROM DUAL;


-- ============================================================================
-- SECTION 06: INDEX VALIDATION
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT SECTION 06 - INDEX VALIDATION
PROMPT ============================================================

-- 06.1 Index inventory

SELECT
    OWNER,
    TABLE_NAME,
    COUNT(*) AS TOTAL_INDEXES,
    SUM(CASE WHEN UNIQUENESS = 'UNIQUE' THEN 1 ELSE 0 END)
        AS UNIQUE_INDEXES,
    SUM(CASE WHEN STATUS = 'UNUSABLE' THEN 1 ELSE 0 END)
        AS UNUSABLE_INDEXES
FROM DBA_INDEXES
WHERE TABLE_OWNER = UPPER('&&SCHEMA_NAME')
GROUP BY OWNER, TABLE_NAME
ORDER BY TABLE_NAME;

-- 06.2 Index details

SELECT
    OWNER,
    INDEX_NAME,
    TABLE_NAME,
    INDEX_TYPE,
    UNIQUENESS,
    STATUS,
    PARTITIONED,
    VISIBILITY
FROM DBA_INDEXES
WHERE TABLE_OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY TABLE_NAME, INDEX_NAME;

-- 06.3 Unusable indexes

SELECT
    OWNER,
    INDEX_NAME,
    TABLE_NAME,
    STATUS
FROM DBA_INDEXES
WHERE TABLE_OWNER = UPPER('&&SCHEMA_NAME')
  AND STATUS = 'UNUSABLE'
ORDER BY TABLE_NAME;

-- 06.4 Index partition status

SELECT
    INDEX_OWNER,
    INDEX_NAME,
    PARTITION_NAME,
    STATUS
FROM DBA_IND_PARTITIONS
WHERE INDEX_OWNER = UPPER('&&SCHEMA_NAME')
  AND STATUS = 'UNUSABLE'
ORDER BY INDEX_NAME, PARTITION_NAME;

-- 06.5 Index subpartition status

SELECT
    INDEX_OWNER,
    INDEX_NAME,
    SUBPARTITION_NAME,
    STATUS
FROM DBA_IND_SUBPARTITIONS
WHERE INDEX_OWNER = UPPER('&&SCHEMA_NAME')
  AND STATUS = 'UNUSABLE'
ORDER BY INDEX_NAME, SUBPARTITION_NAME;

-- 06.6 Index columns and order

SELECT
    INDEX_OWNER,
    INDEX_NAME,
    TABLE_NAME,
    COLUMN_NAME,
    COLUMN_POSITION,
    DESCEND
FROM DBA_IND_COLUMNS
WHERE TABLE_OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY TABLE_NAME, INDEX_NAME, COLUMN_POSITION;

-- 06.7 Function-based indexes

SELECT
    INDEX_OWNER,
    INDEX_NAME,
    TABLE_NAME,
    COLUMN_NAME,
    COLUMN_POSITION
FROM DBA_IND_EXPRESSIONS
WHERE TABLE_OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY TABLE_NAME, INDEX_NAME, COLUMN_POSITION;

-- 06.8 Index exceptions

SELECT
    OWNER,
    INDEX_NAME,
    TABLE_NAME,
    STATUS,
    'REVIEW INDEX STATUS' AS VALIDATION_RESULT
FROM DBA_INDEXES
WHERE TABLE_OWNER = UPPER('&&SCHEMA_NAME')
  AND STATUS <> 'VALID'
ORDER BY TABLE_NAME;


-- ============================================================================
-- SECTION 07: INVALID OBJECT VALIDATION
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT SECTION 07 - INVALID OBJECT VALIDATION
PROMPT ============================================================

-- 07.1 Invalid object summary

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS INVALID_OBJECTS
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND STATUS = 'INVALID'
GROUP BY OWNER, OBJECT_TYPE
ORDER BY OBJECT_TYPE;

-- 07.2 Invalid object details

SELECT
    OWNER,
    OBJECT_NAME,
    OBJECT_TYPE,
    STATUS,
    CREATED,
    LAST_DDL_TIME
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND STATUS = 'INVALID'
ORDER BY OBJECT_TYPE, OBJECT_NAME;

-- 07.3 Compilation errors

SELECT
    OWNER,
    NAME,
    TYPE,
    LINE,
    POSITION,
    TEXT
FROM DBA_ERRORS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY NAME, TYPE, SEQUENCE;

-- 07.4 Object dependencies

SELECT
    OWNER,
    NAME,
    TYPE,
    REFERENCED_OWNER,
    REFERENCED_NAME,
    REFERENCED_TYPE,
    DEPENDENCY_TYPE
FROM DBA_DEPENDENCIES
WHERE OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY NAME, REFERENCED_OWNER, REFERENCED_NAME;

-- 07.5 Invalid object count

SELECT
    COUNT(*) AS INVALID_OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND STATUS = 'INVALID';


-- ============================================================================
-- SECTION 08: LOB DATA VALIDATION
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT SECTION 08 - LOB DATA VALIDATION
PROMPT ============================================================

-- 08.1 LOB inventory

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    SEGMENT_NAME,
    INDEX_NAME,
    TABLESPACE_NAME,
    SECUREFILE,
    IN_ROW
FROM DBA_LOBS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY TABLE_NAME, COLUMN_NAME;

-- 08.2 LOB segment sizes

SELECT
    L.OWNER,
    L.TABLE_NAME,
    L.COLUMN_NAME,
    L.SEGMENT_NAME,
    S.TABLESPACE_NAME,
    ROUND(S.BYTES / 1024 / 1024, 2) AS LOB_SIZE_MB
FROM DBA_LOBS L
LEFT JOIN DBA_SEGMENTS S
  ON S.OWNER = L.OWNER
 AND S.SEGMENT_NAME = L.SEGMENT_NAME
 AND S.SEGMENT_TYPE LIKE 'LOB%'
WHERE L.OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY L.TABLE_NAME, L.COLUMN_NAME;

-- 08.3 LOB column definitions

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_LENGTH,
    NULLABLE
FROM DBA_TAB_COLUMNS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND DATA_TYPE IN ('BLOB', 'CLOB', 'NCLOB')
ORDER BY TABLE_NAME, COLUMN_NAME;

-- 08.4 LOB segment summary

SELECT
    OWNER,
    SEGMENT_TYPE,
    COUNT(*) AS SEGMENT_COUNT,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS TOTAL_SIZE_MB
FROM DBA_SEGMENTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND SEGMENT_TYPE LIKE 'LOB%'
GROUP BY OWNER, SEGMENT_TYPE
ORDER BY SEGMENT_TYPE;

-- 08.5 LOB columns requiring application-level content validation

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE
FROM DBA_TAB_COLUMNS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND DATA_TYPE IN ('BLOB', 'CLOB', 'NCLOB')
ORDER BY TABLE_NAME, COLUMN_NAME;


-- ============================================================================
-- SECTION 09: DATA INTEGRITY VALIDATION
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT SECTION 09 - DATA INTEGRITY VALIDATION
PROMPT ============================================================

-- 09.1 Disabled constraints

SELECT
    OWNER,
    TABLE_NAME,
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE,
    STATUS,
    VALIDATED
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND STATUS = 'DISABLED'
ORDER BY TABLE_NAME, CONSTRAINT_TYPE;

-- 09.2 Constraints not validated

SELECT
    OWNER,
    TABLE_NAME,
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE,
    STATUS,
    VALIDATED
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND VALIDATED <> 'VALIDATED'
ORDER BY TABLE_NAME, CONSTRAINT_TYPE;

-- 09.3 Constraint summary

SELECT
    OWNER,
    CONSTRAINT_TYPE,
    COUNT(*) AS TOTAL_CONSTRAINTS,
    SUM(CASE WHEN STATUS = 'ENABLED' THEN 1 ELSE 0 END)
        AS ENABLED_CONSTRAINTS,
    SUM(CASE WHEN STATUS = 'DISABLED' THEN 1 ELSE 0 END)
        AS DISABLED_CONSTRAINTS,
    SUM(CASE WHEN VALIDATED = 'VALIDATED' THEN 1 ELSE 0 END)
        AS VALIDATED_CONSTRAINTS
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
GROUP BY OWNER, CONSTRAINT_TYPE
ORDER BY CONSTRAINT_TYPE;

-- 09.4 Check constraints

SELECT
    OWNER,
    TABLE_NAME,
    CONSTRAINT_NAME,
    SEARCH_CONDITION_VC,
    STATUS,
    VALIDATED
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND CONSTRAINT_TYPE = 'C'
ORDER BY TABLE_NAME, CONSTRAINT_NAME;

-- 09.5 Tables with no primary key

SELECT
    T.OWNER,
    T.TABLE_NAME
FROM DBA_TABLES T
WHERE T.OWNER = UPPER('&&SCHEMA_NAME')
  AND T.NESTED = 'NO'
  AND T.SECONDARY = 'N'
  AND NOT EXISTS
  (
      SELECT 1
      FROM DBA_CONSTRAINTS C
      WHERE C.OWNER = T.OWNER
        AND C.TABLE_NAME = T.TABLE_NAME
        AND C.CONSTRAINT_TYPE = 'P'
  )
ORDER BY T.TABLE_NAME;

-- 09.6 Foreign key relationships

SELECT
    FK.TABLE_NAME AS CHILD_TABLE,
    FK.CONSTRAINT_NAME AS FOREIGN_KEY,
    FK.R_OWNER AS PARENT_OWNER,
    PK.TABLE_NAME AS PARENT_TABLE,
    PK.CONSTRAINT_NAME AS REFERENCED_CONSTRAINT,
    FK.DELETE_RULE,
    FK.STATUS,
    FK.VALIDATED
FROM DBA_CONSTRAINTS FK
LEFT JOIN DBA_CONSTRAINTS PK
  ON PK.OWNER = FK.R_OWNER
 AND PK.CONSTRAINT_NAME = FK.R_CONSTRAINT_NAME
WHERE FK.OWNER = UPPER('&&SCHEMA_NAME')
  AND FK.CONSTRAINT_TYPE = 'R'
ORDER BY FK.TABLE_NAME, FK.CONSTRAINT_NAME;

-- 09.7 Orphaned rows:
-- This requires data-level validation and is not automatically
-- established by constraint metadata. Use the business-specific
-- anti-join queries below as templates.
--
-- Example:
--
-- SELECT COUNT(*) AS ORPHAN_COUNT
-- FROM PORTAL.CHILD_TABLE C
-- WHERE C.PARENT_ID IS NOT NULL
--   AND NOT EXISTS
--       (SELECT 1
--        FROM PORTAL.PARENT_TABLE P
--        WHERE P.PARENT_ID = C.PARENT_ID);
--
-- Replace the example table and column names with actual relationships.


-- ============================================================================
-- SECTION 10: DATABASE PERFORMANCE VALIDATION
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT SECTION 10 - DATABASE PERFORMANCE VALIDATION
PROMPT ============================================================

-- 10.1 Database time and workload statistics

SELECT
    STAT_NAME,
    VALUE
FROM V$SYS_TIME_MODEL
WHERE STAT_NAME IN
(
    'DB time',
    'DB CPU',
    'sql execute elapsed time',
    'parse time elapsed',
    'PL/SQL execution elapsed time'
)
ORDER BY STAT_NAME;

-- 10.2 System wait events

SELECT
    EVENT,
    TOTAL_WAITS,
    ROUND(TIME_WAITED_MICRO / 1000000, 2) AS WAIT_SECONDS,
    AVERAGE_WAIT
FROM V$SYSTEM_EVENT
WHERE WAIT_CLASS <> 'Idle'
ORDER BY TIME_WAITED_MICRO DESC
FETCH FIRST 30 ROWS ONLY;

-- 10.3 Top SQL by elapsed time

SELECT *
FROM
(
    SELECT
        SQL_ID,
        PLAN_HASH_VALUE,
        EXECUTIONS,
        ROUND(ELAPSED_TIME / 1000000, 2) AS ELAPSED_SECONDS,
        ROUND(
            ELAPSED_TIME /
            NULLIF(EXECUTIONS, 0) / 1000000,
            4
        ) AS AVG_ELAPSED_SECONDS,
        BUFFER_GETS,
        DISK_READS,
        ROWS_PROCESSED
    FROM V$SQLSTATS
    WHERE EXECUTIONS > 0
    ORDER BY ELAPSED_TIME DESC
)
WHERE ROWNUM <= 20;

-- 10.4 Top SQL by buffer gets

SELECT *
FROM
(
    SELECT
        SQL_ID,
        PLAN_HASH_VALUE,
        EXECUTIONS,
        BUFFER_GETS,
        DISK_READS,
        ROUND(ELAPSED_TIME / 1000000, 2) AS ELAPSED_SECONDS
    FROM V$SQLSTATS
    WHERE EXECUTIONS > 0
    ORDER BY BUFFER_GETS DESC
)
WHERE ROWNUM <= 20;

-- 10.5 Top SQL by physical reads

SELECT *
FROM
(
    SELECT
        SQL_ID,
        PLAN_HASH_VALUE,
        EXECUTIONS,
        DISK_READS,
        BUFFER_GETS,
        ROUND(ELAPSED_TIME / 1000000, 2) AS ELAPSED_SECONDS
    FROM V$SQLSTATS
    WHERE EXECUTIONS > 0
    ORDER BY DISK_READS DESC
)
WHERE ROWNUM <= 20;

-- 10.6 Active sessions

SELECT
    SID,
    SERIAL#,
    USERNAME,
    STATUS,
    SQL_ID,
    EVENT,
    WAIT_CLASS,
    MACHINE,
    PROGRAM
FROM V$SESSION
WHERE USERNAME IS NOT NULL
  AND STATUS = 'ACTIVE'
ORDER BY USERNAME, SID;

-- 10.7 SGA memory

SELECT
    NAME,
    ROUND(VALUE / 1024 / 1024, 2) AS SIZE_MB
FROM V$SGA;

-- 10.8 PGA statistics

SELECT
    NAME,
    VALUE,
    UNIT
FROM V$PGASTAT
ORDER BY NAME;

-- 10.9 Database buffer cache and shared pool

SELECT
    COMPONENT,
    CURRENT_SIZE / 1024 / 1024 AS CURRENT_SIZE_MB,
    MIN_SIZE / 1024 / 1024 AS MIN_SIZE_MB,
    MAX_SIZE / 1024 / 1024 AS MAX_SIZE_MB
FROM V$SGA_DYNAMIC_COMPONENTS
WHERE CURRENT_SIZE > 0
ORDER BY COMPONENT;

-- 10.10 Performance statistics freshness

SELECT
    OWNER,
    TABLE_NAME,
    NUM_ROWS,
    LAST_ANALYZED,
    STALE_STATS
FROM DBA_TAB_STATISTICS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND OBJECT_TYPE = 'TABLE'
  AND PARTITION_NAME IS NULL
ORDER BY LAST_ANALYZED NULLS FIRST;


-- ============================================================================
-- SECTION 11: APPLICATION CONNECTIVITY VALIDATION
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT SECTION 11 - APPLICATION CONNECTIVITY VALIDATION
PROMPT ============================================================

-- 11.1 Current connection context

SELECT
    SYS_CONTEXT('USERENV','SESSION_USER') AS SESSION_USER,
    SYS_CONTEXT('USERENV','CURRENT_SCHEMA') AS CURRENT_SCHEMA,
    SYS_CONTEXT('USERENV','HOST') AS CLIENT_HOST,
    SYS_CONTEXT('USERENV','IP_ADDRESS') AS CLIENT_IP,
    SYS_CONTEXT('USERENV','SERVICE_NAME') AS SERVICE_NAME,
    SYS_CONTEXT('USERENV','DB_NAME') AS DATABASE_NAME
FROM DUAL;

-- 11.2 Application user account status

SELECT
    USERNAME,
    ACCOUNT_STATUS,
    DEFAULT_TABLESPACE,
    TEMPORARY_TABLESPACE,
    PROFILE,
    CREATED
FROM DBA_USERS
WHERE USERNAME = UPPER('&&APP_USER');

-- 11.3 Application user sessions

SELECT
    USERNAME,
    STATUS,
    MACHINE,
    PROGRAM,
    MODULE,
    SERVICE_NAME,
    COUNT(*) AS SESSION_COUNT
FROM V$SESSION
WHERE USERNAME = UPPER('&&APP_USER')
GROUP BY
    USERNAME,
    STATUS,
    MACHINE,
    PROGRAM,
    MODULE,
    SERVICE_NAME
ORDER BY SESSION_COUNT DESC;

-- 11.4 Application user objects

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&APP_USER')
GROUP BY OWNER, OBJECT_TYPE
ORDER BY OBJECT_TYPE;

-- 11.5 Application user object privileges

SELECT
    GRANTEE,
    OWNER,
    TABLE_NAME,
    PRIVILEGE,
    GRANTABLE
FROM DBA_TAB_PRIVS
WHERE GRANTEE = UPPER('&&APP_USER')
ORDER BY OWNER, TABLE_NAME, PRIVILEGE;

-- 11.6 Database services

SELECT
    NAME,
    NETWORK_NAME,
    PDB
FROM V$SERVICES
ORDER BY NAME;

-- 11.7 Database links

SELECT
    OWNER,
    DB_LINK,
    USERNAME,
    HOST
FROM DBA_DB_LINKS
WHERE OWNER IN
(
    UPPER('&&APP_USER'),
    'PUBLIC'
)
ORDER BY OWNER, DB_LINK;

-- NOTE:
-- SQL connectivity checks do not prove end-to-end application connectivity.
-- Validate DNS, listener/network path, TLS/wallet, connection pool,
-- application credentials, and application transactions separately.


-- ============================================================================
-- SECTION 12: TABLESPACE CAPACITY VALIDATION
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT SECTION 12 - TABLESPACE CAPACITY VALIDATION
PROMPT ============================================================

-- 12.1 Tablespace usage

SELECT
    D.TABLESPACE_NAME,
    ROUND(D.TOTAL_MB, 2) AS TOTAL_MB,
    ROUND(NVL(F.FREE_MB, 0), 2) AS FREE_MB,
    ROUND(D.TOTAL_MB - NVL(F.FREE_MB, 0), 2) AS USED_MB,
    ROUND(
        (D.TOTAL_MB - NVL(F.FREE_MB, 0)) /
        NULLIF(D.TOTAL_MB, 0) * 100,
        2
    ) AS USED_PERCENT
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
  ON F.TABLESPACE_NAME = D.TABLESPACE_NAME
ORDER BY USED_PERCENT DESC;

-- 12.2 Datafile autoextend configuration

SELECT
    TABLESPACE_NAME,
    FILE_NAME,
    ROUND(BYTES / 1024 / 1024, 2) AS CURRENT_SIZE_MB,
    AUTOEXTENSIBLE,
    ROUND(MAXBYTES / 1024 / 1024, 2) AS MAX_SIZE_MB,
    INCREMENT_BY
FROM DBA_DATA_FILES
ORDER BY TABLESPACE_NAME, FILE_NAME;

-- 12.3 Temporary tablespace usage

SELECT
    TABLESPACE_NAME,
    ROUND(SUM(BYTES_USED) / 1024 / 1024, 2) AS USED_MB,
    ROUND(SUM(BYTES_FREE) / 1024 / 1024, 2) AS FREE_MB
FROM V$TEMP_SPACE_HEADER
GROUP BY TABLESPACE_NAME
ORDER BY TABLESPACE_NAME;

-- 12.4 Tablespace inventory

SELECT
    TABLESPACE_NAME,
    STATUS,
    CONTENTS,
    EXTENT_MANAGEMENT,
    SEGMENT_SPACE_MANAGEMENT,
    BIGFILE
FROM DBA_TABLESPACES
ORDER BY TABLESPACE_NAME;

-- 12.5 Largest schema segments

SELECT *
FROM
(
    SELECT
        OWNER,
        SEGMENT_NAME,
        SEGMENT_TYPE,
        TABLESPACE_NAME,
        ROUND(BYTES / 1024 / 1024, 2) AS SIZE_MB
    FROM DBA_SEGMENTS
    WHERE OWNER = UPPER('&&SCHEMA_NAME')
    ORDER BY BYTES DESC
)
WHERE ROWNUM <= 30;


-- ============================================================================
-- SECTION 13: USER PRIVILEGE VALIDATION
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT SECTION 13 - USER PRIVILEGE VALIDATION
PROMPT ============================================================

-- 13.1 User roles

SELECT
    GRANTEE,
    GRANTED_ROLE,
    ADMIN_OPTION,
    DEFAULT_ROLE
FROM DBA_ROLE_PRIVS
WHERE GRANTEE = UPPER('&&APP_USER')
ORDER BY GRANTED_ROLE;

-- 13.2 System privileges

SELECT
    GRANTEE,
    PRIVILEGE,
    ADMIN_OPTION
FROM DBA_SYS_PRIVS
WHERE GRANTEE = UPPER('&&APP_USER')
ORDER BY PRIVILEGE;

-- 13.3 Object privileges

SELECT
    GRANTEE,
    OWNER,
    TABLE_NAME,
    PRIVILEGE,
    GRANTABLE
FROM DBA_TAB_PRIVS
WHERE GRANTEE = UPPER('&&APP_USER')
ORDER BY OWNER, TABLE_NAME, PRIVILEGE;

-- 13.4 Column-level privileges

SELECT
    GRANTEE,
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    PRIVILEGE,
    GRANTABLE
FROM DBA_COL_PRIVS
WHERE GRANTEE = UPPER('&&APP_USER')
ORDER BY OWNER, TABLE_NAME, COLUMN_NAME;

-- 13.5 Role hierarchy

SELECT
    CONNECT_BY_ROOT GRANTEE AS ROOT_GRANTEE,
    GRANTEE,
    GRANTED_ROLE,
    LEVEL AS ROLE_LEVEL
FROM DBA_ROLE_PRIVS
START WITH GRANTEE = UPPER('&&APP_USER')
CONNECT BY NOCYCLE PRIOR GRANTED_ROLE = GRANTEE
ORDER BY ROLE_LEVEL, GRANTED_ROLE;

-- 13.6 User profile

SELECT
    U.USERNAME,
    U.PROFILE,
    P.RESOURCE_NAME,
    P.LIMIT
FROM DBA_USERS U
JOIN DBA_PROFILES P
  ON P.PROFILE = U.PROFILE
WHERE U.USERNAME = UPPER('&&APP_USER')
ORDER BY P.RESOURCE_NAME;


-- ============================================================================
-- SECTION 14: DATABASE JOB VALIDATION
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT SECTION 14 - DATABASE JOB VALIDATION
PROMPT ============================================================

-- 14.1 Scheduler jobs

SELECT
    OWNER,
    JOB_NAME,
    JOB_TYPE,
    JOB_ACTION,
    ENABLED,
    STATE,
    REPEAT_INTERVAL,
    LAST_START_DATE,
    NEXT_RUN_DATE
FROM DBA_SCHEDULER_JOBS
WHERE OWNER = UPPER('&&APP_USER')
ORDER BY JOB_NAME;

-- 14.2 Scheduler job run history

SELECT
    OWNER,
    JOB_NAME,
    STATUS,
    ACTUAL_START_DATE,
    RUN_DURATION,
    ERROR#,
    ADDITIONAL_INFO
FROM DBA_SCHEDULER_JOB_RUN_DETAILS
WHERE OWNER = UPPER('&&APP_USER')
ORDER BY ACTUAL_START_DATE DESC
FETCH FIRST 100 ROWS ONLY;

-- 14.3 Disabled scheduler jobs

SELECT
    OWNER,
    JOB_NAME,
    ENABLED,
    STATE
FROM DBA_SCHEDULER_JOBS
WHERE OWNER = UPPER('&&APP_USER')
  AND ENABLED = 'FALSE'
ORDER BY JOB_NAME;

-- 14.4 Running scheduler jobs

SELECT
    OWNER,
    JOB_NAME,
    SESSION_ID,
    RUNNING_INSTANCE,
    ELAPSED_TIME,
    CPU_USED
FROM DBA_SCHEDULER_RUNNING_JOBS
WHERE OWNER = UPPER('&&APP_USER')
ORDER BY JOB_NAME;

-- 14.5 Legacy DBMS_JOB jobs

SELECT
    SCHEMA_USER,
    JOB,
    LAST_DATE,
    NEXT_DATE,
    BROKEN,
    INTERVAL,
    WHAT
FROM DBA_JOBS
WHERE SCHEMA_USER = UPPER('&&APP_USER')
ORDER BY JOB;

-- 14.6 Failed scheduler jobs in recent history

SELECT
    OWNER,
    JOB_NAME,
    STATUS,
    ACTUAL_START_DATE,
    ERROR#,
    ADDITIONAL_INFO
FROM DBA_SCHEDULER_JOB_RUN_DETAILS
WHERE OWNER = UPPER('&&APP_USER')
  AND STATUS = 'FAILED'
ORDER BY ACTUAL_START_DATE DESC
FETCH FIRST 50 ROWS ONLY;


-- ============================================================================
-- SECTION 15: POST-MIGRATION RECONCILIATION
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT SECTION 15 - POST-MIGRATION RECONCILIATION
PROMPT ============================================================

-- 15.1 Object count reconciliation

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS OBJECT_COUNT,
    SUM(CASE WHEN STATUS = 'VALID' THEN 1 ELSE 0 END)
        AS VALID_OBJECTS,
    SUM(CASE WHEN STATUS = 'INVALID' THEN 1 ELSE 0 END)
        AS INVALID_OBJECTS
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
GROUP BY OWNER, OBJECT_TYPE
ORDER BY OBJECT_TYPE;

-- 15.2 Table count reconciliation

SELECT
    OWNER,
    COUNT(*) AS TOTAL_TABLES
FROM DBA_TABLES
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND NESTED = 'NO'
  AND SECONDARY = 'N'
GROUP BY OWNER;

-- 15.3 Constraint count reconciliation

SELECT
    OWNER,
    CONSTRAINT_TYPE,
    COUNT(*) AS TOTAL_CONSTRAINTS
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
GROUP BY OWNER, CONSTRAINT_TYPE
ORDER BY CONSTRAINT_TYPE;

-- 15.4 Index count reconciliation

SELECT
    TABLE_OWNER,
    COUNT(*) AS TOTAL_INDEXES,
    SUM(CASE WHEN STATUS = 'VALID' THEN 1 ELSE 0 END)
        AS VALID_INDEXES,
    SUM(CASE WHEN STATUS = 'UNUSABLE' THEN 1 ELSE 0 END)
        AS UNUSABLE_INDEXES
FROM DBA_INDEXES
WHERE TABLE_OWNER = UPPER('&&SCHEMA_NAME')
GROUP BY TABLE_OWNER;

-- 15.5 Sequence inventory

SELECT
    SEQUENCE_OWNER,
    COUNT(*) AS TOTAL_SEQUENCES
FROM DBA_SEQUENCES
WHERE SEQUENCE_OWNER = UPPER('&&SCHEMA_NAME')
GROUP BY SEQUENCE_OWNER;

-- 15.6 View inventory

SELECT
    OWNER,
    COUNT(*) AS TOTAL_VIEWS
FROM DBA_VIEWS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
GROUP BY OWNER;

-- 15.7 Materialized view inventory

SELECT
    OWNER,
    MVIEW_NAME,
    CONTAINER_NAME,
    REFRESH_MODE,
    REFRESH_METHOD,
    LAST_REFRESH_TYPE,
    STALENESS
FROM DBA_MVIEWS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY MVIEW_NAME;

-- 15.8 Database links inventory

SELECT
    OWNER,
    COUNT(*) AS TOTAL_DATABASE_LINKS
FROM DBA_DB_LINKS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
GROUP BY OWNER;

-- 15.9 Schema storage summary

SELECT
    OWNER,
    SEGMENT_TYPE,
    COUNT(*) AS SEGMENT_COUNT,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS SIZE_MB
FROM DBA_SEGMENTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
GROUP BY OWNER, SEGMENT_TYPE
ORDER BY SEGMENT_TYPE;

-- 15.10 Final validation exception summary

SELECT
    'INVALID OBJECTS' AS CHECK_NAME,
    COUNT(*) AS EXCEPTION_COUNT
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND STATUS = 'INVALID'

UNION ALL

SELECT
    'DISABLED CONSTRAINTS',
    COUNT(*)
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND STATUS = 'DISABLED'

UNION ALL

SELECT
    'UNVALIDATED CONSTRAINTS',
    COUNT(*)
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND VALIDATED <> 'VALIDATED'

UNION ALL

SELECT
    'UNUSABLE INDEXES',
    COUNT(*)
FROM DBA_INDEXES
WHERE TABLE_OWNER = UPPER('&&SCHEMA_NAME')
  AND STATUS = 'UNUSABLE';

-- ============================================================================
-- FINAL COMPLETION
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT POST-MIGRATION VALIDATION COMPLETED
PROMPT ============================================================

PROMPT
PROMPT REVIEW THE FOLLOWING:
PROMPT
PROMPT 1. Indexes and unusable index partitions.
PROMPT 2. Invalid database objects and compilation errors.
PROMPT 3. LOB inventory and LOB storage.
PROMPT 4. Disabled and unvalidated constraints.
PROMPT 5. Performance metrics and top SQL statements.
PROMPT 6. Application connection and service configuration.
PROMPT 7. Tablespace usage and autoextend settings.
PROMPT 8. Application user roles and privileges.
PROMPT 9. Scheduler and legacy database jobs.
PROMPT 10. Source-versus-target object reconciliation.
PROMPT
PROMPT IMPORTANT:
PROMPT Run on both source and target databases.
PROMPT Save output separately.
PROMPT Compare results before migration acceptance.
PROMPT
PROMPT ============================================================
PROMPT END OF POST-MIGRATION VALIDATION
PROMPT ============================================================

UNDEFINE SCHEMA_NAME
UNDEFINE APP_USER

-- ============================================================================
-- END OF SCRIPT
-- ============================================================================
