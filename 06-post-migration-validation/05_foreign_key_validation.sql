
-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 05_foreign_key_validation.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/06-post-migration-validation/05_foreign_key_validation.sql

-- Purpose:
--   1. Validate foreign key constraints.
--   2. Identify disabled and unvalidated foreign keys.
--   3. Validate referenced primary/unique constraints.
--   4. Review child-to-parent table relationships.
--   5. Identify foreign keys referencing objects outside the schema.
--   6. Support source-versus-target migration validation.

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
PROMPT FOREIGN KEY VALIDATION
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
-- SECTION 2: FOREIGN KEY SUMMARY
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT FOREIGN KEY SUMMARY
PROMPT ============================================================

SELECT
    OWNER,
    COUNT(*) AS TOTAL_FOREIGN_KEYS,
    SUM(
        CASE WHEN STATUS = 'ENABLED' THEN 1 ELSE 0 END
    ) AS ENABLED_FOREIGN_KEYS,
    SUM(
        CASE WHEN STATUS = 'DISABLED' THEN 1 ELSE 0 END
    ) AS DISABLED_FOREIGN_KEYS,
    SUM(
        CASE WHEN VALIDATED = 'VALIDATED' THEN 1 ELSE 0 END
    ) AS VALIDATED_FOREIGN_KEYS,
    SUM(
        CASE WHEN VALIDATED = 'NOT VALIDATED' THEN 1 ELSE 0 END
    ) AS NOT_VALIDATED_FOREIGN_KEYS
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND CONSTRAINT_TYPE = 'R'
GROUP BY OWNER;

-- ============================================================================
-- SECTION 3: FOREIGN KEY CONSTRAINT DETAILS
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT FOREIGN KEY CONSTRAINT DETAILS
PROMPT ============================================================

COLUMN TABLE_NAME FORMAT A35
COLUMN CONSTRAINT_NAME FORMAT A40
COLUMN R_OWNER FORMAT A25
COLUMN R_CONSTRAINT_NAME FORMAT A40
COLUMN STATUS FORMAT A12
COLUMN VALIDATED FORMAT A15

SELECT
    OWNER,
    TABLE_NAME,
    CONSTRAINT_NAME,
    R_OWNER,
    R_CONSTRAINT_NAME,
    DELETE_RULE,
    STATUS,
    VALIDATED,
    DEFERRABLE,
    DEFERRED
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND CONSTRAINT_TYPE = 'R'
ORDER BY TABLE_NAME, CONSTRAINT_NAME;

-- ============================================================================
-- SECTION 4: FOREIGN KEY COLUMN DETAILS
-- ============================================================================
-- POSITION is important for composite foreign keys.
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT FOREIGN KEY COLUMN DETAILS
PROMPT ============================================================

COLUMN COLUMN_NAME FORMAT A40
COLUMN REFERENCED_COLUMN FORMAT A40

SELECT
    FK.TABLE_NAME AS CHILD_TABLE,
    FK.CONSTRAINT_NAME AS FOREIGN_KEY_NAME,
    FKC.POSITION,
    FKC.COLUMN_NAME AS CHILD_COLUMN,
    PK.OWNER AS PARENT_OWNER,
    PK.TABLE_NAME AS PARENT_TABLE,
    PK.CONSTRAINT_NAME AS REFERENCED_CONSTRAINT,
    PKC.COLUMN_NAME AS REFERENCED_COLUMN
FROM DBA_CONSTRAINTS FK
JOIN DBA_CONS_COLUMNS FKC
  ON FKC.OWNER = FK.OWNER
 AND FKC.CONSTRAINT_NAME = FK.CONSTRAINT_NAME
 AND FKC.TABLE_NAME = FK.TABLE_NAME
LEFT JOIN DBA_CONSTRAINTS PK
  ON PK.OWNER = FK.R_OWNER
 AND PK.CONSTRAINT_NAME = FK.R_CONSTRAINT_NAME
