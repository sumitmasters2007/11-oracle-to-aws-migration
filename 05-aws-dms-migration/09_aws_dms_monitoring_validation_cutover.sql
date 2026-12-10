- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 09_aws_dms_monitoring_validation_cutover.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/05-aws-dms-migration/09_aws_dms_monitoring_validation_cutover.sql
-- Purpose      : Consolidated monitoring, validation, and cutover assessment for Oracle database migrations using AWS Database Migration Service..
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- IMPORTANT:
--   This script is primarily read-only.
--   It does not start, stop, modify, or restart DMS tasks.
--   AWS DMS task status and CloudWatch metrics are not Oracle database
--   views. Use the AWS CLI commands documented in the relevant sections.
============================================================

SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 220
SET PAGESIZE 100
SET VERIFY OFF
SET FEEDBACK ON
SET TRIMSPOOL ON

DEFINE SOURCE_SCHEMA = PORTAL

PROMPT
PROMPT ================================================================
PROMPT AWS DMS CONSOLIDATED MONITORING AND VALIDATION TOOLKIT
PROMPT ================================================================

-- =====================================================================
-- SECTION 12: DMS REPLICATION TASK STATUS
-- Original File: 12_dms_replication_task_status.sql
-- =====================================================================

PROMPT
PROMPT SECTION 12 - DMS REPLICATION TASK STATUS
PROMPT AWS CLI COMMANDS - EXECUTE OUTSIDE ORACLE SQL

-- AWS CLI:
-- aws dms describe-replication-tasks --region <AWS_REGION>
--
-- For a specific task:
-- aws dms describe-replication-tasks ^
--   --filters Name=replication-task-id,Values=<TASK_ID> ^
--   --region <AWS_REGION>
--
-- Windows CMD uses ^ for line continuation.
-- On Linux/macOS, use backslash (\) instead.
--
-- Important task response fields:
-- Status
-- StopReason
-- MigrationType
-- ReplicationTaskArn
-- ReplicationTaskStats.FullLoadProgressPercent
-- ReplicationTaskStats.TablesLoaded
-- ReplicationTaskStats.TablesLoading
-- ReplicationTaskStats.TablesQueued
-- ReplicationTaskStats.TablesErrored
--
-- Oracle-side database identity:

SELECT
    NAME,
    DBID,
    DATABASE_ROLE,
    OPEN_MODE,
    LOG_MODE,
    FORCE_LOGGING,
    SUPPLEMENTAL_LOG_DATA_MIN
FROM V$DATABASE;

-- Oracle instance status:

SELECT
    INSTANCE_NAME,
    HOST_NAME,
    VERSION,
    STATUS,
    DATABASE_STATUS,
    STARTUP_TIME
FROM V$INSTANCE;

-- Current database activity:

SELECT
    STATUS,
    COUNT(*) AS SESSION_COUNT
FROM V$SESSION
WHERE TYPE = 'USER'
GROUP BY STATUS
ORDER BY STATUS;

-- Active user sessions:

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
-- SECTION 13: DMS REPLICATION LAG MONITORING
-- Original File: 13_dms_replication_lag_monitoring.sql
-- =====================================================================

PROMPT
PROMPT SECTION 13 - DMS REPLICATION LAG MONITORING

-- AWS DMS CDC latency is monitored using CloudWatch.
--
-- Important metrics:
--   CDCLatencySource
--   CDCLatencyTarget
--
-- These metrics are not directly available from Oracle V$ views.
--
-- Example AWS CLI command:
--
-- aws cloudwatch get-metric-statistics ^
--   --namespace AWS/DMS ^
--   --metric-name CDCLatencySource ^
--   --dimensions Name=ReplicationTaskIdentifier,Value=<TASK_ID> ^
--   --start-time <UTC_START_TIME> ^
--   --end-time <UTC_END_TIME> ^
--   --period 300 ^
--   --statistics Average Maximum ^
--   --region <AWS_REGION>
--
-- Repeat with:
--   --metric-name CDCLatencyTarget
--
-- Check AWS DMS task state:
--
-- aws dms describe-replication-tasks ^
--   --filters Name=replication-task-id,Values=<TASK_ID> ^
--   --region <AWS_REGION>
--
-- Oracle archive generation by hour:

