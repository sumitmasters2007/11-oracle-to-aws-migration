-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : schema_inventory.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/01-source-assessment/schema_inventory.sql
-- Purpose      : Collect Oracle source database inventory
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access
-- Important: DBA_SEGMENTS reports allocated segment space, not exact occupied data volume. Also, this script inventories non-Oracle-maintained objects; review application schemas separately and exclude Oracle-maintained accounts from migration scope.
-- ============================================================


SET PAGESIZE 100
SET LINESIZE 220
SET FEEDBACK ON
SET VERIFY OFF
SET TRIMSPOOL ON

COLUMN OWNER FORMAT A30
COLUMN OBJECT_TYPE FORMAT A30
COLUMN STATUS FORMAT A15
COLUMN SCHEMA_NAME FORMAT A30
COLUMN OBJECT_NAME FORMAT A40
COLUMN CREATED FORMAT A20
COLUMN LAST_DDL_TIME FORMAT A20

SPOOL schema_inventory.lst

PROMPT ============================================================
PROMPT 1. DATABASE SCHEMA INVENTORY
PROMPT ============================================================

SELECT
    USERNAME AS SCHEMA_NAME,
    ACCOUNT_STATUS,
    DEFAULT_TABLESPACE,
    TEMPORARY_TABLESPACE,
    CREATED
FROM DBA_USERS
WHERE ORACLE_MAINTAINED = 'N'
ORDER BY USERNAME;

PROMPT
PROMPT ============================================================
PROMPT 2. OBJECT COUNT BY SCHEMA
PROMPT ============================================================

SELECT
    OWNER,
    COUNT(*) AS TOTAL_OBJECTS
FROM DBA_OBJECTS
WHERE ORACLE_MAINTAINED = 'N'
GROUP BY OWNER
ORDER BY TOTAL_OBJECTS DESC;

PROMPT
PROMPT ============================================================
PROMPT 3. OBJECT COUNT BY SCHEMA AND OBJECT TYPE
PROMPT ============================================================

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS OBJECT_COUNT
FROM DBA_OBJECTS
WHERE ORACLE_MAINTAINED = 'N'
GROUP BY OWNER, OBJECT_TYPE
ORDER BY OWNER, OBJECT_TYPE;

PROMPT
PROMPT ============================================================
PROMPT 4. SCHEMA STORAGE ALLOCATION
PROMPT ============================================================

SELECT
    OWNER,
    ROUND(SUM(BYTES) / POWER(1024,3), 2) AS STORAGE_GB,
    COUNT(*) AS SEGMENT_COUNT
FROM DBA_SEGMENTS
GROUP BY OWNER
ORDER BY STORAGE_GB DESC;

PROMPT
PROMPT ============================================================
PROMPT 5. SCHEMA INVALID OBJECTS
PROMPT ============================================================

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS INVALID_OBJECT_COUNT
FROM DBA_OBJECTS
WHERE STATUS = 'INVALID'
AND ORACLE_MAINTAINED = 'N'
GROUP BY OWNER, OBJECT_TYPE
ORDER BY OWNER, OBJECT_TYPE;

PROMPT
PROMPT ============================================================
PROMPT 6. SCHEMA OBJECT STATUS SUMMARY
PROMPT ============================================================

SELECT
    OWNER,
    STATUS,
    COUNT(*) AS OBJECT_COUNT
FROM DBA_OBJECTS
WHERE ORACLE_MAINTAINED = 'N'
GROUP BY OWNER, STATUS
ORDER BY OWNER, STATUS;

PROMPT
PROMPT ============================================================
PROMPT 7. LARGEST SCHEMA OBJECTS
PROMPT ============================================================

SELECT *
FROM (
    SELECT
        OWNER,
        SEGMENT_NAME AS OBJECT_NAME,
        SEGMENT_TYPE,
        TABLESPACE_NAME,
        ROUND(BYTES / POWER(1024,3), 2) AS SIZE_GB
    FROM DBA_SEGMENTS
    ORDER BY BYTES DESC
)
WHERE ROWNUM <= 30;

PROMPT
PROMPT ============================================================
PROMPT 8. SCHEMA TABLE COUNTS
PROMPT ============================================================

SELECT
    OWNER,
    COUNT(*) AS TABLE_COUNT
FROM DBA_TABLES
WHERE NESTED = 'NO'
AND SECONDARY = 'N'
GROUP BY OWNER
ORDER BY TABLE_COUNT DESC;

PROMPT
PROMPT ============================================================
PROMPT 9. SCHEMA INDEX COUNTS
PROMPT ============================================================

SELECT
    OWNER,
    COUNT(*) AS INDEX_COUNT
FROM DBA_INDEXES
GROUP BY OWNER
ORDER BY INDEX_COUNT DESC;

PROMPT
PROMPT ============================================================
PROMPT 10. SCHEMA TABLES WITH LOB COLUMNS
PROMPT ============================================================

SELECT
    OWNER,
    COUNT(DISTINCT TABLE_NAME) AS TABLES_WITH_LOBS,
    COUNT(*) AS TOTAL_LOB_COLUMNS
FROM DBA_LOBS
GROUP BY OWNER
ORDER BY TOTAL_LOB_COLUMNS DESC;

PROMPT
PROMPT ============================================================
PROMPT 11. SCHEMA DDL ACTIVITY
PROMPT ============================================================

SELECT
    OWNER,
    MAX(LAST_DDL_TIME) AS LAST_DDL_TIME,
    COUNT(*) AS TOTAL_OBJECTS
FROM DBA_OBJECTS
WHERE ORACLE_MAINTAINED = 'N'
GROUP BY OWNER
ORDER BY LAST_DDL_TIME DESC;

PROMPT
PROMPT ============================================================
PROMPT 12. SCHEMA INVENTORY SUMMARY
PROMPT ============================================================

SELECT
    COUNT(DISTINCT OWNER) AS TOTAL_SCHEMAS,
    COUNT(*) AS TOTAL_OBJECTS,
    SUM(CASE WHEN STATUS = 'INVALID' THEN 1 ELSE 0 END)
        AS INVALID_OBJECTS
FROM DBA_OBJECTS
WHERE ORACLE_MAINTAINED = 'N';

PROMPT
PROMPT ============================================================
PROMPT SCHEMA INVENTORY COMPLETED
PROMPT ============================================================

SPOOL OFF
