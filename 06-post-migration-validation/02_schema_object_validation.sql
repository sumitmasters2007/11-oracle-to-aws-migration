
-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 02_schema_object_validation.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/06-post-migration-validation/02_schema_object_validation.sql
-- Purpose:
-- Validate schema objects after Oracle database migration.
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Important:
--   This script is read-only.
--   It does not compile, create, or modify database objects.
============================================================


SET LINESIZE 220
SET PAGESIZE 100
SET VERIFY OFF
SET FEEDBACK ON
SET TRIMSPOOL ON

DEFINE SCHEMA_NAME = PORTAL

PROMPT
PROMPT ================================================================
PROMPT POST-MIGRATION SCHEMA OBJECT VALIDATION
PROMPT ================================================================

-- =====================================================================
-- 01. SCHEMA OBJECT SUMMARY
-- =====================================================================

PROMPT
PROMPT 01. SCHEMA OBJECT SUMMARY

SELECT
    OWNER,
    OBJECT_TYPE,
    STATUS,
    COUNT(*) AS OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
GROUP BY OWNER, OBJECT_TYPE, STATUS
ORDER BY OBJECT_TYPE, STATUS;

-- =====================================================================
-- 02. TOTAL OBJECT COUNT
-- =====================================================================

PROMPT
PROMPT 02. TOTAL OBJECT COUNT

SELECT
    OWNER,
    COUNT(*) AS TOTAL_OBJECTS,
    SUM(CASE WHEN STATUS = 'VALID' THEN 1 ELSE 0 END)
        AS VALID_OBJECTS,
    SUM(CASE WHEN STATUS <> 'VALID' THEN 1 ELSE 0 END)
        AS INVALID_OBJECTS
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
GROUP BY OWNER;

-- =====================================================================
-- 03. TABLE INVENTORY
-- =====================================================================

PROMPT
PROMPT 03. TABLE INVENTORY

SELECT
    OWNER,
    TABLE_NAME,
    TABLESPACE_NAME,
    NUM_ROWS,
    LAST_ANALYZED,
    PARTITIONED,
    TEMPORARY
FROM DBA_TABLES
WHERE OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY TABLE_NAME;

-- =====================================================================
-- 04. VIEW INVENTORY
-- =====================================================================

PROMPT
PROMPT 04. VIEW INVENTORY

SELECT
    OWNER,
    VIEW_NAME,
    TEXT_LENGTH,
    READ_ONLY
FROM DBA_VIEWS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY VIEW_NAME;

-- =====================================================================
-- 05. MATERIALIZED VIEW INVENTORY
-- =====================================================================

PROMPT
PROMPT 05. MATERIALIZED VIEW INVENTORY

SELECT
    OWNER,
    MVIEW_NAME,
    CONTAINER_NAME,
    REFRESH_MODE,
    REFRESH_METHOD,
    LAST_REFRESH_TYPE,
    STALENESS,
    COMPILE_STATE
FROM DBA_MVIEWS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY MVIEW_NAME;

-- =====================================================================
-- 06. INDEX INVENTORY
-- =====================================================================

PROMPT
PROMPT 06. INDEX INVENTORY

SELECT
    OWNER,
    INDEX_NAME,
    TABLE_NAME,
    INDEX_TYPE,
    UNIQUENESS,
    STATUS,
    TABLESPACE_NAME
FROM DBA_INDEXES
WHERE OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY TABLE_NAME, INDEX_NAME;

-- =====================================================================
-- 07. SEQUENCE INVENTORY
-- =====================================================================

PROMPT
PROMPT 07. SEQUENCE INVENTORY

SELECT
    SEQUENCE_OWNER,
    SEQUENCE_NAME,
    MIN_VALUE,
    MAX_VALUE,
    INCREMENT_BY,
    CYCLE_FLAG,
    ORDER_FLAG,
    CACHE_SIZE,
    LAST_NUMBER
FROM DBA_SEQUENCES
WHERE SEQUENCE_OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY SEQUENCE_NAME;

-- Note:
-- LAST_NUMBER is not necessarily the next value returned by NEXTVAL.
-- Cached sequences and concurrent activity can affect its interpretation.

-- =====================================================================
-- 08. PROCEDURE INVENTORY
-- =====================================================================

PROMPT
PROMPT 08. PROCEDURE INVENTORY

SELECT
    OWNER,
    OBJECT_NAME,
    STATUS,
    CREATED,
    LAST_DDL_TIME
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND OBJECT_TYPE = 'PROCEDURE'
ORDER BY OBJECT_NAME;

-- =====================================================================
-- 09. FUNCTION INVENTORY
-- =====================================================================

PROMPT
PROMPT 09. FUNCTION INVENTORY

SELECT
    OWNER,
    OBJECT_NAME,
    STATUS,
    CREATED,
    LAST_DDL_TIME
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND OBJECT_TYPE = 'FUNCTION'
ORDER BY OBJECT_NAME;

-- =====================================================================
-- 10. PACKAGE INVENTORY
-- =====================================================================

PROMPT
PROMPT 10. PACKAGE INVENTORY

SELECT
    OWNER,
    OBJECT_NAME,
    STATUS,
    CREATED,
    LAST_DDL_TIME
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND OBJECT_TYPE IN ('PACKAGE', 'PACKAGE BODY')
ORDER BY OBJECT_NAME, OBJECT_TYPE;

-- =====================================================================
-- 11. TRIGGER INVENTORY
-- =====================================================================

PROMPT
PROMPT 11. TRIGGER INVENTORY

