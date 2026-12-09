-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 01_schema_inventory.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/04-schema-migration/01_schema_inventory.sql
-- Purpose      : Collect Oracle schema inventory and metadata
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Description  :
--   * DBA_* views provide database-wide inventory.
--   * CDB_* views are not required by this script.
--   * Review sensitive schema names before publishing output.
-- ============================================================

SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 100
SET LINESIZE 240
SET TRIMSPOOL ON
SET TAB OFF

COLUMN USERNAME FORMAT A25
COLUMN ACCOUNT_STATUS FORMAT A25
COLUMN DEFAULT_TABLESPACE FORMAT A25
COLUMN TEMPORARY_TABLESPACE FORMAT A25
COLUMN OBJECT_TYPE FORMAT A30
COLUMN OWNER FORMAT A25
COLUMN TABLESPACE_NAME FORMAT A25
COLUMN PROFILE FORMAT A25

PROMPT
PROMPT =========================================================
PROMPT 01. DATABASE IDENTIFICATION
PROMPT =========================================================

SELECT
    NAME AS DATABASE_NAME,
    DB_UNIQUE_NAME,
    OPEN_MODE,
    DATABASE_ROLE,
    CDB
FROM V$DATABASE;

PROMPT
PROMPT =========================================================
PROMPT 02. SCHEMA / USER INVENTORY
PROMPT =========================================================

SELECT
    USERNAME,
    ACCOUNT_STATUS,
    DEFAULT_TABLESPACE,
    TEMPORARY_TABLESPACE,
    PROFILE,
    CREATED,
    EXPIRY_DATE,
    LOCK_DATE
FROM DBA_USERS
ORDER BY USERNAME;

PROMPT
PROMPT =========================================================
PROMPT 03. TOTAL SCHEMA COUNT
PROMPT =========================================================

SELECT
    COUNT(*) AS TOTAL_SCHEMA_COUNT
FROM DBA_USERS
WHERE ORACLE_MAINTAINED = 'N';

PROMPT
PROMPT =========================================================
PROMPT 04. OBJECT COUNT BY SCHEMA AND OBJECT TYPE
PROMPT =========================================================

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OWNER NOT IN (
    'SYS',
    'SYSTEM',
    'OUTLN',
    'DBSNMP',
    'APPQOSSYS',
    'AUDSYS',
    'CTXSYS',
    'DVSYS',
    'GSMADMIN_INTERNAL',
    'MDSYS',
    'ORDDATA',
    'ORDSYS',
    'WMSYS',
    'XDB'
)
GROUP BY OWNER, OBJECT_TYPE
ORDER BY OWNER, OBJECT_TYPE;

PROMPT
PROMPT =========================================================
PROMPT 05. TOTAL OBJECT COUNT BY SCHEMA
PROMPT =========================================================

SELECT
    OWNER,
    COUNT(*) AS TOTAL_OBJECTS,
    SUM(CASE WHEN OBJECT_TYPE = 'TABLE' THEN 1 ELSE 0 END)
        AS TABLE_COUNT,
    SUM(CASE WHEN OBJECT_TYPE = 'INDEX' THEN 1 ELSE 0 END)
        AS INDEX_COUNT,
    SUM(CASE WHEN OBJECT_TYPE = 'VIEW' THEN 1 ELSE 0 END)
        AS VIEW_COUNT,
    SUM(CASE WHEN OBJECT_TYPE = 'SEQUENCE' THEN 1 ELSE 0 END)
        AS SEQUENCE_COUNT,
    SUM(CASE WHEN OBJECT_TYPE = 'PROCEDURE' THEN 1 ELSE 0 END)
        AS PROCEDURE_COUNT,
    SUM(CASE WHEN OBJECT_TYPE = 'FUNCTION' THEN 1 ELSE 0 END)
        AS FUNCTION_COUNT,
    SUM(CASE WHEN OBJECT_TYPE = 'PACKAGE' THEN 1 ELSE 0 END)
        AS PACKAGE_COUNT,
    SUM(CASE WHEN OBJECT_TYPE = 'TRIGGER' THEN 1 ELSE 0 END)
        AS TRIGGER_COUNT,
    SUM(CASE WHEN OBJECT_TYPE = 'SYNONYM' THEN 1 ELSE 0 END)
        AS SYNONYM_COUNT,
    SUM(CASE WHEN OBJECT_TYPE = 'MATERIALIZED VIEW' THEN 1 ELSE 0 END)
        AS MVIEW_COUNT
FROM DBA_OBJECTS
WHERE OWNER NOT IN (
    'SYS',
    'SYSTEM',
    'OUTLN',
    'DBSNMP',
    'APPQOSSYS',
    'AUDSYS',
    'CTXSYS',
    'DVSYS',
    'GSMADMIN_INTERNAL',
    'MDSYS',
    'ORDDATA',
    'ORDSYS',
    'WMSYS',
    'XDB'
)
GROUP BY OWNER
ORDER BY OWNER;

