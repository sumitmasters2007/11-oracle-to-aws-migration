-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 02_database_configuration_baseline.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/03-performance-baseline/02_database_configuration_baseline.sql
-- Purpose      : Capture Oracle database configuration baseline
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Description  :
-- Collects key database, instance, initialization parameter,
-- memory, optimizer, parallel execution, NLS, redo, and
-- RAC configuration details for migration planning.
-- ============================================================


SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 500
SET LINESIZE 250
SET TRIMSPOOL ON
SET TAB OFF
SET NUMWIDTH 15

COLUMN NAME          FORMAT A40
COLUMN DISPLAY_VALUE FORMAT A45
COLUMN VALUE         FORMAT A45
COLUMN DESCRIPTION   FORMAT A70
COLUMN PROPERTY_NAME FORMAT A35
COLUMN PROPERTY_VALUE FORMAT A60
COLUMN PARAMETER     FORMAT A35
COLUMN INSTANCE_NAME FORMAT A20
COLUMN HOST_NAME     FORMAT A40
COLUMN DATABASE_ROLE FORMAT A20
COLUMN OPEN_MODE     FORMAT A20

PROMPT
PROMPT ============================================================
PROMPT ORACLE DATABASE CONFIGURATION BASELINE
PROMPT ============================================================

PROMPT
PROMPT 1. DATABASE CONFIGURATION
PROMPT ============================================================

SELECT
    NAME,
    DBID,
    DB_UNIQUE_NAME,
    DATABASE_ROLE,
    OPEN_MODE,
    LOG_MODE,
    FORCE_LOGGING,
    FLASHBACK_ON,
    PROTECTION_MODE,
    PLATFORM_NAME,
    CDB
FROM V$DATABASE;

PROMPT
PROMPT 2. INSTANCE CONFIGURATION
PROMPT ============================================================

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

PROMPT
PROMPT 3. IMPORTANT INITIALIZATION PARAMETERS
PROMPT ============================================================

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
    'instance_name',
    'service_names',
    'db_block_size',
    'db_files',
    'control_files',
    'processes',
    'sessions',
    'transactions',
    'open_cursors',
    'cursor_sharing',
    'optimizer_mode',
    'optimizer_features_enable',
    'optimizer_dynamic_sampling',
    'statistics_level',
    'db_file_multiblock_read_count',
    'filesystemio_options',
    'disk_asynch_io',
    'cluster_database',
    'cluster_interconnects',
    'thread',
    'undo_management',
    'undo_tablespace',
    'undo_retention',
    'job_queue_processes',
    'resource_manager_plan',
    'audit_trail',
    'remote_login_passwordfile',
    'enable_ddl_logging',
    'db_lost_write_protect'
)
ORDER BY NAME;

PROMPT
PROMPT 4. MEMORY CONFIGURATION PARAMETERS
PROMPT ============================================================

SELECT
    NAME,
    DISPLAY_VALUE,
    ISDEFAULT,
    ISSYS_MODIFIABLE
FROM V$SYSTEM_PARAMETER
WHERE NAME IN (
    'memory_target',
    'memory_max_target',
    'sga_target',
    'sga_max_size',
    'pga_aggregate_target',
    'pga_aggregate_limit',
    'db_cache_size',
    'shared_pool_size',
    'large_pool_size',
    'java_pool_size',
    'streams_pool_size',
    'log_buffer',
    'use_large_pages',
    'pre_page_sga'
)
ORDER BY NAME;

PROMPT
PROMPT 5. OPTIMIZER CONFIGURATION
PROMPT ============================================================

SELECT
    NAME,
    DISPLAY_VALUE,
    ISDEFAULT,
    ISMODIFIED
FROM V$SYSTEM_PARAMETER
WHERE NAME IN (
    'optimizer_mode',
    'optimizer_features_enable',
    'optimizer_dynamic_sampling',
    'optimizer_index_cost_adj',
    'optimizer_index_caching',
    'optimizer_adaptive_plans',
    'optimizer_adaptive_statistics',
    'cursor_sharing',
    'cursor_space_for_time',
    'statistics_level',
    'parallel_degree_policy',
    'parallel_min_time_threshold'
)
ORDER BY NAME;

PROMPT
PROMPT 6. PARALLEL EXECUTION CONFIGURATION
PROMPT ============================================================

SELECT
    NAME,
    DISPLAY_VALUE,
    ISDEFAULT,
    ISSYS_MODIFIABLE
FROM V$SYSTEM_PARAMETER
WHERE NAME IN (
    'parallel_degree_policy',
    'parallel_degree_limit',
    'parallel_max_servers',
    'parallel_min_servers',
    'parallel_servers_target',
    'parallel_threads_per_cpu',
    'parallel_execution_message_size',
    'parallel_force_local',
    'cpu_count'
)
ORDER BY NAME;