LEFT JOIN DBA_CONS_COLUMNS PKC
  ON PKC.OWNER = PK.OWNER
 AND PKC.CONSTRAINT_NAME = PK.CONSTRAINT_NAME
 AND PKC.TABLE_NAME = PK.TABLE_NAME
 AND PKC.POSITION = FKC.POSITION
WHERE FK.OWNER = UPPER('&&SCHEMA_NAME')
  AND FK.CONSTRAINT_TYPE = 'R'
ORDER BY
    FK.TABLE_NAME,
    FK.CONSTRAINT_NAME,
    FKC.POSITION;

-- ============================================================================
-- SECTION 5: DISABLED FOREIGN KEYS
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT DISABLED FOREIGN KEYS
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    CONSTRAINT_NAME,
    R_OWNER,
    R_CONSTRAINT_NAME,
    STATUS,
    VALIDATED
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND CONSTRAINT_TYPE = 'R'
  AND STATUS <> 'ENABLED'
ORDER BY TABLE_NAME;

-- ============================================================================
-- SECTION 6: FOREIGN KEYS NOT VALIDATED
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT FOREIGN KEYS NOT VALIDATED
PROMPT ============================================================

SELECT
    OWNER,
    TABLE_NAME,
    CONSTRAINT_NAME,
    STATUS,
    VALIDATED
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND CONSTRAINT_TYPE = 'R'
  AND VALIDATED <> 'VALIDATED'
ORDER BY TABLE_NAME;

-- ============================================================================
-- SECTION 7: MISSING REFERENCED CONSTRAINTS
-- ============================================================================
-- A foreign key must reference an existing primary or unique constraint.
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT MISSING REFERENCED CONSTRAINTS
PROMPT ============================================================

SELECT
    FK.OWNER,
    FK.TABLE_NAME,
    FK.CONSTRAINT_NAME,
    FK.R_OWNER,
    FK.R_CONSTRAINT_NAME
FROM DBA_CONSTRAINTS FK
LEFT JOIN DBA_CONSTRAINTS PK
  ON PK.OWNER = FK.R_OWNER
 AND PK.CONSTRAINT_NAME = FK.R_CONSTRAINT_NAME
WHERE FK.OWNER = UPPER('&&SCHEMA_NAME')
  AND FK.CONSTRAINT_TYPE = 'R'
  AND PK.CONSTRAINT_NAME IS NULL
ORDER BY FK.TABLE_NAME;

-- ============================================================================
-- SECTION 8: FOREIGN KEYS REFERENCING OTHER SCHEMAS
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT FOREIGN KEYS REFERENCING OTHER SCHEMAS
PROMPT ============================================================

SELECT
    OWNER AS CHILD_OWNER,
    TABLE_NAME AS CHILD_TABLE,
    CONSTRAINT_NAME AS FOREIGN_KEY_NAME,
    R_OWNER AS PARENT_OWNER,
    R_CONSTRAINT_NAME AS REFERENCED_CONSTRAINT
FROM DBA_CONSTRAINTS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND CONSTRAINT_TYPE = 'R'
  AND R_OWNER <> OWNER
ORDER BY TABLE_NAME;

-- ============================================================================
-- SECTION 9: CHILD TABLES WITHOUT FOREIGN KEYS
-- ============================================================================
-- This is an inventory report, not necessarily an error.
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT TABLES WITHOUT FOREIGN KEYS
PROMPT ============================================================

SELECT
    T.OWNER,
    T.TABLE_NAME,
    T.NUM_ROWS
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
        AND C.CONSTRAINT_TYPE = 'R'
  )
ORDER BY T.TABLE_NAME;

-- ============================================================================
-- SECTION 10: FOREIGN KEY COLUMN MAPPING VALIDATION
-- ============================================================================
-- Checks whether the foreign key and referenced constraint have the same
-- number of columns and corresponding ordered column definitions.
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT FOREIGN KEY COLUMN MAPPING VALIDATION
PROMPT ============================================================

