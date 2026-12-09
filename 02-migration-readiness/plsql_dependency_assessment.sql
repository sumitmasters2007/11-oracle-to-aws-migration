-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : plsql_dependency_assessment.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/02-migration-readiness/plsql_dependency_assessment.sql
-- Purpose      : Assess PL/SQL code and dependencies for AWS migration
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Important:
--   Text searches are screening indicators, not full static analysis.
--   Dynamic SQL and wrapped PL/SQL require additional investigation.
-- ============================================================


SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 100
SET LINESIZE 250
SET TRIMSPOOL ON
SET TAB OFF
SET LONG 5000

COLUMN OWNER FORMAT A25
COLUMN NAME FORMAT A40
COLUMN TYPE FORMAT A25
COLUMN REFERENCED_OWNER FORMAT A25
COLUMN REFERENCED_NAME FORMAT A40
COLUMN REFERENCED_TYPE FORMAT A25
COLUMN OBJECT_NAME FORMAT A40
COLUMN STATUS FORMAT A12
COLUMN FEATURE FORMAT A40
COLUMN SOURCE_LINES FORMAT 99999999
COLUMN SOURCE_SIZE_KB FORMAT 999999.99
COLUMN TEXT FORMAT A100 WORD_WRAPPED

SPOOL plsql_dependency_assessment_output.txt

PROMPT
PROMPT ============================================================
PROMPT 1. PL/SQL OBJECT INVENTORY
PROMPT ============================================================

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OBJECT_TYPE IN (
    'PROCEDURE',
    'FUNCTION',
    'PACKAGE',
    'PACKAGE BODY',
    'TRIGGER',
    'TYPE',
    'TYPE BODY'
)
AND OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
GROUP BY OWNER, OBJECT_TYPE
ORDER BY OWNER, OBJECT_TYPE;

PROMPT
PROMPT ============================================================
PROMPT 2. INVALID PL/SQL OBJECTS
PROMPT ============================================================

SELECT
    OWNER,
    OBJECT_NAME,
    OBJECT_TYPE,
    STATUS,
    LAST_DDL_TIME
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
AND OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
ORDER BY OWNER, OBJECT_TYPE, OBJECT_NAME;

PROMPT
PROMPT ============================================================
PROMPT 3. PACKAGE SPECIFICATION AND BODY INVENTORY
PROMPT ============================================================

SELECT
    S.OWNER,
    S.OBJECT_NAME AS PACKAGE_NAME,
    S.STATUS AS SPECIFICATION_STATUS,
    B.STATUS AS BODY_STATUS
FROM DBA_OBJECTS S
LEFT JOIN DBA_OBJECTS B
    ON B.OWNER = S.OWNER
   AND B.OBJECT_NAME = S.OBJECT_NAME
   AND B.OBJECT_TYPE = 'PACKAGE BODY'
WHERE S.OBJECT_TYPE = 'PACKAGE'
AND S.OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
ORDER BY S.OWNER, S.OBJECT_NAME;

PROMPT
PROMPT ============================================================
PROMPT 4. PL/SQL OBJECT DEPENDENCIES
PROMPT ============================================================

SELECT
    OWNER,
    NAME,
    TYPE,
    REFERENCED_OWNER,
    REFERENCED_NAME,
    REFERENCED_TYPE,
    DEPENDENCY_TYPE
FROM DBA_DEPENDENCIES
WHERE TYPE IN (
    'PROCEDURE',
    'FUNCTION',
    'PACKAGE',
    'PACKAGE BODY',
    'TRIGGER',
    'TYPE',
    'TYPE BODY'
)
AND OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
ORDER BY OWNER, NAME, REFERENCED_OWNER, REFERENCED_NAME;

PROMPT
PROMPT ============================================================
PROMPT 5. REFERENCES TO ORACLE-SPECIFIC PACKAGES
PROMPT ============================================================

SELECT
    OWNER,
    NAME,
    TYPE,
    REFERENCED_OWNER,
    REFERENCED_NAME,
    REFERENCED_TYPE
FROM DBA_DEPENDENCIES
WHERE REFERENCED_OWNER IN (
    'DBMS_STANDARD',
    'DBMS_SQL',
    'DBMS_JOB',
    'DBMS_SCHEDULER',
    'DBMS_LOB',
    'DBMS_XMLGEN',
    'DBMS_AQ',
    'DBMS_AQADM',
    'UTL_FILE',
    'UTL_HTTP',
    'UTL_SMTP',
    'UTL_TCP',
    'UTL_MAIL',
    'DBMS_CRYPTO',
    'DBMS_RANDOM',
    'DBMS_STATS',
    'DBMS_LOCK',
    'DBMS_PIPE',
    'DBMS_ALERT'
)
AND OWNER NOT IN (
    'SYS', 'SYSTEM'
)
ORDER BY OWNER, NAME, REFERENCED_OWNER, REFERENCED_NAME;

PROMPT
PROMPT ============================================================
PROMPT 6. DATABASE LINK REFERENCES IN PL/SQL SOURCE
PROMPT ============================================================

SELECT DISTINCT
    OWNER,
    NAME,
    TYPE,
    LINE,
    TEXT
FROM DBA_SOURCE
WHERE TYPE IN (
    'PROCEDURE',
    'FUNCTION',
    'PACKAGE',
    'PACKAGE BODY',
    'TRIGGER',
    'TYPE',
    'TYPE BODY'
)
AND INSTR(TEXT, '@') > 0
AND OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
ORDER BY OWNER, NAME, TYPE, LINE;

