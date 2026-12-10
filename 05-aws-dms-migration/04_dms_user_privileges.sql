
-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 04_dms_user_privileges.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/05-aws-dms-migration/04_dms_user_privileges.sql
-- Purpose      : Grant and verify Oracle privileges for AWS DMS.
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- IMPORTANT:
--   - Execute as an authorized DBA.
--   - Run in the PDB containing AWS_DMS_USER and replicated schemas.
--   - Review optional grants before enabling them.
--   - Do not grant broad privileges without security approval.
--   - Amazon RDS for Oracle requires a different SYS-object grant method.
============================================================

SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 200
SET LINESIZE 220

PROMPT
PROMPT ============================================================
PROMPT 1. VERIFY DMS USER
PROMPT ============================================================

SELECT
    username,
    account_status,
    default_tablespace
FROM
    dba_users
WHERE
    username = 'AWS_DMS_USER';

PROMPT
PROMPT ============================================================
PROMPT 2. BASIC CONNECTIVITY PRIVILEGE
PROMPT ============================================================

GRANT CREATE SESSION TO AWS_DMS_USER;

PROMPT
PROMPT ============================================================
PROMPT 3. METADATA AND DATABASE ACCESS
PROMPT ============================================================

GRANT SELECT ANY TRANSACTION TO AWS_DMS_USER;

GRANT SELECT ON V_$ARCHIVED_LOG TO AWS_DMS_USER;
GRANT SELECT ON V_$LOG TO AWS_DMS_USER;
GRANT SELECT ON V_$LOGFILE TO AWS_DMS_USER;
GRANT SELECT ON V_$DATABASE TO AWS_DMS_USER;
GRANT SELECT ON V_$THREAD TO AWS_DMS_USER;
GRANT SELECT ON V_$PARAMETER TO AWS_DMS_USER;
GRANT SELECT ON V_$NLS_PARAMETERS TO AWS_DMS_USER;
GRANT SELECT ON V_$TIMEZONE_NAMES TO AWS_DMS_USER;
GRANT SELECT ON V_$TRANSACTION TO AWS_DMS_USER;
GRANT SELECT ON V_$CONTAINERS TO AWS_DMS_USER;

GRANT SELECT ON ALL_INDEXES TO AWS_DMS_USER;
GRANT SELECT ON ALL_OBJECTS TO AWS_DMS_USER;
GRANT SELECT ON ALL_TABLES TO AWS_DMS_USER;
GRANT SELECT ON ALL_USERS TO AWS_DMS_USER;
GRANT SELECT ON ALL_CATALOG TO AWS_DMS_USER;
GRANT SELECT ON ALL_CONSTRAINTS TO AWS_DMS_USER;
GRANT SELECT ON ALL_CONS_COLUMNS TO AWS_DMS_USER;
GRANT SELECT ON ALL_TAB_COLS TO AWS_DMS_USER;
GRANT SELECT ON ALL_IND_COLUMNS TO AWS_DMS_USER;
GRANT SELECT ON ALL_ENCRYPTED_COLUMNS TO AWS_DMS_USER;
GRANT SELECT ON ALL_LOG_GROUPS TO AWS_DMS_USER;
GRANT SELECT ON ALL_TAB_PARTITIONS TO AWS_DMS_USER;

GRANT SELECT ON SYS.DBA_REGISTRY TO AWS_DMS_USER;
GRANT SELECT ON SYS.OBJ$ TO AWS_DMS_USER;
GRANT SELECT ON DBA_TABLESPACES TO AWS_DMS_USER;

PROMPT
PROMPT ============================================================
PROMPT 4. CDC PRIVILEGES - ORACLE LOGMINER
PROMPT ============================================================

-- Required when using Oracle LogMiner for CDC.

GRANT EXECUTE ON SYS.DBMS_LOGMNR TO AWS_DMS_USER;

GRANT SELECT ON V_$LOGMNR_LOGS TO AWS_DMS_USER;
GRANT SELECT ON V_$LOGMNR_CONTENTS TO AWS_DMS_USER;

-- Oracle 12c and later:
GRANT LOGMINING TO AWS_DMS_USER;

PROMPT
PROMPT ============================================================
PROMPT 5. REPLICATED TABLE ACCESS
PROMPT ============================================================

-- Option A:
-- Grant SELECT on each replicated table.
--
-- Replace SOURCE_SCHEMA and TABLE_NAME with actual values.
--
-- Example:
-- GRANT SELECT ON PORTAL.CUSTOMERS TO AWS_DMS_USER;
-- GRANT SELECT ON PORTAL.ORDERS TO AWS_DMS_USER;
-- GRANT SELECT ON PORTAL.ORDER_ITEMS TO AWS_DMS_USER;

