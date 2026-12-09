-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : unsupported_objects.sql.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/01-source-assessment/unsupported_objects.sql.sql
-- Purpose      : Identify Oracle objects requiring migration review
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

--   This is a migration screening report.
--   It does not declare every listed object unsupported.
-- ============================================================

SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 100
SET LINESIZE 250
SET TRIMSPOOL ON
SET TAB OFF

COLUMN OWNER FORMAT A25
COLUMN OBJECT_NAME FORMAT A45
COLUMN OBJECT_TYPE FORMAT A30
COLUMN STATUS FORMAT A12
COLUMN TABLE_NAME FORMAT A40
COLUMN TRIGGER_NAME FORMAT A40
COLUMN TRIGGER_TYPE FORMAT A30
COLUMN TRIGGERING_EVENT FORMAT A40
COLUMN DIRECTORY_NAME FORMAT A35
COLUMN DIRECTORY_PATH FORMAT A90
COLUMN DB_LINK FORMAT A45
COLUMN HOST FORMAT A70
COLUMN QUEUE_NAME FORMAT A40
COLUMN QUEUE_TABLE FORMAT A40
COLUMN TYPE_NAME FORMAT A40
COLUMN TYPECODE FORMAT A20
COLUMN SYNONYM_NAME FORMAT A40
COLUMN TABLE_OWNER FORMAT A25
COLUMN TABLE_NAME FORMAT A40
COLUMN EDITION_NAME FORMAT A30

SPOOL unsupported_objects_output.txt

PROMPT
PROMPT ============================================================
PROMPT 1. DATABASE OBJECT INVENTORY BY OWNER AND TYPE
PROMPT ============================================================

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
GROUP BY OWNER, OBJECT_TYPE
ORDER BY OWNER, OBJECT_COUNT DESC;

PROMPT
PROMPT ============================================================
PROMPT 2. JAVA OBJECTS
PROMPT ============================================================

SELECT
    OWNER,
    OBJECT_NAME,
    OBJECT_TYPE,
    STATUS,
    CREATED,
    LAST_DDL_TIME
FROM DBA_OBJECTS
WHERE OBJECT_TYPE IN (
    'JAVA CLASS',
    'JAVA SOURCE',
    'JAVA RESOURCE'
)
ORDER BY OWNER, OBJECT_TYPE, OBJECT_NAME;

PROMPT
PROMPT ============================================================
PROMPT 3. DATABASE TRIGGERS
PROMPT ============================================================

SELECT
    OWNER,
    TRIGGER_NAME,
    TRIGGER_TYPE,
    TRIGGERING_EVENT,
    TABLE_OWNER,
    TABLE_NAME,
    STATUS
FROM DBA_TRIGGERS
WHERE OWNER NOT IN (
    'SYS', 'SYSTEM', 'XDB', 'MDSYS'
)
ORDER BY OWNER, TRIGGER_NAME;

PROMPT
PROMPT ============================================================
PROMPT 4. MATERIALIZED VIEWS
PROMPT ============================================================

SELECT
    OWNER,
    MVIEW_NAME,
    CONTAINER_NAME,
    QUERY,
    UPDATABLE,
    REFRESH_MODE,
    REFRESH_METHOD,
    LAST_REFRESH_TYPE,
    STALENESS
FROM DBA_MVIEWS
WHERE OWNER NOT IN (
    'SYS', 'SYSTEM', 'XDB', 'MDSYS'
)
ORDER BY OWNER, MVIEW_NAME;

PROMPT
PROMPT ============================================================
PROMPT 5. EXTERNAL TABLES
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    TYPE_NAME,
    DEFAULT_DIRECTORY_NAME,
    ACCESS_TYPE
FROM DBA_EXTERNAL_TABLES
WHERE OWNER NOT IN (
    'SYS', 'SYSTEM', 'XDB', 'MDSYS'
)
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT ============================================================
PROMPT 6. DATABASE DIRECTORY OBJECTS
PROMPT ============================================================

SELECT
    OWNER,
    DIRECTORY_NAME,
    DIRECTORY_PATH
FROM DBA_DIRECTORIES
ORDER BY OWNER, DIRECTORY_NAME;

PROMPT
PROMPT ============================================================
PROMPT 7. DATABASE LINKS
PROMPT ============================================================

SELECT
    OWNER,
    DB_LINK,
    USERNAME,
    HOST,
    CREATED
FROM DBA_DB_LINKS
ORDER BY OWNER, DB_LINK;

PROMPT
PROMPT ============================================================
PROMPT 8. ADVANCED QUEUING QUEUES
PROMPT ============================================================

SELECT
    OWNER,
    NAME AS QUEUE_NAME,
    QUEUE_TABLE,
    QUEUE_TYPE,
    ENQUEUE_ENABLED,
    DEQUEUE_ENABLED
FROM DBA_QUEUES
WHERE OWNER NOT IN (
    'SYS', 'SYSTEM'
)
ORDER BY OWNER, NAME;