PROMPT
PROMPT ============================================================
PROMPT 7. DYNAMIC SQL REFERENCES
PROMPT ============================================================

SELECT
    OWNER,
    NAME,
    TYPE,
    LINE,
    TEXT
FROM DBA_SOURCE
WHERE TYPE IN (
    'PROCEDURE',
    'FUNCTION',
    'PACKAGE',
    'PACKAGE BODY',
    'TRIGGER',
    'TYPE',
    'TYPE BODY'
)
AND (
    UPPER(TEXT) LIKE '%EXECUTE IMMEDIATE%'
    OR UPPER(TEXT) LIKE '%DBMS_SQL%'
)
AND OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
ORDER BY OWNER, NAME, TYPE, LINE;

PROMPT
PROMPT ============================================================
PROMPT 8. AUTONOMOUS TRANSACTION REFERENCES
PROMPT ============================================================

SELECT
    OWNER,
    NAME,
    TYPE,
    LINE,
    TEXT
FROM DBA_SOURCE
WHERE TYPE IN (
    'PROCEDURE',
    'FUNCTION',
    'PACKAGE',
    'PACKAGE BODY',
    'TRIGGER'
)
AND UPPER(TEXT) LIKE '%AUTONOMOUS_TRANSACTION%'
AND OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
ORDER BY OWNER, NAME, TYPE, LINE;

PROMPT
PROMPT ============================================================
PROMPT 9. BULK PROCESSING REFERENCES
PROMPT ============================================================

SELECT
    OWNER,
    NAME,
    TYPE,
    LINE,
    TEXT
FROM DBA_SOURCE
WHERE TYPE IN (
    'PROCEDURE',
    'FUNCTION',
    'PACKAGE',
    'PACKAGE BODY'
)
AND (
    UPPER(TEXT) LIKE '%BULK COLLECT%'
    OR UPPER(TEXT) LIKE '%FORALL%'
)
AND OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
ORDER BY OWNER, NAME, TYPE, LINE;

PROMPT
PROMPT ============================================================
PROMPT 10. EXCEPTION HANDLING REFERENCES
PROMPT ============================================================

SELECT
    OWNER,
    NAME,
    TYPE,
    COUNT(*) AS EXCEPTION_REFERENCE_LINES
FROM DBA_SOURCE
WHERE TYPE IN (
    'PROCEDURE',
    'FUNCTION',
    'PACKAGE',
    'PACKAGE BODY',
    'TRIGGER'
)
AND UPPER(TEXT) LIKE '%EXCEPTION%'
AND OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
GROUP BY OWNER, NAME, TYPE
ORDER BY EXCEPTION_REFERENCE_LINES DESC;

PROMPT
PROMPT ============================================================
PROMPT 11. PL/SQL SOURCE SIZE BY OBJECT
PROMPT ============================================================

SELECT
    OWNER,
    NAME,
    TYPE,
    COUNT(*) AS SOURCE_LINES,
    ROUND(SUM(LENGTH(TEXT)) / 1024, 2) AS SOURCE_SIZE_KB
FROM DBA_SOURCE
WHERE TYPE IN (
    'PROCEDURE',
    'FUNCTION',
    'PACKAGE',
    'PACKAGE BODY',
    'TRIGGER',
    'TYPE',
    'TYPE BODY'
)
AND OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
GROUP BY OWNER, NAME, TYPE
ORDER BY SOURCE_SIZE_KB DESC;

PROMPT
PROMPT ============================================================
PROMPT 12. OBJECTS WITH COMPILATION ERRORS
PROMPT ============================================================

SELECT
    OWNER,
    NAME,
    TYPE,
    LINE,
    POSITION,
    TEXT
FROM DBA_ERRORS
WHERE ATTRIBUTE = 'ERROR'
AND TYPE IN (
    'PROCEDURE',
    'FUNCTION',
    'PACKAGE',
    'PACKAGE BODY',
    'TRIGGER',
    'TYPE',
    'TYPE BODY'
)
AND OWNER NOT IN (
    'SYS', 'SYSTEM'
)
ORDER BY OWNER, NAME, SEQUENCE;

PROMPT
PROMPT ============================================================
PROMPT 13. PL/SQL OBJECT COUNTS BY STATUS
PROMPT ============================================================

SELECT
    OWNER,
    STATUS,
    COUNT(*) AS OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OBJECT_TYPE IN (
    'PROCEDURE',
    'FUNCTION',
    'PACKAGE',
    'PACKAGE BODY',
    'TRIGGER',
    'TYPE',
    'TYPE BODY'
)
AND OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
GROUP BY OWNER, STATUS
ORDER BY OWNER, STATUS;

PROMPT
PROMPT ============================================================
PROMPT 14. PL/SQL MIGRATION ASSESSMENT SUMMARY
PROMPT ============================================================

SELECT
    COUNT(*) AS TOTAL_PLSQL_OBJECTS,
    SUM(CASE WHEN STATUS = 'VALID' THEN 1 ELSE 0 END)
        AS VALID_OBJECTS,
    SUM(CASE WHEN STATUS = 'INVALID' THEN 1 ELSE 0 END)
        AS INVALID_OBJECTS
FROM DBA_OBJECTS
WHERE OBJECT_TYPE IN (
    'PROCEDURE',
    'FUNCTION',
    'PACKAGE',
    'PACKAGE BODY',
    'TRIGGER',
    'TYPE',
    'TYPE BODY'
)
AND OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
);

PROMPT
PROMPT ============================================================
PROMPT PL/SQL DEPENDENCY ASSESSMENT COMPLETED
PROMPT ============================================================

SPOOL OFF

SET ECHO OFF
