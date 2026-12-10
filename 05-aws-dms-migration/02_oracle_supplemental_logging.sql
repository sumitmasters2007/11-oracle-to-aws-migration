-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 02_oracle_supplemental_logging.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/05-aws-dms-migration/02_oracle_supplemental_logging.sql
-- Purpose      : Assess Oracle supplemental logging for AWS DMS CDC
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Important:
--   READ-ONLY assessment.
--   No ALTER DATABASE or ALTER TABLE statements are executed.
--   Confirm AWS DMS source configuration and Oracle capture method
--   before making supplemental logging changes.
============================================================

SET PAGESIZE 200
SET LINESIZE 240
SET VERIFY OFF
SET FEEDBACK ON
SET TRIMSPOOL ON

-- SPOOL oracle_supplemental_logging_assessment.log

PROMPT
PROMPT ============================================================
PROMPT 1. DATABASE-LEVEL SUPPLEMENTAL LOGGING
PROMPT ============================================================

SELECT
    name,
    log_mode,
    supplemental_log_data_min,
    supplemental_log_data_pk,
    supplemental_log_data_ui,
    supplemental_log_data_fk,
    supplemental_log_data_all
FROM
    v$database;

PROMPT
PROMPT ============================================================
PROMPT 2. SUPPLEMENTAL LOGGING ASSESSMENT
PROMPT ============================================================

SELECT
    'MINIMAL' AS logging_type,
    supplemental_log_data_min AS current_setting,
    CASE
        WHEN supplemental_log_data_min = 'YES'
            THEN 'ENABLED'
        ELSE 'NOT ENABLED - REVIEW'
    END AS assessment
FROM
    v$database

UNION ALL

SELECT
    'PRIMARY KEY',
    supplemental_log_data_pk,
    CASE
        WHEN supplemental_log_data_pk = 'YES'
            THEN 'ENABLED'
        ELSE 'NOT ENABLED - REVIEW'
    END
FROM
    v$database

UNION ALL

SELECT
    'UNIQUE KEY',
    supplemental_log_data_ui,
    CASE
        WHEN supplemental_log_data_ui = 'YES'
            THEN 'ENABLED'
        ELSE 'NOT ENABLED - REVIEW'
    END
FROM
    v$database

UNION ALL

SELECT
    'FOREIGN KEY',
    supplemental_log_data_fk,
    CASE
        WHEN supplemental_log_data_fk = 'YES'
            THEN 'ENABLED'
        ELSE 'NOT ENABLED - REVIEW'
    END
FROM
    v$database

UNION ALL

SELECT
    'ALL COLUMNS',
    supplemental_log_data_all,
    CASE
        WHEN supplemental_log_data_all = 'YES'
            THEN 'ENABLED'
        ELSE 'NOT ENABLED - REVIEW'
    END
FROM
    v$database;

PROMPT
PROMPT ============================================================
PROMPT 3. EXISTING SUPPLEMENTAL LOG GROUPS
PROMPT ============================================================

SELECT
    owner,
    table_name,
    log_group_name,
    log_group_type,
    always,
    generated
FROM
    dba_log_groups
ORDER BY
    owner,
    table_name,
    log_group_name;

PROMPT
PROMPT ============================================================
PROMPT 4. SUPPLEMENTAL LOG GROUP COLUMN DETAILS
PROMPT ============================================================

SELECT
    owner,
    table_name,
    log_group_name,
    column_name,
    position
FROM
    dba_log_group_columns
ORDER BY
    owner,
    table_name,
    log_group_name,
    position;

PROMPT
PROMPT ============================================================
PROMPT 5. TABLES WITH PRIMARY KEYS
PROMPT ============================================================

SELECT
    c.owner,
    c.table_name,
    c.constraint_name,
    COUNT(cc.column_name) AS primary_key_column_count,
    LISTAGG(cc.column_name, ', ')
        WITHIN GROUP (ORDER BY cc.position) AS primary_key_columns,
    c.status,
    c.validated
FROM
    dba_constraints c
JOIN
    dba_cons_columns cc
    ON cc.owner = c.owner
   AND cc.constraint_name = c.constraint_name
   AND cc.table_name = c.table_name
WHERE
    c.constraint_type = 'P'
GROUP BY
    c.owner,
    c.table_name,
    c.constraint_name,
    c.status,
    c.validated
ORDER BY
    c.owner,
    c.table_name;

PROMPT
PROMPT ============================================================
PROMPT 6. TABLES WITHOUT PRIMARY KEYS
PROMPT ============================================================

SELECT
    t.owner,
    t.table_name,
    t.num_rows,
    t.last_analyzed
FROM
    dba_tables t