SELECT
    FK.TABLE_NAME,
    FK.CONSTRAINT_NAME,
    FK.R_OWNER,
    FK.R_CONSTRAINT_NAME,
    COUNT(FKC.COLUMN_NAME) AS CHILD_COLUMN_COUNT,
    COUNT(PKC.COLUMN_NAME) AS MATCHED_PARENT_COLUMN_COUNT,
    CASE
        WHEN COUNT(FKC.COLUMN_NAME) = COUNT(PKC.COLUMN_NAME)
            THEN 'COLUMN COUNT MATCH'
        ELSE 'COLUMN COUNT MISMATCH'
    END AS VALIDATION_RESULT
FROM DBA_CONSTRAINTS FK
JOIN DBA_CONS_COLUMNS FKC
  ON FKC.OWNER = FK.OWNER
 AND FKC.CONSTRAINT_NAME = FK.CONSTRAINT_NAME
 AND FKC.TABLE_NAME = FK.TABLE_NAME
LEFT JOIN DBA_CONSTRAINTS PK
  ON PK.OWNER = FK.R_OWNER
 AND PK.CONSTRAINT_NAME = FK.R_CONSTRAINT_NAME
LEFT JOIN DBA_CONS_COLUMNS PKC
  ON PKC.OWNER = PK.OWNER
 AND PKC.CONSTRAINT_NAME = PK.CONSTRAINT_NAME
 AND PKC.TABLE_NAME = PK.TABLE_NAME
 AND PKC.POSITION = FKC.POSITION
WHERE FK.OWNER = UPPER('&&SCHEMA_NAME')
  AND FK.CONSTRAINT_TYPE = 'R'
GROUP BY
    FK.TABLE_NAME,
    FK.CONSTRAINT_NAME,
    FK.R_OWNER,
    FK.R_CONSTRAINT_NAME
ORDER BY FK.TABLE_NAME;

-- ============================================================================
-- SECTION 11: FOREIGN KEY VALIDATION EXCEPTIONS
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT FOREIGN KEY VALIDATION EXCEPTIONS
PROMPT ============================================================

SELECT
    FK.TABLE_NAME,
    FK.CONSTRAINT_NAME,
    FK.R_OWNER,
    FK.R_CONSTRAINT_NAME,
    FK.STATUS,
    FK.VALIDATED,
    CASE
        WHEN FK.STATUS <> 'ENABLED'
            THEN 'FOREIGN KEY DISABLED'
        WHEN FK.VALIDATED <> 'VALIDATED'
            THEN 'FOREIGN KEY NOT VALIDATED'
        WHEN PK.CONSTRAINT_NAME IS NULL
            THEN 'REFERENCED CONSTRAINT NOT FOUND'
        ELSE 'REVIEW REQUIRED'
    END AS VALIDATION_RESULT
FROM DBA_CONSTRAINTS FK
LEFT JOIN DBA_CONSTRAINTS PK
  ON PK.OWNER = FK.R_OWNER
 AND PK.CONSTRAINT_NAME = FK.R_CONSTRAINT_NAME
WHERE FK.OWNER = UPPER('&&SCHEMA_NAME')
  AND FK.CONSTRAINT_TYPE = 'R'
  AND (
        FK.STATUS <> 'ENABLED'
        OR FK.VALIDATED <> 'VALIDATED'
        OR PK.CONSTRAINT_NAME IS NULL
      )
ORDER BY FK.TABLE_NAME;

-- ============================================================================
-- SECTION 12: COMPLETION
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT FOREIGN KEY VALIDATION COMPLETED
PROMPT ============================================================
PROMPT
PROMPT Compare source and target foreign key definitions.
PROMPT Review disabled and unvalidated foreign keys.
PROMPT Confirm referenced constraints exist on the target.
PROMPT Verify composite foreign key column order.
PROMPT Review cross-schema references and dependencies.
PROMPT ============================================================

UNDEFINE SCHEMA_NAME

-- ============================================================================
-- END OF SCRIPT
-- ============================================================================