SELECT
    TRUNC(COMPLETION_TIME, 'HH24') AS ARCHIVE_HOUR,
    COUNT(*) AS ARCHIVE_LOG_COUNT,
    ROUND(SUM(BLOCKS * BLOCK_SIZE) / 1024 / 1024, 2)
        AS ARCHIVE_SIZE_MB
FROM V$ARCHIVED_LOG
WHERE COMPLETION_TIME >= SYSDATE - 1
  AND ARCHIVED = 'YES'
GROUP BY TRUNC(COMPLETION_TIME, 'HH24')
ORDER BY ARCHIVE_HOUR;

-- Current archive destination status:

SELECT
    DEST_ID,
    STATUS,
    TARGET,
    DESTINATION,
    ERROR,
    TRANSMIT_MODE,
    VALID_TYPE,
    VALID_ROLE
FROM V$ARCHIVE_DEST_STATUS
WHERE STATUS <> 'INACTIVE'
ORDER BY DEST_ID;

-- Current redo log configuration:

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

-- Recent archive log activity:

SELECT
    THREAD#,
    SEQUENCE#,
    FIRST_TIME,
    NEXT_TIME,
    BLOCKS,
    BLOCK_SIZE,
    ROUND(BLOCKS * BLOCK_SIZE / 1024 / 1024, 2) AS SIZE_MB
FROM V$ARCHIVED_LOG
WHERE FIRST_TIME >= SYSDATE - 1
ORDER BY FIRST_TIME DESC;

-- Note:
-- Archive generation is not equivalent to DMS CDC lag.
-- Use CloudWatch latency metrics to evaluate DMS replication delay.

-- =====================================================================
-- SECTION 14: DMS TABLE STATISTICS
-- Original File: 14_dms_table_statistics.sql
-- =====================================================================

PROMPT
PROMPT SECTION 14 - DMS TABLE STATISTICS

-- AWS DMS table-level statistics:
--
-- aws dms describe-table-statistics ^
--   --replication-task-arn <TASK_ARN> ^
--   --region <AWS_REGION>
--
-- The response can include:
--   SchemaName
--   TableName
--   TableState
--   FullLoadRows
--   FullLoadStartTime
--   FullLoadEndTime
--   Inserts
--   Updates
--   Deletes
--   ValidationState
--   ValidationFailedRecords
--   ValidationPendingRecords
--
-- Oracle source table statistics:

SELECT
    OWNER,
    TABLE_NAME,
    NUM_ROWS,
    BLOCKS,
    AVG_ROW_LEN,
    LAST_ANALYZED,
    PARTITIONED,
    TEMPORARY
FROM DBA_TABLES
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
ORDER BY NUM_ROWS DESC NULLS LAST;

-- Table segment sizes:

SELECT
    OWNER,
    SEGMENT_NAME AS TABLE_NAME,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS SIZE_MB,
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2) AS SIZE_GB
FROM DBA_SEGMENTS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND SEGMENT_TYPE IN (
      'TABLE',
      'TABLE PARTITION',
      'TABLE SUBPARTITION'
  )
GROUP BY OWNER, SEGMENT_NAME
ORDER BY SUM(BYTES) DESC;

-- Index sizes:

SELECT
    OWNER,
    SEGMENT_NAME AS INDEX_NAME,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS SIZE_MB
FROM DBA_SEGMENTS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND SEGMENT_TYPE IN (
      'INDEX',
      'INDEX PARTITION',
      'INDEX SUBPARTITION'
  )
GROUP BY OWNER, SEGMENT_NAME
ORDER BY SUM(BYTES) DESC;

-- Table row counts from optimizer statistics.
-- NUM_ROWS is approximate/stale when statistics are not current.

SELECT
    OWNER,
    TABLE_NAME,
    NUM_ROWS,
    LAST_ANALYZED,
    STALE_STATS
FROM DBA_TAB_STATISTICS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND OBJECT_TYPE = 'TABLE'
ORDER BY NUM_ROWS DESC NULLS LAST;

-- DMS table selection inventory:

SELECT
    OWNER,
    TABLE_NAME,
    TABLESPACE_NAME,
    NUM_ROWS,
    LAST_ANALYZED
FROM DBA_TABLES
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
ORDER BY TABLE_NAME;

-- =====================================================================
-- SECTION 15: DMS VALIDATION ASSESSMENT
-- Original File: 15_dms_validation_assessment.sql
-- =====================================================================