WHERE
    t.temporary = 'N'
    AND t.nested = 'NO'
    AND NOT EXISTS (
        SELECT 1
        FROM dba_constraints c
        WHERE c.owner = t.owner
          AND c.table_name = t.table_name
          AND c.constraint_type = 'P'
          AND c.status = 'ENABLED'
          AND c.validated = 'VALIDATED'
    )
    AND t.owner NOT IN (
        'SYS',
        'SYSTEM',
        'OUTLN',
        'DBSNMP',
        'XDB',
        'CTXSYS',
        'MDSYS',
        'ORDSYS',
        'WMSYS'
    )
ORDER BY
    t.owner,
    t.table_name;

PROMPT
PROMPT ============================================================
PROMPT 7. TABLES WITH UNIQUE INDEXES
PROMPT ============================================================

SELECT
    i.table_owner,
    i.table_name,
    i.owner AS index_owner,
    i.index_name,
    i.uniqueness,
    i.status,
    LISTAGG(ic.column_name, ', ')
        WITHIN GROUP (ORDER BY ic.column_position) AS indexed_columns
FROM
    dba_indexes i
JOIN
    dba_ind_columns ic
    ON ic.index_owner = i.owner
   AND ic.index_name = i.index_name
   AND ic.table_owner = i.table_owner
   AND ic.table_name = i.table_name
WHERE
    i.uniqueness = 'UNIQUE'
    AND i.status = 'VALID'
GROUP BY
    i.table_owner,
    i.table_name,
    i.owner,
    i.index_name,
    i.uniqueness,
    i.status
ORDER BY
    i.table_owner,
    i.table_name,
    i.index_name;

PROMPT
PROMPT ============================================================
PROMPT 8. TABLE-LEVEL SUPPLEMENTAL LOGGING COVERAGE
PROMPT ============================================================

SELECT
    t.owner,
    t.table_name,
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM dba_log_groups lg
            WHERE lg.owner = t.owner
              AND lg.table_name = t.table_name
        )
        THEN 'EXPLICIT LOG GROUP EXISTS'
        ELSE 'NO EXPLICIT LOG GROUP FOUND'
    END AS table_log_group_status,
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM dba_constraints c
            WHERE c.owner = t.owner
              AND c.table_name = t.table_name
              AND c.constraint_type = 'P'
              AND c.status = 'ENABLED'
        )
        THEN 'PRIMARY KEY EXISTS'
        ELSE 'PRIMARY KEY NOT FOUND'
    END AS primary_key_status
FROM
    dba_tables t
WHERE
    t.temporary = 'N'
    AND t.owner NOT IN (
        'SYS',
        'SYSTEM',
        'OUTLN',
        'DBSNMP',
        'XDB',
        'CTXSYS',
        'MDSYS',
        'ORDSYS',
        'WMSYS'
    )
ORDER BY
    t.owner,
    t.table_name;

PROMPT
PROMPT ============================================================
PROMPT 9. SUPPLEMENTAL LOG GROUP SUMMARY BY SCHEMA
PROMPT ============================================================

SELECT
    owner,
    COUNT(DISTINCT table_name) AS tables_with_log_groups,
    COUNT(*) AS supplemental_log_groups
FROM
    dba_log_groups
GROUP BY
    owner
ORDER BY
    owner;

PROMPT
PROMPT ============================================================
PROMPT 10. TABLES WITHOUT PRIMARY KEY OR EXPLICIT LOG GROUP
PROMPT ============================================================

SELECT
    t.owner,
    t.table_name,
    t.num_rows,
    t.last_analyzed
FROM
    dba_tables t
WHERE
    t.temporary = 'N'
    AND t.owner NOT IN (
        'SYS',
        'SYSTEM',
        'OUTLN',
        'DBSNMP',
        'XDB',
        'CTXSYS',
        'MDSYS',
        'ORDSYS',
        'WMSYS'
    )
    AND NOT EXISTS (
        SELECT 1
        FROM dba_constraints c
        WHERE c.owner = t.owner
          AND c.table_name = t.table_name
          AND c.constraint_type = 'P'
          AND c.status = 'ENABLED'
    )
    AND NOT EXISTS (
        SELECT 1
        FROM dba_log_groups lg
        WHERE lg.owner = t.owner
          AND lg.table_name = t.table_name
    )
ORDER BY
    t.owner,
    t.table_name;

PROMPT
PROMPT ============================================================
PROMPT ASSESSMENT COMPLETED
PROMPT Review tables without keys and validate CDC requirements.
PROMPT ============================================================

-- SPOOL OFF

-- ============================================================================
-- END OF SCRIPT
-- ============================================================================
