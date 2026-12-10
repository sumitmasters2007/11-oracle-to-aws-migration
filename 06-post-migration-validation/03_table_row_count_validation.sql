
-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 03_table_row_count_validation.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/06-post-migration-validation/03_table_row_count_validation.sql
-- Purpose:
--   1. Capture actual row counts for all tables in a schema.
--   2. Identify tables where row counting fails.
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Important:
--   COUNT(*) performs actual table scans and may consume significant
--   database resources. Execute during an approved maintenance window
--   or low-activity period for large production databases.
============================================================



SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 250
SET PAGESIZE 50000
SET TRIMSPOOL ON

-- ============================================================================
-- CONFIGURATION
-- ============================================================================

DEFINE SCHEMA_NAME = PORTAL

PROMPT
PROMPT ============================================================
PROMPT TABLE ROW COUNT VALIDATION
PROMPT ============================================================
PROMPT

-- ============================================================================
-- SECTION 1: DATABASE IDENTIFICATION
-- ============================================================================

COLUMN NAME FORMAT A25
COLUMN DB_UNIQUE_NAME FORMAT A30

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
-- SECTION 2: ACTUAL TABLE ROW COUNTS
-- ============================================================================
-- Counts rows directly using COUNT(*).
-- Partitioned tables are counted as complete tables.
-- Nested and secondary tables are excluded.
-- ============================================================================

DECLARE
    V_OWNER       VARCHAR2(128) := UPPER('&&SCHEMA_NAME');
    V_SQL         VARCHAR2(2000);
    V_ROW_COUNT   NUMBER;
    V_SUCCESS     NUMBER := 0;
    V_FAILED      NUMBER := 0;

BEGIN

    DBMS_OUTPUT.PUT_LINE(CHR(10));
    DBMS_OUTPUT.PUT_LINE(
        'OWNER|TABLE_NAME|ROW_COUNT|STATUS'
    );

    DBMS_OUTPUT.PUT_LINE(
        '------------------------------------------------------------'
    );

    FOR R IN
    (
        SELECT
            TABLE_NAME
        FROM DBA_TABLES
        WHERE OWNER = V_OWNER
          AND NESTED = 'NO'
          AND SECONDARY = 'N'
        ORDER BY TABLE_NAME
    )
    LOOP

        BEGIN

            V_SQL :=
                'SELECT COUNT(*) FROM "' ||
                REPLACE(V_OWNER, '"', '""') ||
                '"."' ||
                REPLACE(R.TABLE_NAME, '"', '""') ||
                '"';

            EXECUTE IMMEDIATE V_SQL
                INTO V_ROW_COUNT;

            DBMS_OUTPUT.PUT_LINE(
                V_OWNER || '|' ||
                R.TABLE_NAME || '|' ||
                TO_CHAR(V_ROW_COUNT) || '|SUCCESS'
            );

            V_SUCCESS := V_SUCCESS + 1;

        EXCEPTION
            WHEN OTHERS THEN

                DBMS_OUTPUT.PUT_LINE(
                    V_OWNER || '|' ||
                    R.TABLE_NAME || '|ERROR|' ||
                    SQLCODE || ':' || SQLERRM
                );

                V_FAILED := V_FAILED + 1;

        END;

    END LOOP;

    DBMS_OUTPUT.PUT_LINE(
        '------------------------------------------------------------'
    );

    DBMS_OUTPUT.PUT_LINE(
        'SUCCESSFUL TABLE COUNTS: ' || V_SUCCESS
    );

    DBMS_OUTPUT.PUT_LINE(
        'FAILED TABLE COUNTS    : ' || V_FAILED
    );

    DBMS_OUTPUT.PUT_LINE(
        'TOTAL TABLES PROCESSED : ' ||
        (V_SUCCESS + V_FAILED)
    );

END;
/

