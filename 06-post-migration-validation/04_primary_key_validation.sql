-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 04_primary_key_validation.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/06-post-migration-validation/04_primary_key_validation.sql
-- Purpose:
--   1. Validate primary key constraints after migration.
--   2. Identify tables without primary keys.

-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Important:
--   Run independently on source and target databases.
============================================================


SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET LINESIZE 250
SET PAGESIZE 50000
SET TRIMSPOOL ON

DEFINE SCHEMA_NAME = PORTAL

PROMPT
PROMPT ============================================================
PROMPT PRIMARY KEY VALIDATION
PROMPT ============================================================

-- ============================================================================
-- SECTION 1: DATABASE IDENTIFICATION
-- ============================================================================

SELECT
    NAME,
    DB_UNIQUE_NAME,
    OPEN_MODE,
    DATABASE_ROLE
FROM V$DATABASE;

SELECT
    INSTANCE_NAME,
    HOST_NAME,
    VERSION,
    STATUS
FROM V$INSTANCE;

-- ============================================================================
-- SECTION 2: PRIMARY KEY SUMMARY
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT PRIMARY KEY SUMMARY
PROMPT ============================================================

SELECT
    OWNER,
    COUNT(*) AS TOTAL_PRIMARY_KEYS,
    SUM(
        CASE WHEN STATUS = 'ENABLED' THEN 1 ELSE 0 END
    ) AS ENABLED_PRIMARY_KEYS,
    SUM(
        CASE WHEN STATUS = 'DISABLED' THEN 1 ELSE 0 END
    ) AS DISABLED_PRIMARY_KEYS,
    SUM(
        CASE WHEN VALIDATED = 'VALIDATED' THEN 1 ELSE 0 END
    ) AS VALIDATED_PRIMARY_KEYS,
    SUM(
        CASE WHEN VALIDATED = 'NOT VALIDATED' THEN 1 ELSE 0 END
    ) AS NOT_VALIDATED_PRIMARY_KEYS
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND CONSTRAINT_TYPE = 'P'
GROUP BY OWNER;

-- ============================================================================
-- SECTION 3: PRIMARY KEY CONSTRAINT DETAILS
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT PRIMARY KEY CONSTRAINT DETAILS
PROMPT ============================================================

COLUMN TABLE_NAME FORMAT A35
COLUMN CONSTRAINT_NAME FORMAT A40
COLUMN STATUS FORMAT A12
COLUMN VALIDATED FORMAT A15
COLUMN INDEX_NAME FORMAT A35

SELECT
    C.OWNER,
    C.TABLE_NAME,
    C.CONSTRAINT_NAME,
    C.STATUS,
    C.VALIDATED,
    C.DEFERRABLE,
    C.DEFERRED,
    C.INDEX_NAME
FROM DBA_CONSTRAINTS C
WHERE C.OWNER = UPPER('&&SCHEMA_NAME')
  AND C.CONSTRAINT_TYPE = 'P'
ORDER BY C.TABLE_NAME, C.CONSTRAINT_NAME;

-- ============================================================================
-- SECTION 4: PRIMARY KEY COLUMN DETAILS
-- ============================================================================
-- POSITION identifies the order of columns in a composite primary key.
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT PRIMARY KEY COLUMN DETAILS
PROMPT ============================================================

COLUMN COLUMN_NAME FORMAT A40

SELECT
    C.TABLE_NAME,
    C.CONSTRAINT_NAME,
    CC.POSITION,
    CC.COLUMN_NAME
FROM DBA_CONSTRAINTS C
JOIN DBA_CONS_COLUMNS CC
  ON CC.OWNER = C.OWNER
 AND CC.CONSTRAINT_NAME = C.CONSTRAINT_NAME
 AND CC.TABLE_NAME = C.TABLE_NAME
WHERE C.OWNER = UPPER('&&SCHEMA_NAME')
  AND C.CONSTRAINT_TYPE = 'P'
ORDER BY
    C.TABLE_NAME,
    C.CONSTRAINT_NAME,
    CC.POSITION;

-- ============================================================================
-- SECTION 5: TABLES WITHOUT PRIMARY KEYS
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT TABLES WITHOUT PRIMARY KEYS
PROMPT ============================================================

SELECT
    T.OWNER,
    T.TABLE_NAME,
    T.NUM_ROWS,
    T.LAST_ANALYZED
FROM DBA_TABLES T
WHERE T.OWNER = UPPER('&&SCHEMA_NAME')
  AND T.NESTED = 'NO'
  AND T.SECONDARY = 'N'
  AND NOT EXISTS
  (
      SELECT 1
      FROM DBA_CONSTRAINTS C
      WHERE C.OWNER = T.OWNER
        AND C.TABLE_NAME = T.TABLE_NAME
        AND C.CONSTRAINT_TYPE = 'P'
  )
ORDER BY T.TABLE_NAME;

-- ============================================================================
-- SECTION 6: DISABLED PRIMARY KEYS
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT DISABLED PRIMARY KEYS
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    CONSTRAINT_NAME,
    STATUS,
    VALIDATED
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND CONSTRAINT_TYPE = 'P'
  AND STATUS <> 'ENABLED'
ORDER BY TABLE_NAME;

-- ============================================================================
-- SECTION 7: PRIMARY KEYS NOT VALIDATED
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT PRIMARY KEYS NOT VALIDATED
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    CONSTRAINT_NAME,
    STATUS,
    VALIDATED
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND CONSTRAINT_TYPE = 'P'
  AND VALIDATED <> 'VALIDATED'
ORDER BY TABLE_NAME;

