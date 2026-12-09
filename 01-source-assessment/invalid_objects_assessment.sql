-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : invalid_objects_assessment.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/01-source-assessment/invalid_objects_assessment.sql
-- Purpose      : Identify invalid Oracle objects before migration
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access
-- Important: Do not automatically recompile every invalid object during assessment. First investigate the underlying errors, Oracle PL/SQL packages, triggers, and -- procedures may require rewriting for PostgreSQL
-- ============================================================

SET PAGESIZE 100
SET LINESIZE 240
SET FEEDBACK ON
SET VERIFY OFF
SET TRIMSPOOL ON

COLUMN OWNER FORMAT A25
COLUMN OBJECT_NAME FORMAT A45
COLUMN OBJECT_TYPE FORMAT A25
COLUMN STATUS FORMAT A15
COLUMN REFERENCED_OWNER FORMAT A25
COLUMN REFERENCED_NAME FORMAT A40
COLUMN REFERENCED_TYPE FORMAT A25
COLUMN ERROR_TEXT FORMAT A90
COLUMN CREATED FORMAT A20
COLUMN LAST_DDL_TIME FORMAT A20

SPOOL invalid_objects_assessment.lst

PROMPT ============================================================
PROMPT 1. TOTAL INVALID OBJECTS
PROMPT ============================================================

SELECT
    COUNT(*) AS TOTAL_INVALID_OBJECTS
FROM DBA_OBJECTS
WHERE STATUS = 'INVALID'
AND ORACLE_MAINTAINED = 'N';

PROMPT
PROMPT ============================================================
PROMPT 2. INVALID OBJECTS BY SCHEMA
PROMPT ============================================================

SELECT
    OWNER,
    COUNT(*) AS INVALID_OBJECT_COUNT
FROM DBA_OBJECTS
WHERE STATUS = 'INVALID'
AND ORACLE_MAINTAINED = 'N'
GROUP BY OWNER
ORDER BY INVALID_OBJECT_COUNT DESC;

PROMPT
PROMPT ============================================================
PROMPT 3. INVALID OBJECTS BY OBJECT TYPE
PROMPT ============================================================

SELECT
    OBJECT_TYPE,
    COUNT(*) AS INVALID_OBJECT_COUNT
FROM DBA_OBJECTS
WHERE STATUS = 'INVALID'
AND ORACLE_MAINTAINED = 'N'
GROUP BY OBJECT_TYPE
ORDER BY INVALID_OBJECT_COUNT DESC;

PROMPT
PROMPT ============================================================
PROMPT 4. COMPLETE INVALID OBJECT INVENTORY
PROMPT ============================================================

SELECT
    OWNER,
    OBJECT_NAME,
    OBJECT_TYPE,
    STATUS,
    CREATED,
    LAST_DDL_TIME
FROM DBA_OBJECTS
WHERE STATUS = 'INVALID'
AND ORACLE_MAINTAINED = 'N'
ORDER BY OWNER, OBJECT_TYPE, OBJECT_NAME;

PROMPT
PROMPT ============================================================
PROMPT 5. INVALID OBJECT COMPILATION ERRORS
PROMPT ============================================================

SELECT
    OWNER,
    NAME AS OBJECT_NAME,
    TYPE AS OBJECT_TYPE,
    LINE,
    POSITION,
    TEXT AS ERROR_TEXT
FROM DBA_ERRORS
WHERE ATTRIBUTE = 'ERROR'
ORDER BY OWNER, NAME, SEQUENCE;

PROMPT
PROMPT ============================================================
PROMPT 6. INVALID OBJECT DEPENDENCIES
PROMPT ============================================================

SELECT
    D.OWNER,
    D.NAME AS OBJECT_NAME,
    D.TYPE AS OBJECT_TYPE,
    D.REFERENCED_OWNER,
    D.REFERENCED_NAME,
    D.REFERENCED_TYPE
FROM DBA_DEPENDENCIES D
JOIN DBA_OBJECTS O
    ON O.OWNER = D.OWNER
   AND O.OBJECT_NAME = D.NAME
   AND O.OBJECT_TYPE = D.TYPE
WHERE O.STATUS = 'INVALID'
AND O.ORACLE_MAINTAINED = 'N'
ORDER BY D.OWNER, D.NAME;

PROMPT
PROMPT ============================================================
PROMPT 7. INVALID PL/SQL OBJECTS
PROMPT ============================================================

SELECT
    OWNER,
    OBJECT_NAME,
    OBJECT_TYPE,
    STATUS
FROM DBA_OBJECTS
WHERE STATUS = 'INVALID'
AND OBJECT_TYPE IN (
    'PROCEDURE',
    'FUNCTION',
    'PACKAGE',
    'PACKAGE BODY',
    'TRIGGER',
    'TYPE',
    'TYPE BODY'
)
AND ORACLE_MAINTAINED = 'N'
ORDER BY OWNER, OBJECT_TYPE, OBJECT_NAME;

PROMPT
PROMPT ============================================================
PROMPT 8. INVALID VIEWS
PROMPT ============================================================

SELECT
    OWNER,
    VIEW_NAME,
    TEXT_LENGTH
FROM DBA_VIEWS
WHERE OWNER IN (
    SELECT OWNER
    FROM DBA_OBJECTS
    WHERE STATUS = 'INVALID'
    AND OBJECT_TYPE = 'VIEW'
    AND ORACLE_MAINTAINED = 'N'
)
ORDER BY OWNER, VIEW_NAME;

PROMPT
PROMPT ============================================================
PROMPT 9. INVALID OBJECTS RECENTLY MODIFIED
PROMPT ============================================================

SELECT
    OWNER,
    OBJECT_NAME,
    OBJECT_TYPE,
    LAST_DDL_TIME
FROM DBA_OBJECTS
WHERE STATUS = 'INVALID'
AND ORACLE_MAINTAINED = 'N'
AND LAST_DDL_TIME >= SYSDATE - 30
ORDER BY LAST_DDL_TIME DESC;

PROMPT
PROMPT ============================================================
PROMPT 10. INVALID OBJECT SUMMARY BY SCHEMA AND TYPE
PROMPT ============================================================

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS INVALID_COUNT
FROM DBA_OBJECTS
WHERE STATUS = 'INVALID'
AND ORACLE_MAINTAINED = 'N'
GROUP BY OWNER, OBJECT_TYPE
ORDER BY OWNER, INVALID_COUNT DESC;

PROMPT
PROMPT ============================================================
PROMPT 11. OBJECT COMPILATION ERROR SUMMARY
PROMPT ============================================================

SELECT
    OWNER,
    TYPE AS OBJECT_TYPE,
    COUNT(*) AS ERROR_COUNT
FROM DBA_ERRORS
WHERE ATTRIBUTE = 'ERROR'
GROUP BY OWNER, TYPE
ORDER BY ERROR_COUNT DESC;

PROMPT
PROMPT ============================================================
PROMPT INVALID OBJECT ASSESSMENT COMPLETED
PROMPT ============================================================

SPOOL OFF
