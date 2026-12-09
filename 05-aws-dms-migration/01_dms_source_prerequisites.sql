-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 01_dms_source_prerequisites.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/05-aws-dms-migration/01_dms_source_prerequisites.sql
-- Purpose      : Assess Oracle source database prerequisites for AWS DMS
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer

-- Checks:
--   1. Database version and identity
--   2. Database role and open mode
--   3. ARCHIVELOG configuration
--   4. FORCE LOGGING configuration
--   5. Supplemental logging configuration
--   6. Database supplemental log groups
--   7. Current user and DBA privileges
--   8. Archive destination configuration
--   9. Database platform and character set

-- Important:
--   This is a READ-ONLY assessment script.
--   It does not enable ARCHIVELOG, FORCE LOGGING, or supplemental logging.
--   Validate source type and AWS DMS capture method before remediation.
============================================================

SET PAGESIZE 200
SET LINESIZE 220
SET VERIFY OFF
SET FEEDBACK ON
SET TRIMSPOOL ON

-- Update the output location before execution if required.
-- SPOOL dms_source_prerequisites.log

PROMPT
PROMPT ============================================================
PROMPT 1. DATABASE IDENTITY AND VERSION
PROMPT ============================================================

SELECT
    name,
    dbid,
    db_unique_name,
    database_role,
    open_mode,
    log_mode,
    platform_name,
    cdb
FROM
    v$database;

SELECT
    banner
FROM
    v$version
WHERE
    banner LIKE 'Oracle Database%';

PROMPT
PROMPT ============================================================
PROMPT 2. DATABASE LOGGING CONFIGURATION
PROMPT ============================================================

SELECT
    name,
    log_mode,
    force_logging,
    supplemental_log_data_min,
    supplemental_log_data_pk,
    supplemental_log_data_ui,
    supplemental_log_data_fk,
    supplemental_log_data_all
FROM
    v$database;

PROMPT
PROMPT ============================================================
PROMPT 3. ARCHIVE LOG DESTINATION CONFIGURATION
PROMPT ============================================================

SELECT
    dest_id,
    status,
    target,
    destination,
    error
FROM
    v$archive_dest
WHERE
    status <> 'INACTIVE'
ORDER BY
    dest_id;

PROMPT
PROMPT ============================================================
PROMPT 4. DATABASE SUPPLEMENTAL LOG GROUPS
PROMPT ============================================================

SELECT
    owner,
    log_group_name,
    table_name,
    log_group_type,
    always,
    generated
FROM
    dba_log_groups
ORDER BY
    owner,
    table_name,
    log_group_name;

PROMPT
PROMPT ============================================================
PROMPT 5. SUPPLEMENTAL LOG GROUP COLUMNS
PROMPT ============================================================

SELECT
    owner,
    log_group_name,
    table_name,
    column_name,
    position
FROM
    dba_log_group_columns
ORDER BY
    owner,
    table_name,
    log_group_name,
    position;

PROMPT
PROMPT ============================================================
PROMPT 6. DATABASE CHARACTER SET
PROMPT ============================================================

SELECT
    parameter,
    value
FROM
    nls_database_parameters
WHERE
    parameter IN (
        'NLS_CHARACTERSET',
        'NLS_NCHAR_CHARACTERSET',
        'NLS_LENGTH_SEMANTICS'
    )
ORDER BY
    parameter;

PROMPT
PROMPT ============================================================
PROMPT 7. CURRENT SESSION AND USER
PROMPT ============================================================

SELECT
    SYS_CONTEXT('USERENV', 'SESSION_USER') AS session_user,
    SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') AS current_schema,
    SYS_CONTEXT('USERENV', 'DB_NAME') AS database_name,
    SYS_CONTEXT('USERENV', 'CON_NAME') AS container_name
FROM
    dual;

PROMPT
PROMPT ============================================================
PROMPT 8. CURRENT USER SYSTEM PRIVILEGES
PROMPT ============================================================

SELECT
    privilege,
    admin_option
FROM
    user_sys_privs
ORDER BY
    privilege;

PROMPT
PROMPT ============================================================
PROMPT 9. CURRENT USER ROLE PRIVILEGES
PROMPT ============================================================

SELECT
    granted_role,
    admin_option,
    default_role
FROM
    user_role_privs
ORDER BY
    granted_role;

PROMPT
PROMPT ============================================================
PROMPT 10. DATABASE ROLE AND OPEN MODE SUMMARY
PROMPT ============================================================

SELECT
    database_role,
    open_mode,
    log_mode,
    CASE
        WHEN log_mode = 'ARCHIVELOG'
            THEN 'ARCHIVELOG ENABLED'
        ELSE 'REVIEW: ARCHIVELOG NOT ENABLED'
    END AS archivelog_assessment,
    CASE
        WHEN force_logging = 'YES'
            THEN 'FORCE LOGGING ENABLED'
        ELSE 'REVIEW: FORCE LOGGING DISABLED'
    END AS force_logging_assessment,
    CASE
        WHEN supplemental_log_data_min = 'YES'
            THEN 'MINIMAL SUPPLEMENTAL LOGGING ENABLED'
        ELSE 'REVIEW: MINIMAL SUPPLEMENTAL LOGGING NOT ENABLED'
    END AS supplemental_logging_assessment
FROM
    v$database;

PROMPT
PROMPT ============================================================
PROMPT 11. SOURCE DATABASE READINESS SUMMARY
PROMPT ============================================================

SELECT
    'ARCHIVELOG' AS prerequisite,
    log_mode AS current_setting,
    CASE
        WHEN log_mode = 'ARCHIVELOG' THEN 'PASS'
        ELSE 'REVIEW'
    END AS assessment
FROM
    v$database

UNION ALL

SELECT
    'FORCE LOGGING',
    force_logging,
    CASE
        WHEN force_logging = 'YES' THEN 'PASS'
        ELSE 'REVIEW'
    END
FROM
    v$database

UNION ALL

SELECT
    'MINIMAL SUPPLEMENTAL LOGGING',
    supplemental_log_data_min,
    CASE
        WHEN supplemental_log_data_min = 'YES' THEN 'PASS'
        ELSE 'REVIEW'
    END
FROM
    v$database;

PROMPT
PROMPT ============================================================
PROMPT ASSESSMENT COMPLETED
PROMPT Review all REVIEW results before AWS DMS configuration.
PROMPT ============================================================

-- SPOOL OFF

-- ============================================================================
-- END OF SCRIPT
-- ============================================================================