PROMPT
PROMPT =========================================================
PROMPT 06. SCHEMA STORAGE ALLOCATION
PROMPT =========================================================

SELECT
    OWNER,
    ROUND(SUM(BYTES) / 1024 / 1024, 2)
        AS ALLOCATED_MB,
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2)
        AS ALLOCATED_GB
FROM DBA_SEGMENTS
GROUP BY OWNER
ORDER BY SUM(BYTES) DESC;

PROMPT
PROMPT =========================================================
PROMPT 07. STORAGE BY SCHEMA AND SEGMENT TYPE
PROMPT =========================================================

SELECT
    OWNER,
    SEGMENT_TYPE,
    COUNT(*) AS SEGMENT_COUNT,
    ROUND(SUM(BYTES) / 1024 / 1024, 2)
        AS ALLOCATED_MB,
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2)
        AS ALLOCATED_GB
FROM DBA_SEGMENTS
GROUP BY OWNER, SEGMENT_TYPE
ORDER BY OWNER, SUM(BYTES) DESC;

PROMPT
PROMPT =========================================================
PROMPT 08. TABLESPACE USAGE BY SCHEMA
PROMPT =========================================================

SELECT
    OWNER,
    TABLESPACE_NAME,
    COUNT(*) AS SEGMENT_COUNT,
    ROUND(SUM(BYTES) / 1024 / 1024, 2)
        AS ALLOCATED_MB
FROM DBA_SEGMENTS
GROUP BY OWNER, TABLESPACE_NAME
ORDER BY OWNER, TABLESPACE_NAME;

PROMPT
PROMPT =========================================================
PROMPT 09. SCHEMA QUOTA CONFIGURATION
PROMPT =========================================================

SELECT
    USERNAME,
    TABLESPACE_NAME,
    BYTES,
    MAX_BYTES,
    CASE
        WHEN MAX_BYTES = -1 THEN 'UNLIMITED'
        ELSE TO_CHAR(
            ROUND(MAX_BYTES / 1024 / 1024, 2)
        ) || ' MB'
    END AS MAX_QUOTA
FROM DBA_TS_QUOTAS
ORDER BY USERNAME, TABLESPACE_NAME;

PROMPT
PROMPT =========================================================
PROMPT 10. SCHEMAS WITH INVALID OBJECTS
PROMPT =========================================================

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS INVALID_OBJECT_COUNT
FROM DBA_OBJECTS
WHERE STATUS = 'INVALID'
GROUP BY OWNER, OBJECT_TYPE
ORDER BY OWNER, OBJECT_TYPE;

PROMPT
PROMPT =========================================================
PROMPT 11. SCHEMA OBJECT STATUS SUMMARY
PROMPT =========================================================

SELECT
    OWNER,
    STATUS,
    COUNT(*) AS OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, STATUS
ORDER BY OWNER, STATUS;

PROMPT
PROMPT =========================================================
PROMPT 12. SCHEMA CREATION AND ACCOUNT STATUS SUMMARY
PROMPT =========================================================

SELECT
    ACCOUNT_STATUS,
    COUNT(*) AS SCHEMA_COUNT,
    MIN(CREATED) AS EARLIEST_SCHEMA_CREATED,
    MAX(CREATED) AS LATEST_SCHEMA_CREATED
FROM DBA_USERS
WHERE ORACLE_MAINTAINED = 'N'
GROUP BY ACCOUNT_STATUS
ORDER BY ACCOUNT_STATUS;

PROMPT
PROMPT =========================================================
PROMPT 13. LARGE SCHEMAS - TOP 20
PROMPT =========================================================

SELECT *
FROM (
    SELECT
        OWNER,
        ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2)
            AS ALLOCATED_GB
    FROM DBA_SEGMENTS
    GROUP BY OWNER
    ORDER BY SUM(BYTES) DESC
)
WHERE ROWNUM <= 20;

PROMPT
PROMPT =========================================================
PROMPT 14. SCHEMA INVENTORY COLLECTION INFORMATION
PROMPT =========================================================

SELECT
    SYS_CONTEXT('USERENV', 'DB_NAME') AS DATABASE_NAME,
    SYS_CONTEXT('USERENV', 'SESSION_USER') AS COLLECTION_USER,
    SYS_CONTEXT('USERENV', 'CON_NAME') AS CONTAINER_NAME,
    SYSDATE AS COLLECTION_DATE
FROM DUAL;

PROMPT
PROMPT =========================================================
PROMPT SCHEMA INVENTORY COMPLETED
PROMPT =========================================================

SET VERIFY ON
