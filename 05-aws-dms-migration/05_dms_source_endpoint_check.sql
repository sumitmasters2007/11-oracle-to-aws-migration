-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 05_dms_source_endpoint_check.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/05-aws-dms-migration/05_dms_source_endpoint_check.sql
-- Purpose      : Validate Oracle source endpoint prerequisites for AWS DMS.
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Important:
--   This script runs inside Oracle.
--   It does not test TCP connectivity from AWS DMS.
--   Validate security groups, routing, DNS, listener and TLS separately.
============================================================

SET PAGESIZE 200
SET LINESIZE 240
SET VERIFY OFF
SET FEEDBACK ON
SET TRIMSPOOL ON

-- SPOOL dms_source_endpoint_check.log

PROMPT
PROMPT ============================================================
PROMPT 1. DATABASE IDENTITY
PROMPT ============================================================

SELECT
    name,
    dbid,
    db_unique_name,
    database_role,
    open_mode,
    log_mode,
    force_logging
FROM
    v$database;

PROMPT
PROMPT ============================================================
PROMPT 2. DATABASE SERVICE NAMES
PROMPT ============================================================

SELECT
    name,
    network_name,
    pdb
FROM
    v$services
ORDER BY
    name;

PROMPT
PROMPT ============================================================
PROMPT 3. LISTENER-RELATED DATABASE PARAMETERS
PROMPT ============================================================

SELECT
    name,
    value,
    isdefault,
    issys_modifiable
FROM
    v$parameter
WHERE
    name IN (
        'service_names',
        'local_listener',
        'remote_listener',
        'db_domain',
        'dispatchers'
    )
ORDER BY
    name;

PROMPT
PROMPT ============================================================
PROMPT 4. CURRENT CONTAINER AND SESSION
PROMPT ============================================================

SELECT
    SYS_CONTEXT('USERENV', 'DB_NAME') AS database_name,
    SYS_CONTEXT('USERENV', 'DB_UNIQUE_NAME') AS db_unique_name,
    SYS_CONTEXT('USERENV', 'SERVICE_NAME') AS service_name,
    SYS_CONTEXT('USERENV', 'CON_NAME') AS container_name,
    SYS_CONTEXT('USERENV', 'SESSION_USER') AS session_user
FROM
    dual;

PROMPT
PROMPT ============================================================
PROMPT 5. DMS USER ACCOUNT STATUS
PROMPT ============================================================

SELECT
    username,
    account_status,
    default_tablespace,
    temporary_tablespace,
    profile,
    created,
    expiry_date
FROM
    dba_users
WHERE
    username = 'AWS_DMS_USER';

PROMPT
PROMPT ============================================================
PROMPT 6. DMS USER SYSTEM PRIVILEGES
PROMPT ============================================================

SELECT
    privilege,
    admin_option
FROM
    dba_sys_privs
WHERE
    grantee = 'AWS_DMS_USER'
ORDER BY
    privilege;

PROMPT
PROMPT ============================================================
PROMPT 7. DMS USER OBJECT PRIVILEGES
PROMPT ============================================================

SELECT
    owner,
    table_name,
    privilege,
    grantable
FROM
    dba_tab_privs
WHERE
    grantee = 'AWS_DMS_USER'
ORDER BY
    owner,
    table_name,
    privilege;

PROMPT
PROMPT ============================================================
PROMPT 8. ARCHIVE LOGGING AND SUPPLEMENTAL LOGGING
PROMPT ============================================================

SELECT
    log_mode,
    supplemental_log_data_min,
    supplemental_log_data_pk,
    supplemental_log_data_ui,
    supplemental_log_data_all
FROM
    v$database;

PROMPT
PROMPT ============================================================
PROMPT 9. ARCHIVE DESTINATION STATUS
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
PROMPT 10. SOURCE SCHEMA INVENTORY
PROMPT ============================================================

SELECT
    owner,
    COUNT(*) AS table_count
FROM
    dba_tables
WHERE
    owner NOT IN (
        'SYS',
        'SYSTEM',
        'OUTLN',
        'DBSNMP',
        'XDB',
        'CTXSYS',
        'MDSYS',
        'ORDSYS',
        'WMSYS'
    )
GROUP BY
    owner
ORDER BY
    owner;

PROMPT
PROMPT ============================================================
PROMPT 11. DMS USER ACCESS TO SOURCE TABLES
PROMPT ============================================================

-- Replace PORTAL with the actual migration schema.

SELECT
    owner,
    table_name,
    privilege,
    grantor
FROM
    dba_tab_privs
WHERE
    grantee = 'AWS_DMS_USER'
    AND owner = 'PORTAL'
    AND privilege = 'SELECT'
ORDER BY
    table_name;

PROMPT
PROMPT ============================================================
PROMPT 12. DATABASE CHARACTER SET
PROMPT ============================================================

SELECT
    parameter,
    value
FROM
    nls_database_parameters
WHERE
    parameter IN (
        'NLS_CHARACTERSET',
        'NLS_NCHAR_CHARACTERSET'
    )
ORDER BY
    parameter;

PROMPT
PROMPT ============================================================
PROMPT 13. DATABASE OPEN STATUS
PROMPT ============================================================

SELECT
    instance_name,
    host_name,
    version,
    status,
    database_status,
    instance_role
FROM
    v$instance;

PROMPT
PROMPT ============================================================
PROMPT 14. SOURCE ENDPOINT READINESS SUMMARY
PROMPT ============================================================

SELECT
    'DATABASE OPEN MODE' AS check_name,
    open_mode AS current_value,
    CASE
        WHEN open_mode = 'READ WRITE' THEN 'PASS'
        WHEN open_mode = 'READ ONLY' THEN 'REVIEW'
        ELSE 'FAIL'
    END AS assessment
FROM
    v$database

UNION ALL

SELECT
    'ARCHIVELOG',
    log_mode,
    CASE
        WHEN log_mode = 'ARCHIVELOG' THEN 'PASS'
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
    v$database

UNION ALL

SELECT
    'DMS ACCOUNT',
    NVL(
        (SELECT account_status
         FROM dba_users
         WHERE username = 'AWS_DMS_USER'),
        'NOT CREATED'
    ),
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM dba_users
            WHERE username = 'AWS_DMS_USER'
              AND account_status = 'OPEN'
        ) THEN 'PASS'
        ELSE 'FAIL'
    END
FROM
    dual;

PROMPT
PROMPT ============================================================
PROMPT SOURCE ENDPOINT ASSESSMENT COMPLETED
PROMPT ============================================================

-- SPOOL OFF

-- ============================================================================
-- END OF SCRIPT
-- ============================================================================
