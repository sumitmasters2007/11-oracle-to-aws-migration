-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : character_set_assessment.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/02-migration-readiness/character_set_assessment.sql
-- Purpose      : Assess Oracle character sets and character column definitions for AWS migration
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access
-- ============================================================


SET ECHO ON
SET FEEDBACK ON
SET HEADING ON
SET PAGESIZE 100
SET LINESIZE 250
SET LONG 2000
SET LONGCHUNKSIZE 2000
SET TRIMSPOOL ON
SET TAB OFF
SET VERIFY OFF

SPOOL character_set_assessment_output.txt

PROMPT ============================================================
PROMPT ORACLE CHARACTER SET ASSESSMENT
PROMPT ============================================================

-- ------------------------------------------------------------
-- 1. Database character set and national character set
-- ------------------------------------------------------------

PROMPT
PROMPT 1. DATABASE CHARACTER SET CONFIGURATION
PROMPT

SELECT
    PARAMETER,
    VALUE
FROM
    NLS_DATABASE_PARAMETERS
WHERE
    PARAMETER IN (
        'NLS_CHARACTERSET',
        'NLS_NCHAR_CHARACTERSET',
        'NLS_LANGUAGE',
        'NLS_TERRITORY',
        'NLS_LENGTH_SEMANTICS'
    )
ORDER BY
    PARAMETER;

-- ------------------------------------------------------------
-- 2. Current session NLS configuration
-- ------------------------------------------------------------

PROMPT
PROMPT 2. CURRENT SESSION NLS PARAMETERS
PROMPT

SELECT
    PARAMETER,
    VALUE
FROM
    NLS_SESSION_PARAMETERS
WHERE
    PARAMETER IN (
        'NLS_LANGUAGE',
        'NLS_TERRITORY',
        'NLS_DATE_LANGUAGE',
        'NLS_NUMERIC_CHARACTERS',
        'NLS_SORT',
        'NLS_COMP',
        'NLS_LENGTH_SEMANTICS'
    )
ORDER BY
    PARAMETER;

-- ------------------------------------------------------------
-- 3. Character data columns by schema and data type
-- ------------------------------------------------------------

PROMPT
PROMPT 3. CHARACTER COLUMNS BY OWNER AND DATA TYPE
PROMPT

SELECT
    OWNER,
    DATA_TYPE,
    COUNT(*) AS COLUMN_COUNT
FROM
    DBA_TAB_COLUMNS
WHERE
    DATA_TYPE IN (
        'CHAR',
        'VARCHAR2',
        'NCHAR',
        'NVARCHAR2',
        'CLOB',
        'NCLOB',
        'LONG'
    )
    AND OWNER NOT IN (
        'SYS',
        'SYSTEM',
        'XDB',
        'MDSYS',
        'CTXSYS',
        'ORDSYS',
        'WMSYS'
    )
GROUP BY
    OWNER,
    DATA_TYPE
ORDER BY
    OWNER,
    DATA_TYPE;

-- ------------------------------------------------------------
-- 4. Detailed character column inventory
-- ------------------------------------------------------------

PROMPT
PROMPT 4. CHARACTER COLUMN INVENTORY
PROMPT

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_LENGTH,
    CHAR_LENGTH,
    CHAR_USED,
    NULLABLE
FROM
    DBA_TAB_COLUMNS
WHERE
    DATA_TYPE IN (
        'CHAR',
        'VARCHAR2',
        'NCHAR',
        'NVARCHAR2',
        'CLOB',
        'NCLOB',
        'LONG'
    )
    AND OWNER NOT IN (
        'SYS',
        'SYSTEM',
        'XDB',
        'MDSYS',
        'CTXSYS',
        'ORDSYS',
        'WMSYS'
    )
ORDER BY
    OWNER,
    TABLE_NAME,
    COLUMN_ID;

-- ------------------------------------------------------------
-- 5. BYTE versus CHAR length semantics
-- ------------------------------------------------------------

PROMPT
PROMPT 5. BYTE AND CHARACTER LENGTH SEMANTICS
PROMPT

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_LENGTH,
    CHAR_LENGTH,
    CASE CHAR_USED
        WHEN 'B' THEN 'BYTE SEMANTICS'
        WHEN 'C' THEN 'CHARACTER SEMANTICS'
        ELSE 'NOT APPLICABLE / NOT SPECIFIED'
    END AS LENGTH_SEMANTICS
FROM
    DBA_TAB_COLUMNS
WHERE
    DATA_TYPE IN (
        'CHAR',
        'VARCHAR2',
        'NCHAR',
        'NVARCHAR2'
    )
    AND OWNER NOT IN (
        'SYS',
        'SYSTEM',
        'XDB',
        'MDSYS',
        'CTXSYS',
        'ORDSYS',
        'WMSYS'
    )
ORDER BY
    OWNER,
    TABLE_NAME,
    COLUMN_NAME;

-- ------------------------------------------------------------
-- 6. Columns with potentially large declared character lengths
-- ------------------------------------------------------------

PROMPT
PROMPT 6. LARGE CHARACTER COLUMN DEFINITIONS
PROMPT

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_LENGTH,
    CHAR_LENGTH,
    CHAR_USED
FROM
    DBA_TAB_COLUMNS
WHERE
    DATA_TYPE IN (
        'CHAR',
        'VARCHAR2',
        'NCHAR',
        'NVARCHAR2'
    )
    AND CHAR_LENGTH >= 1000
    AND OWNER NOT IN (
        'SYS',
        'SYSTEM',
        'XDB',
        'MDSYS',
        'CTXSYS',
        'ORDSYS',
        'WMSYS'
    )
ORDER BY
    CHAR_LENGTH DESC,
    OWNER,
    TABLE_NAME;

