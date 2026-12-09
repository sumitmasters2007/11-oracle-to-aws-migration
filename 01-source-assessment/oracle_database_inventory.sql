-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : oracle_database_inventory.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/01-source-assessment/oracle_database_inventory.sql
-- Purpose      : Collect Oracle source database inventory
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access
-- ============================================================
SET PAGESIZE 100
SET LINESIZE 220
SET FEEDBACK ON
SET VERIFY OFF
SET TRIMSPOOL ON
SET TAB OFF

COLUMN NAME FORMAT A25
COLUMN DB_UNIQUE_NAME FORMAT A25
COLUMN DATABASE_ROLE FORMAT A20
COLUMN OPEN_MODE FORMAT A20
COLUMN LOG_MODE FORMAT A15
COLUMN PLATFORM_NAME FORMAT A35
COLUMN HOST_NAME FORMAT A40
COLUMN INSTANCE_NAME FORMAT A20
COLUMN VERSION FORMAT A20
COLUMN STATUS FORMAT A15
COLUMN PARAMETER FORMAT A30
COLUMN VALUE FORMAT A50
COLUMN COMP_NAME FORMAT A45
COLUMN NLS_PARAMETER FORMAT A30

SPOOL oracle_database_inventory.lst

PROMPT ============================================================
PROMPT 1. DATABASE IDENTIFICATION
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
    CDB,
    PLATFORM_NAME,
    CURRENT_SCN
FROM V$DATABASE;

PROMPT
PROMPT ============================================================
PROMPT 2. INSTANCE INFORMATION
PROMPT ============================================================

SELECT
    INSTANCE_NUMBER,
    INSTANCE_NAME,
    HOST_NAME,
    VERSION,
    STATUS,
    STARTUP_TIME,
    THREAD#,
    ARCHIVER
FROM V$INSTANCE;

PROMPT
PROMPT ============================================================
PROMPT 3. DATABASE VERSION
PROMPT ============================================================

SELECT BANNER
FROM V$VERSION
WHERE BANNER LIKE 'Oracle Database%';

PROMPT
PROMPT ============================================================
PROMPT 4. IMPORTANT DATABASE PARAMETERS
PROMPT ============================================================

SELECT
    NAME AS PARAMETER,
    VALUE
FROM V$PARAMETER
WHERE NAME IN (
    'compatible',
    'db_block_size',
    'db_name',
    'db_unique_name',
    'max_string_size',
    'processes',
    'sessions',
    'undo_management',
    'undo_tablespace',
    'nls_length_semantics'
)
ORDER BY NAME;

PROMPT
PROMPT ============================================================
PROMPT 5. CHARACTER SET INFORMATION
PROMPT ============================================================

SELECT
    PARAMETER AS NLS_PARAMETER,
    VALUE
FROM NLS_DATABASE_PARAMETERS
WHERE PARAMETER IN (
    'NLS_CHARACTERSET',
    'NLS_NCHAR_CHARACTERSET',
    'NLS_LANGUAGE',
    'NLS_TERRITORY',
    'NLS_LENGTH_SEMANTICS'
)
ORDER BY PARAMETER;

PROMPT
PROMPT ============================================================
PROMPT 6. INSTALLED DATABASE COMPONENTS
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
PROMPT 7. DATABASE STARTUP INFORMATION
PROMPT ============================================================

SELECT
    INSTANCE_NAME,
    TO_CHAR(STARTUP_TIME, 'YYYY-MM-DD HH24:MI:SS')
        AS STARTUP_TIME,
    SYSDATE AS REPORT_GENERATED_AT
FROM V$INSTANCE;

PROMPT
PROMPT ============================================================
PROMPT INVENTORY COLLECTION COMPLETED
PROMPT ============================================================

SPOOL OFF

SET VERIFY ON
