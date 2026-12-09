-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : timezone_assessment.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/02-migration-readiness/timezone_assessment.sql
-- Purpose      : Assess Oracle database time zone configuration and timestamp columns for AWS migration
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
SET TRIMSPOOL ON
SET TAB OFF
SET VERIFY OFF

SPOOL timezone_assessment_output.txt

PROMPT ============================================================
PROMPT ORACLE TIME ZONE ASSESSMENT
PROMPT ============================================================

-- ------------------------------------------------------------
-- 1. Database time zone
-- ------------------------------------------------------------

PROMPT
PROMPT 1. DATABASE TIME ZONE
PROMPT

SELECT
    DBTIMEZONE AS DATABASE_TIME_ZONE
FROM
    DUAL;

-- ------------------------------------------------------------
-- 2. Current session time zone
-- ------------------------------------------------------------

PROMPT
PROMPT 2. CURRENT SESSION TIME ZONE
PROMPT

SELECT
    SESSIONTIMEZONE AS SESSION_TIME_ZONE,
    CURRENT_DATE AS CURRENT_SESSION_DATE,
    CURRENT_TIMESTAMP AS CURRENT_SESSION_TIMESTAMP,
    LOCALTIMESTAMP AS LOCAL_TIMESTAMP
FROM
    DUAL;

-- ------------------------------------------------------------
-- 3. Current system timestamp
-- ------------------------------------------------------------

PROMPT
PROMPT 3. DATABASE HOST SYSTEM TIMESTAMP
PROMPT

SELECT
    SYSDATE AS SYSTEM_DATE,
    SYSTIMESTAMP AS SYSTEM_TIMESTAMP,
    EXTRACT(TIMEZONE_HOUR FROM SYSTIMESTAMP) AS TIMEZONE_HOUR,
    EXTRACT(TIMEZONE_MINUTE FROM SYSTIMESTAMP) AS TIMEZONE_MINUTE
FROM
    DUAL;

-- ------------------------------------------------------------
-- 4. Oracle time zone file version
-- ------------------------------------------------------------

PROMPT
PROMPT 4. ORACLE TIME ZONE FILE VERSION
PROMPT

SELECT
    FILENAME,
    VERSION
FROM
    V$TIMEZONE_FILE;

-- ------------------------------------------------------------
-- 5. Time zone-related database parameters
-- ------------------------------------------------------------

PROMPT
PROMPT 5. TIME ZONE RELATED DATABASE PARAMETERS
PROMPT

SELECT
    NAME,
    VALUE
FROM
    V$PARAMETER
WHERE
    NAME IN (
        'timezone_file',
        'dbtimezone',
        'sessiontimezone'
    )
ORDER BY
    NAME;

-- ------------------------------------------------------------
-- 6. Timestamp column inventory
-- ------------------------------------------------------------

