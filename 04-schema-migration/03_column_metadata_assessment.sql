-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 03_column_metadata_assessment.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/04-schema-migration/03_column_metadata_assessment.sql
-- Purpose      : Assess Oracle table column definitions, data types, precision, scale and attributes
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Description  :
--   * Hidden columns are included in the dedicated section.
--   * Default expressions are LONG data and may need.
-- ============================================================

SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 100
SET LINESIZE 260
SET TRIMSPOOL ON
SET TAB OFF
SET LONG 10000
SET LONGCHUNKSIZE 10000

COLUMN OWNER FORMAT A25
COLUMN TABLE_NAME FORMAT A35
COLUMN COLUMN_NAME FORMAT A35
COLUMN DATA_TYPE FORMAT A25
COLUMN DATA_TYPE_OWNER FORMAT A20
COLUMN NULLABLE FORMAT A10
COLUMN CHAR_USED FORMAT A10
COLUMN VIRTUAL_COLUMN FORMAT A12
COLUMN HIDDEN_COLUMN FORMAT A12
COLUMN IDENTITY_COLUMN FORMAT A12
COLUMN MIGRATION_CATEGORY FORMAT A30
COLUMN TARGET_CONSIDERATION FORMAT A55

PROMPT
PROMPT =========================================================
PROMPT 01. COMPLETE COLUMN METADATA INVENTORY
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_ID,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_TYPE_OWNER,
    DATA_LENGTH,
    DATA_PRECISION,
    DATA_SCALE,
    CHAR_LENGTH,
    CHAR_USED,
    NULLABLE,
    DEFAULT_LENGTH,
    VIRTUAL_COLUMN,
    IDENTITY_COLUMN
FROM DBA_TAB_COLUMNS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, TABLE_NAME, COLUMN_ID;

PROMPT
PROMPT =========================================================
PROMPT 02. COLUMN COUNTS BY SCHEMA AND DATA TYPE
PROMPT =========================================================

SELECT
    OWNER,
    DATA_TYPE,
    COUNT(*) AS COLUMN_COUNT
FROM DBA_TAB_COLUMNS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, DATA_TYPE
ORDER BY OWNER, COLUMN_COUNT DESC;

PROMPT
PROMPT =========================================================
PROMPT 03. COLUMN COUNTS BY TABLE
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COUNT(*) AS COLUMN_COUNT
FROM DBA_TAB_COLUMNS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, TABLE_NAME
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT =========================================================
PROMPT 04. NUMBER DATA TYPE PRECISION AND SCALE
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_PRECISION,
    DATA_SCALE,
    NULLABLE
FROM DBA_TAB_COLUMNS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
AND DATA_TYPE = 'NUMBER'
ORDER BY OWNER, TABLE_NAME, COLUMN_ID;

PROMPT
PROMPT =========================================================
PROMPT 05. CHARACTER COLUMN LENGTH SEMANTICS
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_LENGTH,
    CHAR_LENGTH,
    CHAR_USED,
    CASE CHAR_USED
        WHEN 'B' THEN 'BYTE SEMANTICS'
        WHEN 'C' THEN 'CHARACTER SEMANTICS'
        ELSE 'NOT APPLICABLE'
    END AS LENGTH_SEMANTICS
FROM DBA_TAB_COLUMNS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
AND DATA_TYPE IN (
    'CHAR',
    'VARCHAR2',
    'NCHAR',
    'NVARCHAR2'
)
ORDER BY OWNER, TABLE_NAME, COLUMN_ID;

PROMPT
PROMPT =========================================================
PROMPT 06. DATE AND TIMESTAMP COLUMN INVENTORY
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_LENGTH,
    DATA_PRECISION,
    DATA_SCALE,
    NULLABLE
FROM DBA_TAB_COLUMNS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
AND (
    DATA_TYPE = 'DATE'
    OR DATA_TYPE LIKE 'TIMESTAMP%'
)
ORDER BY OWNER, TABLE_NAME, COLUMN_ID;