-- ------------------------------------------------------------
-- 7. LOB character columns
-- ------------------------------------------------------------

PROMPT
PROMPT 7. CLOB AND NCLOB COLUMN INVENTORY
PROMPT

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_LENGTH,
    NULLABLE
FROM
    DBA_TAB_COLUMNS
WHERE
    DATA_TYPE IN ('CLOB', 'NCLOB')
    AND OWNER NOT IN (
        'SYS',
        'SYSTEM',
        'XDB',
        'MDSYS',
        'CTXSYS',
        'ORDSYS',
        'WMSYS'
    )
ORDER BY
    OWNER,
    TABLE_NAME,
    COLUMN_NAME;

-- ------------------------------------------------------------
-- 8. Character columns using BYTE semantics
-- ------------------------------------------------------------

PROMPT
PROMPT 8. CHARACTER COLUMNS USING BYTE SEMANTICS
PROMPT

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_LENGTH,
    CHAR_LENGTH
FROM
    DBA_TAB_COLUMNS
WHERE
    DATA_TYPE IN ('CHAR', 'VARCHAR2')
    AND CHAR_USED = 'B'
    AND OWNER NOT IN (
        'SYS',
        'SYSTEM',
        'XDB',
        'MDSYS',
        'CTXSYS',
        'ORDSYS',
        'WMSYS'
    )
ORDER BY
    OWNER,
    TABLE_NAME,
    COLUMN_NAME;

-- ------------------------------------------------------------
-- 9. Character columns using CHAR semantics
-- ------------------------------------------------------------

PROMPT
PROMPT 9. CHARACTER COLUMNS USING CHAR SEMANTICS
PROMPT

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    DATA_LENGTH,
    CHAR_LENGTH
FROM
    DBA_TAB_COLUMNS
WHERE
    DATA_TYPE IN ('CHAR', 'VARCHAR2', 'NCHAR', 'NVARCHAR2')
    AND CHAR_USED = 'C'
    AND OWNER NOT IN (
        'SYS',
        'SYSTEM',
        'XDB',
        'MDSYS',
        'CTXSYS',
        'ORDSYS',
        'WMSYS'
    )
ORDER BY
    OWNER,
    TABLE_NAME,
    COLUMN_NAME;

-- ------------------------------------------------------------
-- 10. Character data type summary
-- ------------------------------------------------------------

PROMPT
PROMPT 10. CHARACTER DATA TYPE SUMMARY
PROMPT

SELECT
    DATA_TYPE,
    COUNT(*) AS TOTAL_COLUMNS,
    COUNT(DISTINCT OWNER) AS TOTAL_SCHEMAS
FROM
    DBA_TAB_COLUMNS
WHERE
    DATA_TYPE IN (
        'CHAR',
        'VARCHAR2',
        'NCHAR',
        'NVARCHAR2',
        'CLOB',
        'NCLOB',
        'LONG'
    )
    AND OWNER NOT IN (
        'SYS',
        'SYSTEM',
        'XDB',
        'MDSYS',
        'CTXSYS',
        'ORDSYS',
        'WMSYS'
    )
GROUP BY
    DATA_TYPE
ORDER BY
    TOTAL_COLUMNS DESC;

-- ------------------------------------------------------------
-- 11. Schemas with the highest number of character columns
-- ------------------------------------------------------------

PROMPT
PROMPT 11. TOP SCHEMAS BY CHARACTER COLUMN COUNT
PROMPT

SELECT
    OWNER,
    COUNT(*) AS CHARACTER_COLUMN_COUNT
FROM
    DBA_TAB_COLUMNS
WHERE
    DATA_TYPE IN (
        'CHAR',
        'VARCHAR2',
        'NCHAR',
        'NVARCHAR2',
        'CLOB',
        'NCLOB',
        'LONG'
    )
    AND OWNER NOT IN (
        'SYS',
        'SYSTEM',
        'XDB',
        'MDSYS',
        'CTXSYS',
        'ORDSYS',
        'WMSYS'
    )
GROUP BY
    OWNER
ORDER BY
    CHARACTER_COLUMN_COUNT DESC;

-- ------------------------------------------------------------
-- 12. Assessment summary
-- ------------------------------------------------------------

PROMPT
PROMPT 12. CHARACTER SET ASSESSMENT SUMMARY
PROMPT

SELECT
    COUNT(*) AS TOTAL_CHARACTER_COLUMNS,
    COUNT(DISTINCT OWNER) AS TOTAL_SCHEMAS,
    SUM(
        CASE WHEN DATA_TYPE IN ('CLOB', 'NCLOB')
             THEN 1 ELSE 0 END
    ) AS LOB_CHARACTER_COLUMNS,
    SUM(
        CASE WHEN CHAR_USED = 'B'
             THEN 1 ELSE 0 END
    ) AS BYTE_SEMANTICS_COLUMNS,
    SUM(
        CASE WHEN CHAR_USED = 'C'
             THEN 1 ELSE 0 END
    ) AS CHAR_SEMANTICS_COLUMNS
FROM
    DBA_TAB_COLUMNS
WHERE
    DATA_TYPE IN (
        'CHAR',
        'VARCHAR2',
        'NCHAR',
        'NVARCHAR2',
        'CLOB',
        'NCLOB',
        'LONG'
    )
    AND OWNER NOT IN (
        'SYS',
        'SYSTEM',
        'XDB',
        'MDSYS',
        'CTXSYS',
        'ORDSYS',
        'WMSYS'
    );

PROMPT
PROMPT ============================================================
PROMPT CHARACTER SET ASSESSMENT COMPLETED
PROMPT Review encoding compatibility and conversion risks.
PROMPT Output: character_set_assessment_output.txt
PROMPT ============================================================

SPOOL OFF

SET VERIFY ON