PROMPT
PROMPT 6. TIMESTAMP COLUMN INVENTORY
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
    DATA_TYPE IN (
        'TIMESTAMP',
        'TIMESTAMP WITH TIME ZONE',
        'TIMESTAMP WITH LOCAL TIME ZONE'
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
-- 7. Time zone-aware timestamp columns
-- ------------------------------------------------------------

PROMPT
PROMPT 7. TIME ZONE-AWARE TIMESTAMP COLUMNS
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
    DATA_TYPE IN (
        'TIMESTAMP WITH TIME ZONE',
        'TIMESTAMP WITH LOCAL TIME ZONE'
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
-- 8. Timestamp columns grouped by schema and data type
-- ------------------------------------------------------------

PROMPT
PROMPT 8. TIMESTAMP COLUMN COUNTS BY SCHEMA
PROMPT

SELECT
    OWNER,
    DATA_TYPE,
    COUNT(*) AS COLUMN_COUNT
FROM
    DBA_TAB_COLUMNS
WHERE
    DATA_TYPE IN (
        'TIMESTAMP',
        'TIMESTAMP WITH TIME ZONE',
        'TIMESTAMP WITH LOCAL TIME ZONE'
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
-- 9. Overall timestamp data type summary
-- ------------------------------------------------------------

PROMPT
PROMPT 9. OVERALL TIMESTAMP DATA TYPE SUMMARY
PROMPT

SELECT
    DATA_TYPE,
    COUNT(*) AS TOTAL_COLUMNS,
    COUNT(DISTINCT OWNER) AS TOTAL_SCHEMAS
FROM
    DBA_TAB_COLUMNS
WHERE
    DATA_TYPE IN (
        'TIMESTAMP',
        'TIMESTAMP WITH TIME ZONE',
        'TIMESTAMP WITH LOCAL TIME ZONE'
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
-- 10. Scheduler jobs using time zone-related schedule metadata
-- ------------------------------------------------------------

PROMPT
PROMPT 10. SCHEDULER JOB TIME ZONE CONFIGURATION
PROMPT

SELECT
    OWNER,
    JOB_NAME,
    ENABLED,
    STATE,
    REPEAT_INTERVAL,
    START_DATE,
    LAST_START_DATE,
    NEXT_RUN_DATE
FROM
    DBA_SCHEDULER_JOBS
WHERE
    OWNER NOT IN (
        'SYS',
        'SYSTEM'
    )
ORDER BY
    OWNER,
    JOB_NAME;

-- ------------------------------------------------------------
-- 11. Scheduler program and schedule inventory
-- ------------------------------------------------------------

PROMPT
PROMPT 11. SCHEDULER SCHEDULE INVENTORY
PROMPT

SELECT
    OWNER,
    SCHEDULE_NAME,
    START_DATE,
    REPEAT_INTERVAL,
    END_DATE
FROM
    DBA_SCHEDULER_SCHEDULES
WHERE
    OWNER NOT IN (
        'SYS',
        'SYSTEM'
    )
ORDER BY
    OWNER,
    SCHEDULE_NAME;

-- ------------------------------------------------------------
-- 12. Database time zone configuration summary
-- ------------------------------------------------------------

PROMPT
PROMPT 12. DATABASE TIME ZONE CONFIGURATION SUMMARY
PROMPT

SELECT
    DBTIMEZONE AS DATABASE_TIME_ZONE,
    SESSIONTIMEZONE AS SESSION_TIME_ZONE,
    CURRENT_TIMESTAMP AS CURRENT_TIMESTAMP,
    SYSTIMESTAMP AS SYSTEM_TIMESTAMP
FROM
    DUAL;

-- ------------------------------------------------------------
-- 13. Timestamp migration assessment summary
-- ------------------------------------------------------------

PROMPT
PROMPT 13. TIMESTAMP MIGRATION ASSESSMENT SUMMARY
PROMPT

SELECT
    COUNT(*) AS TOTAL_TIMESTAMP_COLUMNS,
    SUM(
        CASE
            WHEN DATA_TYPE = 'TIMESTAMP'
            THEN 1 ELSE 0
        END
    ) AS STANDARD_TIMESTAMP_COLUMNS,
    SUM(
        CASE
            WHEN DATA_TYPE = 'TIMESTAMP WITH TIME ZONE'
            THEN 1 ELSE 0
        END
    ) AS TIME_ZONE_TIMESTAMP_COLUMNS,
    SUM(
        CASE
            WHEN DATA_TYPE = 'TIMESTAMP WITH LOCAL TIME ZONE'
            THEN 1 ELSE 0
        END
    ) AS LOCAL_TIME_ZONE_TIMESTAMP_COLUMNS,
    COUNT(DISTINCT OWNER) AS TOTAL_SCHEMAS
FROM
    DBA_TAB_COLUMNS
WHERE
    DATA_TYPE IN (
        'TIMESTAMP',
        'TIMESTAMP WITH TIME ZONE',
        'TIMESTAMP WITH LOCAL TIME ZONE'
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
PROMPT TIME ZONE ASSESSMENT COMPLETED
PROMPT Review time zone compatibility and conversion requirements.
PROMPT Output: timezone_assessment_output.txt
PROMPT ============================================================

SPOOL OFF

SET VERIFY ON