PROMPT
PROMPT SECTION 15 - DMS VALIDATION ASSESSMENT

-- DMS validation status is available through AWS DMS table statistics.
--
-- AWS CLI:
--
-- aws dms describe-table-statistics ^
--   --replication-task-arn <TASK_ARN> ^
--   --region <AWS_REGION>
--
-- Review validation-related response fields:
--   ValidationState
--   ValidationFailedRecords
--   ValidationPendingRecords
--   ValidationSuspendedRecords
--   ValidationStateDetails
--
-- Oracle source primary key inventory:

SELECT
    C.OWNER,
    C.TABLE_NAME,
    C.CONSTRAINT_NAME,
    LISTAGG(CC.COLUMN_NAME, ', ')
        WITHIN GROUP (ORDER BY CC.POSITION) AS PRIMARY_KEY_COLUMNS,
    C.STATUS,
    C.VALIDATED
FROM DBA_CONSTRAINTS C
JOIN DBA_CONS_COLUMNS CC
  ON C.OWNER = CC.OWNER
 AND C.CONSTRAINT_NAME = CC.CONSTRAINT_NAME
 AND C.TABLE_NAME = CC.TABLE_NAME
WHERE C.OWNER = UPPER('&&SOURCE_SCHEMA')
  AND C.CONSTRAINT_TYPE = 'P'
GROUP BY
    C.OWNER,
    C.TABLE_NAME,
    C.CONSTRAINT_NAME,
    C.STATUS,
    C.VALIDATED
ORDER BY C.TABLE_NAME;

-- Tables without a primary key:

SELECT
    T.OWNER,
    T.TABLE_NAME
FROM DBA_TABLES T
WHERE T.OWNER = UPPER('&&SOURCE_SCHEMA')
  AND NOT EXISTS (
      SELECT 1
      FROM DBA_CONSTRAINTS C
      WHERE C.OWNER = T.OWNER
        AND C.TABLE_NAME = T.TABLE_NAME
        AND C.CONSTRAINT_TYPE = 'P'
  )
ORDER BY T.TABLE_NAME;

-- Disabled or unvalidated constraints:

SELECT
    OWNER,
    TABLE_NAME,
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE,
    STATUS,
    VALIDATED
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND (STATUS <> 'ENABLED' OR VALIDATED <> 'VALIDATED')
ORDER BY TABLE_NAME, CONSTRAINT_NAME;

-- Column metadata inventory:

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_ID,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_LENGTH,
    DATA_PRECISION,
    DATA_SCALE,
    NULLABLE
FROM DBA_TAB_COLUMNS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
ORDER BY TABLE_NAME, COLUMN_ID;

-- Generate row-count SQL for source/target comparison.
-- Execute the generated statements separately against each database.
-- This does not execute COUNT(*) automatically.

