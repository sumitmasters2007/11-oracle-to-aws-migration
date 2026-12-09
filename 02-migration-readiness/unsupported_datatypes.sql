-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : user_privileges_assessment.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/01-source-assessment/user_privileges_assessment.sql
-- Purpose      : Assess Oracle users and privileges for AWS migration
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Security:
--   This script does not display passwords or password hashes.
--   Review and sanitize output before publishing.
-- ============================================================

SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 100
SET LINESIZE 250
SET TRIMSPOOL ON
SET TAB OFF

COLUMN USERNAME FORMAT A30
COLUMN ACCOUNT_STATUS FORMAT A25
COLUMN DEFAULT_TABLESPACE FORMAT A25
COLUMN TEMPORARY_TABLESPACE FORMAT A25
COLUMN PROFILE FORMAT A25
COLUMN GRANTEE FORMAT A30
COLUMN GRANTED_ROLE FORMAT A35
COLUMN PRIVILEGE FORMAT A40
COLUMN OWNER FORMAT A25
COLUMN TABLE_NAME FORMAT A35
COLUMN GRANTOR FORMAT A25
COLUMN GRANTABLE FORMAT A12
COLUMN ADMIN_OPTION FORMAT A12
COLUMN DEFAULT_ROLE FORMAT A12
COLUMN ROLE FORMAT A35
COLUMN LIMIT FORMAT A25

SPOOL user_privileges_assessment_output.txt

PROMPT
PROMPT ============================================================
PROMPT 1. DATABASE USER INVENTORY
PROMPT ============================================================

SELECT
    USERNAME,
    USER_ID,
    ACCOUNT_STATUS,
    CREATED,
    DEFAULT_TABLESPACE,
    TEMPORARY_TABLESPACE,
    PROFILE
FROM DBA_USERS
ORDER BY USERNAME;

PROMPT
PROMPT ============================================================
PROMPT 2. USERS BY ACCOUNT STATUS
PROMPT ============================================================

SELECT
    ACCOUNT_STATUS,
    COUNT(*) AS USER_COUNT
FROM DBA_USERS
GROUP BY ACCOUNT_STATUS
ORDER BY ACCOUNT_STATUS;

PROMPT
PROMPT ============================================================
PROMPT 3. SYSTEM PRIVILEGE ASSIGNMENTS
PROMPT ============================================================

SELECT
    GRANTEE,
    PRIVILEGE,
    ADMIN_OPTION
FROM DBA_SYS_PRIVS
ORDER BY GRANTEE, PRIVILEGE;

PROMPT
PROMPT ============================================================
PROMPT 4. OBJECT PRIVILEGE ASSIGNMENTS
PROMPT ============================================================

SELECT
    GRANTEE,
    OWNER,
    TABLE_NAME,
    PRIVILEGE,
    GRANTOR,
    GRANTABLE
FROM DBA_TAB_PRIVS
ORDER BY GRANTEE, OWNER, TABLE_NAME, PRIVILEGE;

PROMPT
PROMPT ============================================================
PROMPT 5. DATABASE ROLE INVENTORY
PROMPT ============================================================

SELECT
    ROLE,
    PASSWORD_REQUIRED,
    AUTHENTICATION_TYPE,
    COMMON,
    ORACLE_MAINTAINED
FROM DBA_ROLES
ORDER BY ROLE;

PROMPT
PROMPT ============================================================
PROMPT 6. USER-TO-ROLE ASSIGNMENTS
PROMPT ============================================================

SELECT
    GRANTEE,
    GRANTED_ROLE,
    ADMIN_OPTION,
    DEFAULT_ROLE
FROM DBA_ROLE_PRIVS
ORDER BY GRANTEE, GRANTED_ROLE;

PROMPT
PROMPT ============================================================
PROMPT 7. ROLE-TO-ROLE GRANTS
PROMPT ============================================================

SELECT
    GRANTEE,
    GRANTED_ROLE,
    ADMIN_OPTION,
    DEFAULT_ROLE
FROM DBA_ROLE_PRIVS
WHERE GRANTEE IN (
    SELECT ROLE
    FROM DBA_ROLES
)
ORDER BY GRANTEE, GRANTED_ROLE;