-- Option B:
-- Use this broader privilege only when required by the DMS
-- table-selection configuration and approved by security.
--
-- GRANT SELECT ANY TABLE TO AWS_DMS_USER;

PROMPT
PROMPT ============================================================
PROMPT 6. OPTIONAL - DMS VALIDATION
PROMPT ============================================================

-- Required for DMS validation configurations that use DBMS_CRYPTO.

-- GRANT EXECUTE ON SYS.DBMS_CRYPTO TO AWS_DMS_USER;

PROMPT
PROMPT ============================================================
PROMPT 7. OPTIONAL - BINARY READER
PROMPT ============================================================

-- Binary Reader can require access to Oracle directory metadata.
-- Confirm the exact Binary Reader configuration before granting.

-- GRANT SELECT ON SYS.DBA_DIRECTORIES TO AWS_DMS_USER;
--
-- If DMS must create its own Oracle directories:
-- GRANT CREATE ANY DIRECTORY TO AWS_DMS_USER;
--
-- Alternatively, create and configure the required directories
-- manually using an authorized DBA account.

PROMPT
PROMPT ============================================================
PROMPT 8. OPTIONAL - TDE CONFIGURATION
PROMPT ============================================================

-- Only when Transparent Data Encryption is enabled and
-- the AWS DMS Oracle source configuration requires this access.

-- GRANT SELECT ON SYS.ENC$ TO AWS_DMS_USER;

PROMPT
PROMPT ============================================================
PROMPT 9. OPTIONAL - ORACLE RAC
PROMPT ============================================================

-- Required for applicable Oracle RAC source configurations.

-- GRANT SELECT ON GV_$TRANSACTION TO AWS_DMS_USER;

PROMPT
PROMPT ============================================================
PROMPT 10. OPTIONAL - DATA GUARD STANDBY SOURCE
PROMPT ============================================================

-- For applicable Oracle Data Guard standby source configurations.

-- GRANT SELECT ON V_$DATAGUARD_STATS TO AWS_DMS_USER;
-- GRANT SELECT ON V_$DATABASE_INCARNATION TO AWS_DMS_USER;

PROMPT
PROMPT ============================================================
PROMPT 11. OPTIONAL - VIEW MIGRATION
PROMPT ============================================================

-- Grant when exposing views through the DMS source endpoint.
-- Also configure exposeViews=true in the endpoint settings.

-- GRANT SELECT ON ALL_VIEWS TO AWS_DMS_USER;

PROMPT
PROMPT ============================================================
PROMPT 12. OPTIONAL - DMS AUTOMATIC SUPPLEMENTAL LOGGING
PROMPT ============================================================

-- Only when using the DMS addSupplementalLogging feature.
-- This is a powerful privilege. Review its security impact first.

-- GRANT ALTER ANY TABLE TO AWS_DMS_USER;

PROMPT
PROMPT ============================================================
PROMPT 13. VERIFY SYSTEM PRIVILEGES
PROMPT ============================================================

SELECT
    grantee,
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
PROMPT 14. VERIFY OBJECT PRIVILEGES
PROMPT ============================================================

SELECT
    grantee,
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
PROMPT 15. VERIFY ROLE ASSIGNMENTS
PROMPT ============================================================

SELECT
    grantee,
    granted_role,
    admin_option,
    default_role
FROM
    dba_role_privs
WHERE
    grantee = 'AWS_DMS_USER'
ORDER BY
    granted_role;

PROMPT
PROMPT ============================================================
PROMPT 16. VERIFY REQUIRED CDC PRIVILEGES
PROMPT ============================================================

SELECT
    required_privilege,
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM dba_sys_privs p
            WHERE p.grantee = 'AWS_DMS_USER'
              AND p.privilege = r.required_privilege
        )
        THEN 'GRANTED'
        ELSE 'NOT FOUND - REVIEW'
    END AS privilege_status
FROM (
    SELECT 'CREATE SESSION' AS required_privilege FROM dual
    UNION ALL
    SELECT 'SELECT ANY TRANSACTION' FROM dual
    UNION ALL
    SELECT 'LOGMINING' FROM dual
) r;

PROMPT
PROMPT ============================================================
PROMPT PRIVILEGE CONFIGURATION COMPLETED
PROMPT Review optional grants and endpoint requirements.
PROMPT ============================================================

-- ============================================================================
-- END OF SCRIPT
-- ============================================================================