SELECT
    'SELECT ''' || TABLE_NAME ||
    ''' AS TABLE_NAME, COUNT(*) AS ROW_COUNT FROM "' ||
    OWNER || '"."' || TABLE_NAME || '";' AS GENERATED_SQL
FROM DBA_TABLES
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND NESTED = 'NO'
  AND SECONDARY = 'N'
ORDER BY TABLE_NAME;

-- Validation reminder:
-- Compare source and target row counts using consistent snapshots or
-- a controlled migration window. Concurrent DML can cause differences.
-- Row counts alone do not prove that column values match.

-- =====================================================================
-- SECTION 16: DMS ERROR MONITORING
-- Original File: 16_dms_error_monitoring.sql
-- =====================================================================

PROMPT
PROMPT SECTION 16 - DMS ERROR MONITORING

-- AWS DMS task status and error details:
--
-- aws dms describe-replication-tasks ^
--   --filters Name=replication-task-id,Values=<TASK_ID> ^
--   --region <AWS_REGION>
--
-- DMS task logs are available in CloudWatch Logs when task logging
-- is configured. Review the task's CloudWatch log group and log streams.
--
-- Oracle invalid objects:

SELECT
    OWNER,
    OBJECT_TYPE,
    OBJECT_NAME,
    STATUS
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND STATUS <> 'VALID'
ORDER BY OBJECT_TYPE, OBJECT_NAME;

-- Oracle compilation errors:

SELECT
    OWNER,
    NAME,
    TYPE,
    LINE,
    POSITION,
    TEXT
FROM DBA_ERRORS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
ORDER BY NAME, SEQUENCE;

-- Disabled triggers:

SELECT
    OWNER,
    TRIGGER_NAME,
    TABLE_NAME,
    STATUS,
    TRIGGERING_EVENT
FROM DBA_TRIGGERS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND STATUS <> 'ENABLED'
ORDER BY TABLE_NAME, TRIGGER_NAME;

-- Unusable indexes:

SELECT
    OWNER,
    INDEX_NAME,
    TABLE_NAME,
    STATUS,
    UNIQUENESS
FROM DBA_INDEXES
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND STATUS <> 'VALID'
ORDER BY TABLE_NAME, INDEX_NAME;

-- Unusable index partitions:

SELECT
    INDEX_OWNER,
    INDEX_NAME,
    PARTITION_NAME,
    STATUS
FROM DBA_IND_PARTITIONS
WHERE INDEX_OWNER = UPPER('&&SOURCE_SCHEMA')
  AND STATUS <> 'USABLE'
ORDER BY INDEX_NAME, PARTITION_NAME;

-- Tables with logging disabled:

SELECT
    OWNER,
    TABLE_NAME,
    LOGGING
FROM DBA_TABLES
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND LOGGING = 'NO'
ORDER BY TABLE_NAME;

-- =====================================================================
-- SECTION 17: LARGE TABLE MIGRATION ASSESSMENT
-- Original File: 17_dms_large_table_migration.sql
-- =====================================================================

PROMPT
PROMPT SECTION 17 - LARGE TABLE MIGRATION ASSESSMENT

-- Identify large tables using allocated segment size.
-- Threshold below is 1 GB; adjust as required.

SELECT
    S.OWNER,
    S.SEGMENT_NAME AS TABLE_NAME,
    ROUND(SUM(S.BYTES) / 1024 / 1024, 2) AS SIZE_MB,
    ROUND(SUM(S.BYTES) / 1024 / 1024 / 1024, 2) AS SIZE_GB,
    T.NUM_ROWS,
    T.LAST_ANALYZED,
    T.PARTITIONED
FROM DBA_SEGMENTS S
JOIN DBA_TABLES T
  ON T.OWNER = S.OWNER
 AND T.TABLE_NAME = S.SEGMENT_NAME
WHERE S.OWNER = UPPER('&&SOURCE_SCHEMA')
  AND S.SEGMENT_TYPE IN (
      'TABLE',
      'TABLE PARTITION',
      'TABLE SUBPARTITION'
  )
GROUP BY
    S.OWNER,
    S.SEGMENT_NAME,
    T.NUM_ROWS,
    T.LAST_ANALYZED,
    T.PARTITIONED
HAVING SUM(S.BYTES) >= 1024 * 1024 * 1024
ORDER BY SUM(S.BYTES) DESC;

-- Partitioned table inventory:

SELECT
    OWNER,
    TABLE_NAME,
    PARTITIONING_TYPE,
    SUBPARTITIONING_TYPE,
    PARTITION_COUNT,
    STATUS
FROM DBA_PART_TABLES
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
ORDER BY TABLE_NAME;

-- Partition size inventory:

SELECT
    OWNER,
    SEGMENT_NAME AS TABLE_NAME,
    PARTITION_NAME,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS PARTITION_SIZE_MB
FROM DBA_SEGMENTS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND SEGMENT_TYPE IN (
      'TABLE PARTITION',
      'TABLE SUBPARTITION'
  )
GROUP BY OWNER, SEGMENT_NAME, PARTITION_NAME
ORDER BY SUM(BYTES) DESC;

-- Tables with stale or missing statistics:

SELECT
    OWNER,
    TABLE_NAME,
    NUM_ROWS,
    LAST_ANALYZED,
    STALE_STATS
FROM DBA_TAB_STATISTICS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND OBJECT_TYPE = 'TABLE'
  AND (STALE_STATS = 'YES' OR LAST_ANALYZED IS NULL)
ORDER BY TABLE_NAME;

-- Large-table planning considerations:
--   1. Evaluate full-load parallelism.
--   2. Evaluate table partitioning and source read performance.
--   3. Evaluate target storage and write throughput.
--   4. Review indexes and constraints on the target.
--   5. Monitor DMS table-level load state.
--   6. Consider a separate task for exceptionally large tables.
--   7. Validate CDC behavior while full load is running.
--
-- Do not assume that increasing parallel-load settings always improves
-- throughput. Test against the actual source, target, and replication
-- capacity.

-- =====================================================================
-- SECTION 18: LOB MIGRATION ASSESSMENT
-- Original File: 18_dms_lob_migration_assessment.sql
-- =====================================================================

PROMPT
PROMPT SECTION 18 - LOB MIGRATION ASSESSMENT

-- LOB column inventory:

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    SEGMENT_NAME,
    INDEX_NAME,
    TABLESPACE_NAME,
    SECUREFILE,
    IN_ROW,
    CHUNK,
    CACHE,
    LOGGING,
    DEDUPLICATION,
    COMPRESSION
FROM DBA_LOBS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
ORDER BY TABLE_NAME, COLUMN_NAME;

-- LOB segment allocation:

SELECT
    OWNER,
    SEGMENT_NAME,
    SEGMENT_TYPE,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS SIZE_MB,
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2) AS SIZE_GB
FROM DBA_SEGMENTS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND SEGMENT_TYPE IN (
      'LOBSEGMENT',
      'LOBINDEX',
      'LOB PARTITION',
      'LOB SUBPARTITION'
  )
GROUP BY OWNER, SEGMENT_NAME, SEGMENT_TYPE
ORDER BY SUM(BYTES) DESC;

-- Tables containing LOB columns:

SELECT DISTINCT
    OWNER,
    TABLE_NAME
FROM DBA_LOBS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
ORDER BY TABLE_NAME;

-- LOB data types:

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_LENGTH
FROM DBA_TAB_COLUMNS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND DATA_TYPE IN (
      'BLOB',
      'CLOB',
      'NCLOB',
      'BFILE'
  )
ORDER BY TABLE_NAME, COLUMN_ID;

-- LOB migration planning:
--   1. Identify BLOB, CLOB, and NCLOB columns.
--   2. Review DMS LOB mode and task settings.
--   3. Review maximum and typical LOB sizes.
--   4. Test full LOB versus limited LOB mode where applicable.
--   5. Check target datatype compatibility.
--   6. Validate representative LOB values after migration.
--
-- BFILE is an external-file locator, not an ordinary in-database LOB.
-- It requires a separate migration design.
--
-- The dictionary metadata above does not calculate the exact maximum
-- payload size for every LOB value.

-- =====================================================================
-- SECTION 19: CUTOVER READINESS ASSESSMENT
-- Original File: 19_dms_cutover_readiness.sql
-- =====================================================================

PROMPT
PROMPT SECTION 19 - CUTOVER READINESS ASSESSMENT

-- Current active user sessions:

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

-- Active database transactions:

SELECT
    S.SID,
    S.SERIAL#,
    S.USERNAME,
    S.STATUS,
    T.START_TIME,
    T.USED_UBLK,
    T.USED_UREC
FROM V$TRANSACTION T
JOIN V$SESSION S
  ON S.TADDR = T.ADDR
ORDER BY T.START_TIME;

-- Invalid objects in migration schema:

SELECT
    OBJECT_TYPE,
    COUNT(*) AS INVALID_OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND STATUS <> 'VALID'
GROUP BY OBJECT_TYPE
ORDER BY OBJECT_TYPE;

-- Disabled constraints:

SELECT
    TABLE_NAME,
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE,
    STATUS,
    VALIDATED
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND STATUS <> 'ENABLED'
ORDER BY TABLE_NAME;

-- Disabled triggers:

SELECT
    TABLE_NAME,
    TRIGGER_NAME,
    STATUS
FROM DBA_TRIGGERS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND STATUS <> 'ENABLED'
ORDER BY TABLE_NAME;

-- Unusable indexes:

SELECT
    TABLE_NAME,
    INDEX_NAME,
    STATUS
FROM DBA_INDEXES
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND STATUS <> 'VALID'
ORDER BY TABLE_NAME;

-- Database logging and supplemental logging:

SELECT
    NAME,
    LOG_MODE,
    FORCE_LOGGING,
    SUPPLEMENTAL_LOG_DATA_MIN,
    SUPPLEMENTAL_LOG_DATA_PK,
    SUPPLEMENTAL_LOG_DATA_UI,
    SUPPLEMENTAL_LOG_DATA_ALL
FROM V$DATABASE;

-- Tablespace free space:

SELECT
    TABLESPACE_NAME,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS FREE_MB
FROM DBA_FREE_SPACE
GROUP BY TABLESPACE_NAME
ORDER BY TABLESPACE_NAME;

-- Cutover checklist - manual confirmation required:
--
-- [ ] DMS task is in the expected state.
-- [ ] Full load has completed.
-- [ ] CDC is running and lag is within the approved threshold.
-- [ ] DMS table statistics have been reviewed.
-- [ ] Validation failures have been resolved or accepted.
-- [ ] Source application writes have been stopped or controlled.
-- [ ] Final CDC changes have been applied.
-- [ ] Target database is available to the application.
-- [ ] Application connectivity has been tested.
-- [ ] Business owners have approved cutover.
-- [ ] Rollback plan has been reviewed.
--
-- Do not use this script to stop application services or DMS tasks.
-- Those actions require an approved operational change procedure.

-- =====================================================================
-- SECTION 20: POST-MIGRATION VALIDATION
-- Original File: 20_dms_post_migration_validation.sql
-- =====================================================================

PROMPT
PROMPT SECTION 20 - POST-MIGRATION VALIDATION

-- Target schema object inventory:

SELECT
    OBJECT_TYPE,
    STATUS,
    COUNT(*) AS OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
GROUP BY OBJECT_TYPE, STATUS
ORDER BY OBJECT_TYPE, STATUS;

-- Target table inventory:

SELECT
    OWNER,
    TABLE_NAME,
    NUM_ROWS,
    LAST_ANALYZED,
    PARTITIONED
FROM DBA_TABLES
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
ORDER BY TABLE_NAME;

-- Target invalid objects:

SELECT
    OBJECT_TYPE,
    OBJECT_NAME,
    STATUS
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND STATUS <> 'VALID'
ORDER BY OBJECT_TYPE, OBJECT_NAME;

-- Target invalid object compilation errors:

SELECT
    NAME,
    TYPE,
    LINE,
    POSITION,
    TEXT
FROM DBA_ERRORS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
ORDER BY NAME, SEQUENCE;

-- Target constraint validation:

SELECT
    CONSTRAINT_TYPE,
    STATUS,
    VALIDATED,
    COUNT(*) AS CONSTRAINT_COUNT
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
GROUP BY CONSTRAINT_TYPE, STATUS, VALIDATED
ORDER BY CONSTRAINT_TYPE, STATUS, VALIDATED;

-- Target index validation:

SELECT
    STATUS,
    COUNT(*) AS INDEX_COUNT
FROM DBA_INDEXES
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
GROUP BY STATUS
ORDER BY STATUS;

-- Target LOB inventory:

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    SECUREFILE,
    IN_ROW,
    CHUNK
FROM DBA_LOBS
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
ORDER BY TABLE_NAME, COLUMN_NAME;

-- Generate target row-count SQL:
-- Run against the target database and compare the output with source
-- counts captured before cutover.

SELECT
    'SELECT ''' || TABLE_NAME ||
    ''' AS TABLE_NAME, COUNT(*) AS ROW_COUNT FROM "' ||
    OWNER || '"."' || TABLE_NAME || '";' AS GENERATED_SQL
FROM DBA_TABLES
WHERE OWNER = UPPER('&&SOURCE_SCHEMA')
  AND NESTED = 'NO'
  AND SECONDARY = 'N'
ORDER BY TABLE_NAME;

-- Post-migration review:
--
-- 1. Compare table counts between source and target.
-- 2. Compare critical business totals and control totals.
-- 3. Validate primary keys, unique constraints, and foreign keys.
-- 4. Validate LOB values and representative large records.
-- 5. Validate indexes and object compilation.
-- 6. Run application smoke tests.
-- 7. Validate application connectivity and permissions.
-- 8. Review performance of important SQL statements.
-- 9. Confirm that scheduled jobs and integrations are operational.
-- 10. Obtain business sign-off.

-- =====================================================================
-- END OF CONSOLIDATED SCRIPT
-- =====================================================================

PROMPT
PROMPT ================================================================
PROMPT AWS DMS CONSOLIDATED ASSESSMENT COMPLETED
PROMPT ================================================================
PROMPT
PROMPT Review all query results before approving migration cutover.
PROMPT AWS CLI and CloudWatch checks must be executed separately.
PROMPT