PROMPT
PROMPT 7. REDO AND ARCHIVING CONFIGURATION
PROMPT ============================================================

SELECT
    NAME,
    DISPLAY_VALUE,
    ISDEFAULT
FROM V$SYSTEM_PARAMETER
WHERE NAME IN (
    'log_archive_format',
    'log_archive_max_processes',
    'archive_lag_target',
    'fast_start_mttr_target',
    'db_recovery_file_dest_size',
    'standby_file_management',
    'log_buffer'
)
ORDER BY NAME;

PROMPT
PROMPT 8. REDO LOG GROUP CONFIGURATION
PROMPT ============================================================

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
PROMPT 9. CONTROL FILE CONFIGURATION
PROMPT ============================================================

SELECT
    STATUS,
    NAME,
    IS_RECOVERY_DEST_FILE
FROM V$CONTROLFILE
ORDER BY NAME;

PROMPT
PROMPT 10. NLS DATABASE CONFIGURATION
PROMPT ============================================================

SELECT
    PARAMETER,
    VALUE
FROM NLS_DATABASE_PARAMETERS
ORDER BY PARAMETER;

PROMPT
PROMPT 11. DATABASE CHARACTER SET AND NATIONAL CHARACTER SET
PROMPT ============================================================

SELECT
    PARAMETER,
    VALUE
FROM NLS_DATABASE_PARAMETERS
WHERE PARAMETER IN (
    'NLS_CHARACTERSET',
    'NLS_NCHAR_CHARACTERSET',
    'NLS_LENGTH_SEMANTICS',
    'NLS_COMP',
    'NLS_SORT',
    'NLS_TERRITORY',
    'NLS_LANGUAGE'
)
ORDER BY PARAMETER;

PROMPT
PROMPT 12. DATABASE TIME ZONE CONFIGURATION
PROMPT ============================================================

SELECT
    DBTIMEZONE,
    SESSIONTIMEZONE
FROM DUAL;

SELECT
    FILENAME,
    VERSION
FROM V$TIMEZONE_FILE;

PROMPT
PROMPT 13. DATABASE PROPERTIES
PROMPT ============================================================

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
    'DST_SECONDARY_TT_VERSION',
    'DST_UPGRADE_STATE'
)
ORDER BY PROPERTY_NAME;

PROMPT
PROMPT 14. SPFILE CONFIGURATION - SELECTED PARAMETERS
PROMPT ============================================================

SELECT
    SID,
    NAME,
    DISPLAY_VALUE,
    ISSPECIFIED,
    UPDATE_COMMENT
FROM V$SPPARAMETER
WHERE NAME IN (
    'compatible',
    'processes',
    'sessions',
    'open_cursors',
    'sga_target',
    'sga_max_size',
    'pga_aggregate_target',
    'pga_aggregate_limit',
    'memory_target',
    'memory_max_target',
    'db_block_size',
    'db_files',
    'cluster_database',
    'parallel_degree_policy',
    'parallel_max_servers',
    'undo_tablespace',
    'undo_retention',
    'job_queue_processes'
)
ORDER BY NAME, SID;

PROMPT
PROMPT 15. RAC / CLUSTER CONFIGURATION
PROMPT ============================================================

SELECT
    INSTANCE_NUMBER,
    INSTANCE_NAME,
    HOST_NAME,
    THREAD#,
    PARALLEL,
    STATUS
FROM V$INSTANCE;

SELECT
    NAME,
    DISPLAY_VALUE
FROM V$SYSTEM_PARAMETER
WHERE NAME IN (
    'cluster_database',
    'cluster_database_instances',
    'instance_number',
    'instance_name',
    'thread',
    'cluster_interconnects'
)
ORDER BY NAME;

PROMPT
PROMPT 16. DATABASE OPTIONS CONFIGURATION
PROMPT ============================================================

SELECT
    PARAMETER,
    VALUE
FROM V$OPTION
ORDER BY PARAMETER;

PROMPT
PROMPT 17. CONFIGURATION COLLECTION TIMESTAMP
PROMPT ============================================================

SELECT
    SYSTIMESTAMP AS COLLECTION_TIMESTAMP,
    SYS_CONTEXT('USERENV', 'DB_NAME') AS CONNECTED_DATABASE,
    SYS_CONTEXT('USERENV', 'INSTANCE_NAME') AS CONNECTED_INSTANCE,
    SYS_CONTEXT('USERENV', 'CON_NAME') AS CONTAINER_NAME,
    SYS_CONTEXT('USERENV', 'SESSION_USER') AS EXECUTION_USER
FROM DUAL;

PROMPT
PROMPT ============================================================
PROMPT DATABASE CONFIGURATION BASELINE COLLECTION COMPLETED
PROMPT ============================================================

SET VERIFY ON