PROMPT
PROMPT ============================================================
PROMPT 9. USER-DEFINED DATABASE TYPES
PROMPT ============================================================

SELECT
    OWNER,
    TYPE_NAME,
    TYPECODE,
    ATTRIBUTES,
    METHODS,
    PREDEFINED,
    INCOMPLETE
FROM DBA_TYPES
WHERE OWNER NOT IN (
    'SYS', 'SYSTEM', 'XDB', 'MDSYS'
)
ORDER BY OWNER, TYPE_NAME;

PROMPT
PROMPT ============================================================
PROMPT 10. PUBLIC SYNONYMS
PROMPT ============================================================

SELECT
    OWNER,
    SYNONYM_NAME,
    TABLE_OWNER,
    TABLE_NAME,
    DB_LINK
FROM DBA_SYNONYMS
WHERE OWNER = 'PUBLIC'
ORDER BY SYNONYM_NAME;

PROMPT
PROMPT ============================================================
PROMPT 11. EDITIONING OBJECTS
PROMPT ============================================================

SELECT
    OWNER,
    OBJECT_NAME,
    OBJECT_TYPE,
    STATUS,
    EDITION_NAME
FROM DBA_OBJECTS
WHERE EDITION_NAME IS NOT NULL
  AND OWNER NOT IN (
      'SYS', 'SYSTEM'
  )
ORDER BY OWNER, EDITION_NAME, OBJECT_TYPE, OBJECT_NAME;

PROMPT
PROMPT ============================================================
PROMPT 12. EDITIONS CONFIGURED IN DATABASE
PROMPT ============================================================

SELECT
    EDITION_NAME,
    PARENT_EDITION_NAME,
    USABLE
FROM DBA_EDITIONS
ORDER BY EDITION_NAME;

PROMPT
PROMPT ============================================================
PROMPT 13. INVALID SPECIALIZED OBJECTS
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
      'JAVA CLASS',
      'JAVA SOURCE',
      'JAVA RESOURCE',
      'MATERIALIZED VIEW',
      'TRIGGER',
      'TYPE',
      'TYPE BODY'
  )
ORDER BY OWNER, OBJECT_TYPE, OBJECT_NAME;

PROMPT
PROMPT ============================================================
PROMPT 14. MIGRATION REVIEW SUMMARY BY OBJECT TYPE
PROMPT ============================================================

SELECT
    OBJECT_TYPE,
    COUNT(*) AS TOTAL_OBJECTS,
    SUM(CASE WHEN STATUS = 'INVALID' THEN 1 ELSE 0 END)
        AS INVALID_OBJECTS
FROM DBA_OBJECTS
WHERE OWNER NOT IN (
    'SYS', 'SYSTEM', 'DBSNMP', 'OUTLN',
    'XDB', 'MDSYS', 'CTXSYS', 'ORDSYS', 'WMSYS'
)
AND OBJECT_TYPE IN (
    'JAVA CLASS',
    'JAVA SOURCE',
    'JAVA RESOURCE',
    'TRIGGER',
    'MATERIALIZED VIEW',
    'TYPE',
    'TYPE BODY',
    'SYNONYM',
    'PROCEDURE',
    'FUNCTION',
    'PACKAGE',
    'PACKAGE BODY'
)
GROUP BY OBJECT_TYPE
ORDER BY TOTAL_OBJECTS DESC;

PROMPT
PROMPT ============================================================
PROMPT 15. SPECIALIZED OBJECT COUNTS
PROMPT ============================================================

SELECT
    'JAVA OBJECTS' AS CATEGORY,
    COUNT(*) AS TOTAL_COUNT
FROM DBA_OBJECTS
WHERE OBJECT_TYPE IN (
    'JAVA CLASS', 'JAVA SOURCE', 'JAVA RESOURCE'
)
UNION ALL
SELECT 'TRIGGERS', COUNT(*) FROM DBA_TRIGGERS
UNION ALL
SELECT 'MATERIALIZED VIEWS', COUNT(*) FROM DBA_MVIEWS
UNION ALL
SELECT 'EXTERNAL TABLES', COUNT(*) FROM DBA_EXTERNAL_TABLES
UNION ALL
SELECT 'DATABASE LINKS', COUNT(*) FROM DBA_DB_LINKS
UNION ALL
SELECT 'DATABASE DIRECTORIES', COUNT(*) FROM DBA_DIRECTORIES
UNION ALL
SELECT 'ADVANCED QUEUING QUEUES', COUNT(*) FROM DBA_QUEUES
UNION ALL
SELECT 'USER-DEFINED TYPES', COUNT(*) FROM DBA_TYPES;

PROMPT
PROMPT ============================================================
PROMPT UNSUPPORTED OBJECT ASSESSMENT COMPLETED
PROMPT ============================================================

SPOOL OFF

SET ECHO OFF