PROMPT
PROMPT ============================================================
PROMPT 8. USERS WITH DBA ROLE
PROMPT ============================================================

SELECT
    GRANTEE,
    GRANTED_ROLE,
    ADMIN_OPTION,
    DEFAULT_ROLE
FROM DBA_ROLE_PRIVS
WHERE GRANTED_ROLE = 'DBA'
ORDER BY GRANTEE;

PROMPT
PROMPT ============================================================
PROMPT 9. USER PROFILE CONFIGURATION
PROMPT ============================================================

SELECT
    PROFILE,
    RESOURCE_NAME,
    RESOURCE_TYPE,
    LIMIT
FROM DBA_PROFILES
ORDER BY PROFILE, RESOURCE_TYPE, RESOURCE_NAME;

PROMPT
PROMPT ============================================================
PROMPT 10. USERS WITH POWERFUL SYSTEM PRIVILEGES
PROMPT ============================================================

SELECT
    GRANTEE,
    PRIVILEGE,
    ADMIN_OPTION
FROM DBA_SYS_PRIVS
WHERE PRIVILEGE IN (
    'ALTER SYSTEM',
    'ALTER DATABASE',
    'CREATE ANY TABLE',
    'DROP ANY TABLE',
    'CREATE ANY PROCEDURE',
    'EXECUTE ANY PROCEDURE',
    'SELECT ANY TABLE',
    'INSERT ANY TABLE',
    'UPDATE ANY TABLE',
    'DELETE ANY TABLE',
    'GRANT ANY PRIVILEGE',
    'GRANT ANY ROLE',
    'CREATE USER',
    'DROP USER',
    'BECOME USER'
)
ORDER BY GRANTEE, PRIVILEGE;

PROMPT
PROMPT ============================================================
PROMPT 11. OBJECT PRIVILEGES GRANTED TO PUBLIC
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    PRIVILEGE,
    GRANTOR,
    GRANTABLE
FROM DBA_TAB_PRIVS
WHERE GRANTEE = 'PUBLIC'
ORDER BY OWNER, TABLE_NAME, PRIVILEGE;

PROMPT
PROMPT ============================================================
PROMPT 12. USERS WITH NON-DEFAULT TABLESPACES
PROMPT ============================================================

SELECT
    USERNAME,
    DEFAULT_TABLESPACE,
    TEMPORARY_TABLESPACE
FROM DBA_USERS
WHERE DEFAULT_TABLESPACE <> 'USERS'
ORDER BY DEFAULT_TABLESPACE, USERNAME;

PROMPT
PROMPT ============================================================
PROMPT 13. ORACLE-MAINTAINED USER INVENTORY
PROMPT ============================================================

SELECT
    USERNAME,
    ACCOUNT_STATUS,
    ORACLE_MAINTAINED,
    COMMON,
    CREATED
FROM DBA_USERS
ORDER BY ORACLE_MAINTAINED DESC, USERNAME;

PROMPT
PROMPT ============================================================
PROMPT 14. USER PRIVILEGE ASSESSMENT SUMMARY
PROMPT ============================================================

SELECT
    COUNT(*) AS TOTAL_USERS,
    SUM(CASE WHEN ACCOUNT_STATUS = 'OPEN' THEN 1 ELSE 0 END)
        AS OPEN_USERS,
    SUM(CASE WHEN ACCOUNT_STATUS <> 'OPEN' THEN 1 ELSE 0 END)
        AS NON_OPEN_USERS,
    SUM(CASE WHEN ORACLE_MAINTAINED = 'Y' THEN 1 ELSE 0 END)
        AS ORACLE_MAINTAINED_USERS
FROM DBA_USERS;

PROMPT
PROMPT ============================================================
PROMPT 15. PRIVILEGE COUNTS BY GRANTEE
PROMPT ============================================================

SELECT
    GRANTEE,
    COUNT(*) AS SYSTEM_PRIVILEGE_COUNT
FROM DBA_SYS_PRIVS
GROUP BY GRANTEE
ORDER BY SYSTEM_PRIVILEGE_COUNT DESC, GRANTEE;

PROMPT
PROMPT ============================================================
PROMPT USER AND PRIVILEGE ASSESSMENT COMPLETED
PROMPT ============================================================

SPOOL OFF

SET ECHO OFF