SELECT
    OWNER,
    TRIGGER_NAME,
    TABLE_OWNER,
    TABLE_NAME,
    TRIGGER_TYPE,
    TRIGGERING_EVENT,
    STATUS
FROM DBA_TRIGGERS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY TABLE_NAME, TRIGGER_NAME;

-- =====================================================================
-- 12. SYNONYM INVENTORY
-- =====================================================================

PROMPT
PROMPT 12. SYNONYM INVENTORY

SELECT
    OWNER,
    SYNONYM_NAME,
    TABLE_OWNER,
    TABLE_NAME,
    DB_LINK
FROM DBA_SYNONYMS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY SYNONYM_NAME;

-- =====================================================================
-- 13. DATABASE LINK INVENTORY
-- =====================================================================

PROMPT
PROMPT 13. DATABASE LINK INVENTORY

SELECT
    OWNER,
    DB_LINK,
    USERNAME,
    HOST,
    CREATED
FROM DBA_DB_LINKS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
   OR OWNER = 'PUBLIC'
ORDER BY OWNER, DB_LINK;

-- =====================================================================
-- 14. INVALID OBJECTS
-- =====================================================================

PROMPT
PROMPT 14. INVALID OBJECTS

SELECT
    OWNER,
    OBJECT_TYPE,
    OBJECT_NAME,
    STATUS,
    CREATED,
    LAST_DDL_TIME
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND STATUS <> 'VALID'
ORDER BY OBJECT_TYPE, OBJECT_NAME;

-- =====================================================================
-- 15. OBJECT COMPILATION ERRORS
-- =====================================================================

PROMPT
PROMPT 15. OBJECT COMPILATION ERRORS

SELECT
    OWNER,
    NAME,
    TYPE,
    LINE,
    POSITION,
    TEXT
FROM DBA_ERRORS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY NAME, TYPE, SEQUENCE;

-- =====================================================================
-- 16. OBJECT DEPENDENCIES
-- =====================================================================

PROMPT
PROMPT 16. OBJECT DEPENDENCIES

SELECT
    OWNER,
    NAME,
    TYPE,
    REFERENCED_OWNER,
    REFERENCED_NAME,
    REFERENCED_TYPE,
    DEPENDENCY_TYPE
FROM DBA_DEPENDENCIES
WHERE OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY NAME, REFERENCED_OWNER, REFERENCED_NAME;

-- =====================================================================
-- 17. OBJECTS CREATED OR MODIFIED RECENTLY
-- =====================================================================

PROMPT
PROMPT 17. RECENTLY MODIFIED OBJECTS

SELECT
    OWNER,
    OBJECT_NAME,
    OBJECT_TYPE,
    CREATED,
    LAST_DDL_TIME,
    STATUS
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND LAST_DDL_TIME >= SYSDATE - 30
ORDER BY LAST_DDL_TIME DESC;

-- =====================================================================
-- 18. PARTITIONED TABLE INVENTORY
-- =====================================================================

PROMPT
PROMPT 18. PARTITIONED TABLE INVENTORY

SELECT
    OWNER,
    TABLE_NAME,
    PARTITIONING_TYPE,
    SUBPARTITIONING_TYPE,
    PARTITION_COUNT,
    STATUS
FROM DBA_PART_TABLES
WHERE OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY TABLE_NAME;

-- =====================================================================
-- 19. LOB OBJECT INVENTORY
-- =====================================================================

PROMPT
PROMPT 19. LOB OBJECT INVENTORY

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    SEGMENT_NAME,
    INDEX_NAME,
    TABLESPACE_NAME,
    SECUREFILE,
    IN_ROW
FROM DBA_LOBS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY TABLE_NAME, COLUMN_NAME;

-- =====================================================================
-- 20. OBJECT COUNT BY TYPE
-- =====================================================================

PROMPT
PROMPT 20. OBJECT COUNT BY TYPE

SELECT
    OBJECT_TYPE,
    COUNT(*) AS OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
GROUP BY OBJECT_TYPE
ORDER BY OBJECT_TYPE;

-- =====================================================================
-- 21. OBJECT VALIDATION SUMMARY
-- =====================================================================

PROMPT
PROMPT 21. OBJECT VALIDATION SUMMARY

SELECT
    'TOTAL OBJECTS' AS CHECK_NAME,
    COUNT(*) AS OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')

UNION ALL

SELECT
    'INVALID OBJECTS',
    COUNT(*)
FROM DBA_OBJECTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND STATUS <> 'VALID'

UNION ALL

SELECT
    'TABLES',
    COUNT(*)
FROM DBA_TABLES
WHERE OWNER = UPPER('&&SCHEMA_NAME')

UNION ALL

SELECT
    'VIEWS',
    COUNT(*)
FROM DBA_VIEWS
WHERE OWNER = UPPER('&&SCHEMA_NAME')

UNION ALL

SELECT
    'INDEXES',
    COUNT(*)
FROM DBA_INDEXES
WHERE OWNER = UPPER('&&SCHEMA_NAME')

UNION ALL

SELECT
    'SEQUENCES',
    COUNT(*)
FROM DBA_SEQUENCES
WHERE SEQUENCE_OWNER = UPPER('&&SCHEMA_NAME')

UNION ALL

SELECT
    'TRIGGERS',
    COUNT(*)
FROM DBA_TRIGGERS
WHERE OWNER = UPPER('&&SCHEMA_NAME');

PROMPT
PROMPT ================================================================
PROMPT SCHEMA OBJECT VALIDATION COMPLETED
PROMPT ================================================================
PROMPT Run this script on both source and target databases.
PROMPT Compare object counts and object inventories.
PROMPT Review missing objects and invalid objects before acceptance.
PROMPT ================================================================