-- ============================================================================
-- SECTION 8: PRIMARY KEY INDEX VALIDATION
-- ============================================================================
-- A primary key may use an existing index or an index created for it.
-- This section checks the associated index metadata.
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT PRIMARY KEY INDEX VALIDATION
PROMPT ============================================================

SELECT
    C.TABLE_NAME,
    C.CONSTRAINT_NAME,
    C.INDEX_NAME,
    I.UNIQUENESS,
    I.STATUS AS INDEX_STATUS,
    I.INDEX_TYPE
FROM DBA_CONSTRAINTS C
LEFT JOIN DBA_INDEXES I
  ON I.OWNER = C.OWNER
 AND I.INDEX_NAME = C.INDEX_NAME
WHERE C.OWNER = UPPER('&&SCHEMA_NAME')
  AND C.CONSTRAINT_TYPE = 'P'
ORDER BY C.TABLE_NAME;

-- ============================================================================
-- SECTION 9: PRIMARY KEY AND INDEX COLUMN COMPARISON
-- ============================================================================
-- Displays the ordered constraint columns and corresponding index columns.
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT PRIMARY KEY AND INDEX COLUMN DETAILS
PROMPT ============================================================

SELECT
    C.TABLE_NAME,
    C.CONSTRAINT_NAME,
    C.INDEX_NAME,
    CC.POSITION AS PK_POSITION,
    CC.COLUMN_NAME AS PK_COLUMN,
    IC.COLUMN_POSITION AS INDEX_POSITION,
    IC.COLUMN_NAME AS INDEX_COLUMN
FROM DBA_CONSTRAINTS C
JOIN DBA_CONS_COLUMNS CC
  ON CC.OWNER = C.OWNER
 AND CC.CONSTRAINT_NAME = C.CONSTRAINT_NAME
 AND CC.TABLE_NAME = C.TABLE_NAME
LEFT JOIN DBA_IND_COLUMNS IC
  ON IC.INDEX_OWNER = C.OWNER
 AND IC.INDEX_NAME = C.INDEX_NAME
 AND IC.COLUMN_POSITION = CC.POSITION
WHERE C.OWNER = UPPER('&&SCHEMA_NAME')
  AND C.CONSTRAINT_TYPE = 'P'
ORDER BY
    C.TABLE_NAME,
    C.CONSTRAINT_NAME,
    CC.POSITION;

-- ============================================================================
-- SECTION 10: PRIMARY KEY COLUMN NULLABILITY CHECK
-- ============================================================================
-- Primary key columns must be NOT NULL.
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT PRIMARY KEY COLUMN NULLABILITY CHECK
PROMPT ============================================================

SELECT
    C.TABLE_NAME,
    C.CONSTRAINT_NAME,
    CC.COLUMN_NAME,
    TC.NULLABLE
FROM DBA_CONSTRAINTS C
JOIN DBA_CONS_COLUMNS CC
  ON CC.OWNER = C.OWNER
 AND CC.CONSTRAINT_NAME = C.CONSTRAINT_NAME
 AND CC.TABLE_NAME = C.TABLE_NAME
JOIN DBA_TAB_COLUMNS TC
  ON TC.OWNER = CC.OWNER
 AND TC.TABLE_NAME = CC.TABLE_NAME
 AND TC.COLUMN_NAME = CC.COLUMN_NAME
WHERE C.OWNER = UPPER('&&SCHEMA_NAME')
  AND C.CONSTRAINT_TYPE = 'P'
  AND TC.NULLABLE = 'Y'
ORDER BY C.TABLE_NAME, CC.POSITION;

-- ============================================================================
-- SECTION 11: PRIMARY KEY VALIDATION EXCEPTIONS
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT PRIMARY KEY VALIDATION EXCEPTIONS
PROMPT ============================================================

SELECT
    C.TABLE_NAME,
    C.CONSTRAINT_NAME,
    C.STATUS,
    C.VALIDATED,
    CASE
        WHEN C.STATUS <> 'ENABLED'
            THEN 'PRIMARY KEY DISABLED'
        WHEN C.VALIDATED <> 'VALIDATED'
            THEN 'PRIMARY KEY NOT VALIDATED'
        WHEN C.INDEX_NAME IS NOT NULL
             AND I.INDEX_NAME IS NULL
            THEN 'ASSOCIATED INDEX NOT FOUND'
        WHEN I.STATUS = 'UNUSABLE'
            THEN 'ASSOCIATED INDEX UNUSABLE'
        ELSE 'REVIEW REQUIRED'
    END AS VALIDATION_RESULT
FROM DBA_CONSTRAINTS C
LEFT JOIN DBA_INDEXES I
  ON I.OWNER = C.OWNER
 AND I.INDEX_NAME = C.INDEX_NAME
WHERE C.OWNER = UPPER('&&SCHEMA_NAME')
  AND C.CONSTRAINT_TYPE = 'P'
  AND (
        C.STATUS <> 'ENABLED'
        OR C.VALIDATED <> 'VALIDATED'
        OR (
            C.INDEX_NAME IS NOT NULL
            AND (
                I.INDEX_NAME IS NULL
                OR I.STATUS = 'UNUSABLE'
            )
        )
      )
ORDER BY C.TABLE_NAME;

-- ============================================================================
-- SECTION 12: COMPLETION
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT PRIMARY KEY VALIDATION COMPLETED
PROMPT ============================================================
PROMPT
PROMPT Compare source and target primary key definitions.
PROMPT Review missing, disabled, or unvalidated constraints.
PROMPT Confirm composite key column order is identical.
PROMPT Review associated index status.
PROMPT ============================================================

UNDEFINE SCHEMA_NAME

-- ============================================================================
-- END OF SCRIPT
-- ============================================================================
