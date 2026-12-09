-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : database_features_assessment.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/01-source-assessment/database_features_assessment.sql
-- Purpose      : Assess Oracle database features for AWS migration
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access
-- Important: DBA_FEATURE_USAGE_STATISTICS is an Oracle usage indicator, not definitive proof that a feature is licensed or currently required. Validate licensing -- separately.
-- ============================================================


SET PAGESIZE 100
SET LINESIZE 240
SET FEEDBACK ON
SET VERIFY OFF
SET TRIMSPOOL ON

COLUMN FEATURE_NAME FORMAT A40
COLUMN CURRENT_VALUE FORMAT A20
COLUMN DESCRIPTION FORMAT A70
COLUMN PARAMETER FORMAT A35
COLUMN VALUE FORMAT A40
COLUMN COMP_NAME FORMAT A45
COLUMN STATUS FORMAT A15
COLUMN VERSION FORMAT A20
COLUMN PROPERTY_NAME FORMAT A40
COLUMN PROPERTY_VALUE FORMAT A50

SPOOL database_features_assessment.lst

PROMPT ============================================================
PROMPT 1. DATABASE INSTALLED COMPONENTS
PROMPT ============================================================

SELECT
    COMP_ID,
    COMP_NAME,
    VERSION,
    STATUS
FROM DBA_REGISTRY
ORDER BY COMP_NAME;

PROMPT
PROMPT ============================================================
PROMPT 2. DATABASE FEATURE USAGE
PROMPT ============================================================

SELECT
    NAME AS FEATURE_NAME,
    DETECTED_USAGES,
    CURRENTLY_USED,
    FIRST_USAGE_DATE,
    LAST_USAGE_DATE
FROM DBA_FEATURE_USAGE_STATISTICS
WHERE DETECTED_USAGES > 0
ORDER BY NAME;

PROMPT
PROMPT ============================================================
PROMPT 3. DATABASE CONFIGURATION FEATURES
PROMPT ============================================================

SELECT
    NAME AS PARAMETER,
    VALUE
FROM V$PARAMETER
WHERE NAME IN (
    'compatible',
    'db_block_size',
    'max_string_size',
    'enable_pluggable_database',
    'parallel_degree_policy',
    'optimizer_mode',
    'optimizer_features_enable',
    'audit_trail',
    'undo_management',
    'filesystemio_options',
    'db_securefile',
    'db_recovery_file_dest'
)
ORDER BY NAME;

PROMPT
PROMPT ============================================================
PROMPT 4. DATABASE ARCHITECTURE
PROMPT ============================================================

SELECT
    NAME,
    CDB,
    DATABASE_ROLE,
    OPEN_MODE,
    LOG_MODE,
    FORCE_LOGGING,
    FLASHBACK_ON
FROM V$DATABASE;

PROMPT
PROMPT ============================================================
PROMPT 5. PLUGGABLE DATABASE INVENTORY
PROMPT ============================================================

SELECT
    CON_ID,
    NAME,
    OPEN_MODE,
    RESTRICTED,
    TOTAL_SIZE
FROM V$PDBS
ORDER BY CON_ID;

PROMPT
PROMPT ============================================================
PROMPT 6. PARTITIONING FEATURE USAGE
PROMPT ============================================================

SELECT
    OWNER,
    COUNT(*) AS PARTITIONED_TABLES
FROM DBA_PART_TABLES
GROUP BY OWNER
ORDER BY PARTITIONED_TABLES DESC;

PROMPT
PROMPT ============================================================
PROMPT 7. MATERIALIZED VIEW INVENTORY
PROMPT ============================================================

SELECT
    OWNER,
    COUNT(*) AS MATERIALIZED_VIEW_COUNT
FROM DBA_MVIEWS
GROUP BY OWNER
ORDER BY MATERIALIZED_VIEW_COUNT DESC;

PROMPT
PROMPT ============================================================
PROMPT 8. DATABASE JOBS INVENTORY
PROMPT ============================================================

SELECT
    OWNER,
    COUNT(*) AS SCHEDULER_JOB_COUNT,
    SUM(CASE WHEN ENABLED = 'TRUE'
             THEN 1 ELSE 0 END) AS ENABLED_JOBS
FROM DBA_SCHEDULER_JOBS
GROUP BY OWNER
ORDER BY SCHEDULER_JOB_COUNT DESC;

PROMPT
PROMPT ============================================================
PROMPT 9. DATABASE LINK INVENTORY
PROMPT ============================================================

SELECT
    OWNER,
    COUNT(*) AS DATABASE_LINK_COUNT
FROM DBA_DB_LINKS
GROUP BY OWNER
ORDER BY DATABASE_LINK_COUNT DESC;

PROMPT
PROMPT ============================================================
PROMPT 10. EXTERNAL TABLE INVENTORY
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    TYPE_NAME,
    DEFAULT_DIRECTORY_NAME
FROM DBA_EXTERNAL_TABLES
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT ============================================================
PROMPT 11. JAVA OBJECT INVENTORY
PROMPT ============================================================

SELECT
    OWNER,
    COUNT(*) AS JAVA_OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OBJECT_TYPE LIKE 'JAVA%'
GROUP BY OWNER
ORDER BY JAVA_OBJECT_COUNT DESC;

PROMPT
PROMPT ============================================================
PROMPT 12. ADVANCED QUEUE INVENTORY
PROMPT ============================================================

SELECT
    OWNER,
    COUNT(*) AS QUEUE_COUNT
FROM DBA_QUEUES
GROUP BY OWNER
ORDER BY QUEUE_COUNT DESC;

PROMPT
PROMPT ============================================================
PROMPT 13. DATABASE AUDIT CONFIGURATION
PROMPT ============================================================

SELECT
    PARAMETER_NAME,
    PARAMETER_VALUE
FROM DBA_AUDIT_MGMT_CONFIG_PARAMS
ORDER BY PARAMETER_NAME;

PROMPT
PROMPT ============================================================
PROMPT 14. DATABASE CHARACTER SET
PROMPT ============================================================

SELECT
    PARAMETER,
    VALUE
FROM NLS_DATABASE_PARAMETERS
WHERE PARAMETER IN (
    'NLS_CHARACTERSET',
    'NLS_NCHAR_CHARACTERSET',
    'NLS_LANGUAGE',
    'NLS_TERRITORY'
)
ORDER BY PARAMETER;

PROMPT
PROMPT ============================================================
PROMPT 15. DATABASE FEATURE ASSESSMENT SUMMARY
PROMPT ============================================================

SELECT
    (SELECT COUNT(*) FROM DBA_REGISTRY)
        AS INSTALLED_COMPONENTS,
    (SELECT COUNT(*) FROM DBA_PART_TABLES)
        AS PARTITIONED_TABLES,
    (SELECT COUNT(*) FROM DBA_MVIEWS)
        AS MATERIALIZED_VIEWS,
    (SELECT COUNT(*) FROM DBA_DB_LINKS)
        AS DATABASE_LINKS,
    (SELECT COUNT(*) FROM DBA_EXTERNAL_TABLES)
        AS EXTERNAL_TABLES,
    (SELECT COUNT(*) FROM DBA_QUEUES)
        AS QUEUES
FROM DUAL;

PROMPT
PROMPT ============================================================
PROMPT DATABASE FEATURE ASSESSMENT COMPLETED
PROMPT ============================================================

SPOOL OFF