PROMPT
PROMPT =========================================================
PROMPT 07. LOB AND LARGE OBJECT COLUMN INVENTORY
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_LENGTH,
    NULLABLE
FROM DBA_TAB_COLUMNS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
AND DATA_TYPE IN (
    'CLOB',
    'NCLOB',
    'BLOB',
    'BFILE'
)
ORDER BY OWNER, TABLE_NAME, COLUMN_ID;

PROMPT
PROMPT =========================================================
PROMPT 08. LEGACY AND SPECIAL DATA TYPE INVENTORY
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_LENGTH,
    DATA_PRECISION,
    DATA_SCALE
FROM DBA_TAB_COLUMNS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
AND DATA_TYPE IN (
    'LONG',
    'LONG RAW',
    'RAW',
    'ROWID',
    'UROWID',
    'XMLTYPE',
    'BINARY_FLOAT',
    'BINARY_DOUBLE'
)
ORDER BY OWNER, TABLE_NAME, COLUMN_ID;

PROMPT
PROMPT =========================================================
PROMPT 09. USER-DEFINED DATA TYPE COLUMNS
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_TYPE_OWNER
FROM DBA_TAB_COLUMNS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
AND DATA_TYPE_OWNER IS NOT NULL
ORDER BY OWNER, TABLE_NAME, COLUMN_ID;

PROMPT
PROMPT =========================================================
PROMPT 10. IDENTITY COLUMN INVENTORY
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    NULLABLE,
    IDENTITY_COLUMN
FROM DBA_TAB_COLS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
AND IDENTITY_COLUMN = 'YES'
ORDER BY OWNER, TABLE_NAME, COLUMN_ID;

PROMPT
PROMPT =========================================================
PROMPT 11. VIRTUAL COLUMN INVENTORY
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_LENGTH,
    DATA_PRECISION,
    DATA_SCALE
FROM DBA_TAB_COLS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
AND VIRTUAL_COLUMN = 'YES'
ORDER BY OWNER, TABLE_NAME, COLUMN_ID;

PROMPT
PROMPT =========================================================
PROMPT 12. HIDDEN COLUMN INVENTORY
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    HIDDEN_COLUMN,
    USER_GENERATED,
    INTERNAL_COLUMN_ID,
    SEGMENT_COLUMN_ID
FROM DBA_TAB_COLS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
AND HIDDEN_COLUMN = 'YES'
ORDER BY OWNER, TABLE_NAME, INTERNAL_COLUMN_ID;

PROMPT
PROMPT =========================================================
PROMPT 13. DEFAULT ON NULL COLUMN INVENTORY
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DEFAULT_ON_NULL,
    IDENTITY_COLUMN
FROM DBA_TAB_COLS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
AND DEFAULT_ON_NULL = 'YES'
ORDER BY OWNER, TABLE_NAME, COLUMN_ID;

PROMPT
PROMPT =========================================================
PROMPT 14. COLUMN STATISTICS
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    NUM_DISTINCT,
    NUM_NULLS,
    AVG_COL_LEN,
    HISTOGRAM,
    LAST_ANALYZED
FROM DBA_TAB_COL_STATISTICS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, TABLE_NAME, COLUMN_NAME;

PROMPT
PROMPT =========================================================
PROMPT 15. COLUMNS WITH MISSING STATISTICS
PROMPT =========================================================

SELECT
    C.OWNER,
    C.TABLE_NAME,
    C.COLUMN_NAME,
    C.DATA_TYPE
FROM DBA_TAB_COLUMNS C
LEFT JOIN DBA_TAB_COL_STATISTICS S
    ON S.OWNER = C.OWNER
   AND S.TABLE_NAME = C.TABLE_NAME
   AND S.COLUMN_NAME = C.COLUMN_NAME
WHERE C.OWNER NOT IN ('SYS', 'SYSTEM')
AND S.COLUMN_NAME IS NULL
ORDER BY C.OWNER, C.TABLE_NAME, C.COLUMN_ID;