-- ============================================================================
-- SECTION 3: OPTIMIZER ROW COUNT STATISTICS
-- ============================================================================
-- NUM_ROWS is based on table statistics and is not necessarily current.
-- Use this section for comparison and preliminary assessment only.
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT OPTIMIZER STATISTICS ROW COUNTS
PROMPT ============================================================

COLUMN TABLE_NAME FORMAT A45
COLUMN NUM_ROWS FORMAT 999999999999999999
COLUMN LAST_ANALYZED FORMAT A25
COLUMN STALE_STATS FORMAT A12

SELECT
    TABLE_NAME,
    NUM_ROWS,
    LAST_ANALYZED,
    STALE_STATS
FROM DBA_TAB_STATISTICS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND OBJECT_TYPE = 'TABLE'
  AND PARTITION_NAME IS NULL
ORDER BY TABLE_NAME;

-- ============================================================================
-- SECTION 4: TABLE INVENTORY SUMMARY
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT TABLE INVENTORY SUMMARY
PROMPT ============================================================

SELECT
    OWNER,
    COUNT(*) AS TOTAL_TABLES,
    SUM(
        CASE
            WHEN NUM_ROWS IS NULL THEN 1
            ELSE 0
        END
    ) AS TABLES_WITHOUT_STATS,
    SUM(
        NVL(NUM_ROWS, 0)
    ) AS ESTIMATED_TOTAL_ROWS
FROM DBA_TABLES
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND NESTED = 'NO'
  AND SECONDARY = 'N'
GROUP BY OWNER;

-- ============================================================================
-- SECTION 5: TABLES WITH MISSING OR OLD STATISTICS
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT TABLES WITH MISSING OR OLD STATISTICS
PROMPT ============================================================

SELECT
    TABLE_NAME,
    NUM_ROWS,
    LAST_ANALYZED,
    STALE_STATS
FROM DBA_TAB_STATISTICS
WHERE OWNER = UPPER('&&SCHEMA_NAME')
  AND OBJECT_TYPE = 'TABLE'
  AND PARTITION_NAME IS NULL
  AND (
        NUM_ROWS IS NULL
        OR LAST_ANALYZED IS NULL
        OR STALE_STATS = 'YES'
      )
ORDER BY TABLE_NAME;

-- ============================================================================
-- SECTION 6: PARTITIONED TABLE INVENTORY
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT PARTITIONED TABLE INVENTORY
PROMPT ============================================================

SELECT
    TABLE_NAME,
    PARTITIONING_TYPE,
    SUBPARTITIONING_TYPE,
    PARTITION_COUNT
FROM DBA_PART_TABLES
WHERE OWNER = UPPER('&&SCHEMA_NAME')
ORDER BY TABLE_NAME;

-- ============================================================================
-- SECTION 7: TABLES WITH HIGH ESTIMATED ROW COUNTS
-- ============================================================================
-- Helps identify large tables requiring additional migration validation.
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT TOP 20 TABLES BY ESTIMATED ROW COUNT
PROMPT ============================================================

SELECT *
FROM
(
    SELECT
        TABLE_NAME,
        NUM_ROWS,
        ROUND(BLOCKS * 8192 / 1024 / 1024, 2) AS ESTIMATED_MB,
        LAST_ANALYZED
    FROM DBA_TABLES
    WHERE OWNER = UPPER('&&SCHEMA_NAME')
    ORDER BY NUM_ROWS DESC NULLS LAST
)
WHERE ROWNUM <= 20;

-- ============================================================================
-- SECTION 8: COMPLETION
-- ============================================================================

PROMPT
PROMPT ============================================================
PROMPT TABLE ROW COUNT VALIDATION COMPLETED
PROMPT ============================================================
PROMPT
PROMPT IMPORTANT:
PROMPT Compare actual row counts from source and target databases.
PROMPT Investigate all failed counts and mismatched tables.
PROMPT NUM_ROWS represents optimizer statistics, not guaranteed actual counts.
PROMPT ============================================================

UNDEFINE SCHEMA_NAME

-- ============================================================================
-- END OF SCRIPT
-- ============================================================================
