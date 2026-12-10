
-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 03_dms_user_creation.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/05-aws-dms-migration/03_dms_user_creation.sql
-- Purpose      : Create a dedicated Oracle account for AWS DMS
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Important:
-- Required Access:
--   Authorized DBA account with CREATE USER privilege.
============================================================

SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF

PROMPT
PROMPT ============================================================
PROMPT 1. VERIFY DATABASE AND CONTAINER
PROMPT ============================================================

SELECT
    name,
    db_unique_name,
    open_mode,
    cdb
FROM
    v$database;

SELECT
    SYS_CONTEXT('USERENV', 'CON_NAME') AS current_container,
    SYS_CONTEXT('USERENV', 'SESSION_USER') AS executing_user
FROM
    dual;

PROMPT
PROMPT ============================================================
PROMPT 2. CHECK WHETHER DMS USER ALREADY EXISTS
PROMPT ============================================================

SELECT
    username,
    account_status,
    default_tablespace,
    temporary_tablespace,
    created
FROM
    dba_users
WHERE
    username = 'AWS_DMS_USER';

PROMPT
PROMPT ============================================================
PROMPT 3. CHECK TABLESPACE AVAILABILITY
PROMPT ============================================================

SELECT
    tablespace_name,
    status,
    contents
FROM
    dba_tablespaces
WHERE
    tablespace_name IN ('USERS', 'TEMP')
ORDER BY
    tablespace_name;

PROMPT
PROMPT ============================================================
PROMPT 4. CREATE AWS DMS USER
PROMPT ============================================================

-- Replace:
--   <STRONG_PASSWORD>
--   <DEFAULT_TABLESPACE>
--   <TEMPORARY_TABLESPACE>
--
-- Use a secure secret-management process for the password.
-- Do not commit actual credentials to GitHub.

CREATE USER AWS_DMS_USER
IDENTIFIED BY "<STRONG_PASSWORD>"
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
ACCOUNT UNLOCK;

PROMPT
PROMPT ============================================================
PROMPT 5. VERIFY USER CREATION
PROMPT ============================================================

SELECT
    username,
    account_status,
    default_tablespace,
    temporary_tablespace,
    created
FROM
    dba_users
WHERE
    username = 'AWS_DMS_USER';

PROMPT
PROMPT ============================================================
PROMPT 6. VERIFY USER AUTHENTICATION STATUS
PROMPT ============================================================

SELECT
    username,
    account_status,
    lock_date,
    expiry_date,
    profile
FROM
    dba_users
WHERE
    username = 'AWS_DMS_USER';

PROMPT
PROMPT ============================================================
PROMPT USER CREATION SCRIPT COMPLETED
PROMPT ============================================================

-- ============================================================================
-- END OF SCRIPT
-- ============================================================================