PROMPT
PROMPT =========================================================
PROMPT 16. COLUMN NULLABILITY SUMMARY
PROMPT =========================================================

SELECT
    OWNER,
    NULLABLE,
    COUNT(*) AS COLUMN_COUNT
FROM DBA_TAB_COLUMNS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, NULLABLE
ORDER BY OWNER, NULLABLE;

PROMPT
PROMPT =========================================================
PROMPT 17. POTENTIAL HETEROGENEOUS MIGRATION REVIEW
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_LENGTH,
    DATA_PRECISION,
    DATA_SCALE,
    CASE
        WHEN DATA_TYPE IN ('LONG', 'LONG RAW')
            THEN 'LEGACY LONG TYPE'
        WHEN DATA_TYPE IN ('BFILE', 'XMLTYPE')
            THEN 'SPECIAL OBJECT TYPE'
        WHEN DATA_TYPE IN ('CLOB', 'NCLOB', 'BLOB')
            THEN 'LOB CONVERSION REVIEW'
        WHEN DATA_TYPE IN (
            'BINARY_FLOAT',
            'BINARY_DOUBLE'
        )
            THEN 'NUMERIC MAPPING REVIEW'
        WHEN DATA_TYPE IN ('ROWID', 'UROWID')
            THEN 'ORACLE-SPECIFIC TYPE'
        WHEN DATA_TYPE_OWNER IS NOT NULL
            THEN 'USER-DEFINED TYPE REVIEW'
        WHEN DATA_TYPE LIKE 'TIMESTAMP%WITH TIME ZONE'
            THEN 'TIME ZONE MAPPING REVIEW'
        ELSE 'GENERAL MAPPING REVIEW'
    END AS MIGRATION_CATEGORY
FROM DBA_TAB_COLUMNS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
AND (
       DATA_TYPE IN (
           'LONG',
           'LONG RAW',
           'BFILE',
           'XMLTYPE',
           'CLOB',
           'NCLOB',
           'BLOB',
           'BINARY_FLOAT',
           'BINARY_DOUBLE',
           'ROWID',
           'UROWID'
       )
       OR DATA_TYPE_OWNER IS NOT NULL
       OR DATA_TYPE LIKE 'TIMESTAMP%WITH TIME ZONE'
)
ORDER BY OWNER, TABLE_NAME, COLUMN_ID;

PROMPT
PROMPT =========================================================
PROMPT 18. COLUMN DEFAULT EXPRESSIONS
PROMPT =========================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_DEFAULT
FROM DBA_TAB_COLUMNS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
AND DEFAULT_LENGTH > 0
ORDER BY OWNER, TABLE_NAME, COLUMN_ID;

PROMPT
PROMPT =========================================================
PROMPT 19. COLUMN INVENTORY SUMMARY BY DATA TYPE
PROMPT =========================================================

SELECT
    DATA_TYPE,
    COUNT(*) AS TOTAL_COLUMNS,
    COUNT(DISTINCT OWNER) AS SCHEMA_COUNT,
    COUNT(DISTINCT OWNER || '.' || TABLE_NAME)
        AS TABLE_COUNT
FROM DBA_TAB_COLUMNS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY DATA_TYPE
ORDER BY TOTAL_COLUMNS DESC;

PROMPT
PROMPT =========================================================
PROMPT 20. COLLECTION INFORMATION
PROMPT =========================================================

SELECT
    SYS_CONTEXT('USERENV', 'DB_NAME') AS DATABASE_NAME,
    SYS_CONTEXT('USERENV', 'SESSION_USER') AS COLLECTION_USER,
    SYS_CONTEXT('USERENV', 'CON_NAME') AS CONTAINER_NAME,
    SYSDATE AS COLLECTION_DATE
FROM DUAL;

PROMPT
PROMPT =========================================================
PROMPT COLUMN METADATA ASSESSMENT COMPLETED
PROMPT =========================================================

SET VERIFY ON
