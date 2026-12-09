-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : migration_readiness_report.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/02-migration-readiness/migration_readiness_report.sql
-- Purpose      : Consolidated Oracle migration readiness report
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access
-- Note: This is a consolidated screening report, not a definitive compatibility assessment, Some data types, features, and Oracle objects may be supported on RDS -- Oracle but not on Aurora PostgreSQL.
-- ============================================================


SET ECHO ON
SET FEEDBACK ON
SET HEADING ON
SET PAGESIZE 100
SET LINESIZE 250
SET LONG 5000
SET LONGCHUNKSIZE 5000
SET TRIMSPOOL ON
SET TAB OFF
SET VERIFY OFF

SPOOL migration_readiness_report_output.txt

PROMPT ============================================================
PROMPT ORACLE TO AWS MIGRATION READINESS REPORT
PROMPT ============================================================

-- ------------------------------------------------------------
-- 1. Database identification
-- ------------------------------------------------------------

PROMPT
PROMPT 1. SOURCE DATABASE INFORMATION
PROMPT

SELECT
    NAME AS DATABASE_NAME,
    DBID,
    OPEN_MODE,
    DATABASE_ROLE,
    LOG_MODE,
    PLATFORM_NAME,
    CDB
FROM
    V$DATABASE;

SELECT
    INSTANCE_NAME,
    HOST_NAME,
    VERSION,
    STATUS,
    STARTUP_TIME
FROM
    V$INSTANCE;

-- ------------------------------------------------------------
-- 2. Database character set
-- ------------------------------------------------------------

PROMPT
PROMPT 2. DATABASE CHARACTER SET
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
        'NLS_LENGTH_SEMANTICS'
    )
ORDER BY
    PARAMETER;

-- ------------------------------------------------------------
-- 3. Database time zone
-- ------------------------------------------------------------

PROMPT
PROMPT 3. DATABASE TIME ZONE
PROMPT

SELECT
    DBTIMEZONE AS DATABASE_TIME_ZONE,
    SESSIONTIMEZONE AS SESSION_TIME_ZONE,
    CURRENT_TIMESTAMP AS CURRENT_TIMESTAMP
FROM
    DUAL;

SELECT
    FILENAME,
    VERSION
FROM
    V$TIMEZONE_FILE;

-- ------------------------------------------------------------
-- 4. Schema inventory
-- ------------------------------------------------------------

PROMPT
PROMPT 4. APPLICATION SCHEMA INVENTORY
PROMPT

SELECT
    COUNT(*) AS TOTAL_APPLICATION_SCHEMAS
FROM
    DBA_USERS
WHERE
    ORACLE_MAINTAINED = 'N';

SELECT
    USERNAME,
    ACCOUNT_STATUS,
    DEFAULT_TABLESPACE,
    TEMPORARY_TABLESPACE,
    CREATED
FROM
    DBA_USERS
WHERE
    ORACLE_MAINTAINED = 'N'
ORDER BY
    USERNAME;

-- ------------------------------------------------------------
-- 5. Database object inventory
-- ------------------------------------------------------------

PROMPT
PROMPT 5. DATABASE OBJECT INVENTORY
PROMPT

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS OBJECT_COUNT
FROM
    DBA_OBJECTS
WHERE
    OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    )
GROUP BY
    OWNER,
    OBJECT_TYPE
ORDER BY
    OWNER,
    OBJECT_TYPE;

-- ------------------------------------------------------------
-- 6. Invalid database objects
-- ------------------------------------------------------------

PROMPT
PROMPT 6. INVALID DATABASE OBJECTS
PROMPT

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS INVALID_OBJECT_COUNT
FROM
    DBA_OBJECTS
WHERE
    STATUS = 'INVALID'
    AND OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    )
GROUP BY
    OWNER,
    OBJECT_TYPE
ORDER BY
    INVALID_OBJECT_COUNT DESC;

-- ------------------------------------------------------------
-- 7. Unsupported or special data type screening
-- ------------------------------------------------------------

PROMPT
PROMPT 7. SPECIAL DATA TYPE INVENTORY
PROMPT

SELECT
    OWNER,
    DATA_TYPE,
    COUNT(*) AS COLUMN_COUNT
FROM
    DBA_TAB_COLUMNS
WHERE
    OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    )
    AND DATA_TYPE IN (
        'LONG',
        'LONG RAW',
        'XMLTYPE',
        'BFILE',
        'ANYDATA',
        'ANYTYPE',
        'ANYDATASET',
        'SDO_GEOMETRY',
        'MDSYS.SDO_GEOMETRY',
        'BLOB',
        'CLOB',
        'NCLOB'
    )
GROUP BY
    OWNER,
    DATA_TYPE
ORDER BY
    OWNER,
    DATA_TYPE;

-- ------------------------------------------------------------
-- 8. PL/SQL object inventory
-- ------------------------------------------------------------

PROMPT
PROMPT 8. PL/SQL OBJECT INVENTORY
PROMPT

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS OBJECT_COUNT
FROM
    DBA_OBJECTS
WHERE
    OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    )
    AND OBJECT_TYPE IN (
        'PROCEDURE',
        'FUNCTION',
        'PACKAGE',
        'PACKAGE BODY',
        'TRIGGER',
        'TYPE',
        'TYPE BODY'
    )
GROUP BY
    OWNER,
    OBJECT_TYPE
ORDER BY
    OWNER,
    OBJECT_TYPE;

-- ------------------------------------------------------------
-- 9. Partitioned tables
-- ------------------------------------------------------------

PROMPT
PROMPT 9. PARTITIONED TABLE INVENTORY
PROMPT

SELECT
    OWNER,
    PARTITIONING_TYPE,
    SUBPARTITIONING_TYPE,
    COUNT(*) AS PARTITIONED_TABLE_COUNT
FROM
    DBA_PART_TABLES
WHERE
    OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    )
GROUP BY
    OWNER,
    PARTITIONING_TYPE,
    SUBPARTITIONING_TYPE
ORDER BY
    OWNER;

-- ------------------------------------------------------------
-- 10. Database links
-- ------------------------------------------------------------

PROMPT
PROMPT 10. DATABASE LINK INVENTORY
PROMPT

SELECT
    OWNER,
    COUNT(*) AS DATABASE_LINK_COUNT
FROM
    DBA_DB_LINKS
WHERE
    OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    )
    OR OWNER = 'PUBLIC'
GROUP BY
    OWNER
ORDER BY
    OWNER;

-- ------------------------------------------------------------
-- 11. Scheduler jobs
-- ------------------------------------------------------------

PROMPT
PROMPT 11. SCHEDULER JOB INVENTORY
PROMPT

SELECT
    OWNER,
    COUNT(*) AS TOTAL_JOBS,
    SUM(
        CASE
            WHEN ENABLED = 'TRUE' THEN 1
            ELSE 0
        END
    ) AS ENABLED_JOBS,
    SUM(
        CASE
            WHEN ENABLED = 'FALSE' THEN 1
            ELSE 0
        END
    ) AS DISABLED_JOBS
FROM
    DBA_SCHEDULER_JOBS
WHERE
    OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    )
GROUP BY
    OWNER
ORDER BY
    OWNER;

-- ------------------------------------------------------------
-- 12. Character and timestamp column counts
-- ------------------------------------------------------------

PROMPT
PROMPT 12. CHARACTER AND TIMESTAMP COLUMN INVENTORY
PROMPT

SELECT
    DATA_TYPE,
    COUNT(*) AS COLUMN_COUNT
FROM
    DBA_TAB_COLUMNS
WHERE
    OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    )
    AND (
        DATA_TYPE IN (
            'CHAR',
            'VARCHAR2',
            'NCHAR',
            'NVARCHAR2',
            'CLOB',
            'NCLOB'
        )
        OR DATA_TYPE LIKE 'TIMESTAMP%'
    )
GROUP BY
    DATA_TYPE
ORDER BY
    DATA_TYPE;

-- ------------------------------------------------------------
-- 13. Materialized views
-- ------------------------------------------------------------

PROMPT
PROMPT 13. MATERIALIZED VIEW INVENTORY
PROMPT

SELECT
    OWNER,
    COUNT(*) AS MATERIALIZED_VIEW_COUNT
FROM
    DBA_MVIEWS
WHERE
    OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    )
GROUP BY
    OWNER
ORDER BY
    OWNER;

-- ------------------------------------------------------------
-- 14. External tables
-- ------------------------------------------------------------

PROMPT
PROMPT 14. EXTERNAL TABLE INVENTORY
PROMPT

SELECT
    OWNER,
    COUNT(*) AS EXTERNAL_TABLE_COUNT
FROM
    DBA_EXTERNAL_TABLES
WHERE
    OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    )
GROUP BY
    OWNER
ORDER BY
    OWNER;

-- ------------------------------------------------------------
-- 15. Large object inventory
-- ------------------------------------------------------------

PROMPT
PROMPT 15. LOB COLUMN INVENTORY
PROMPT

SELECT
    OWNER,
    COUNT(*) AS LOB_COLUMN_COUNT,
    COUNT(DISTINCT TABLE_NAME) AS TABLE_COUNT
FROM
    DBA_LOBS
WHERE
    OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    )
GROUP BY
    OWNER
ORDER BY
    OWNER;

-- ------------------------------------------------------------
-- 16. Database size
-- ------------------------------------------------------------

PROMPT
PROMPT 16. DATABASE ALLOCATED SIZE
PROMPT

SELECT
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2)
        AS TOTAL_DATAFILE_SIZE_GB
FROM
    DBA_DATA_FILES;

SELECT
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2)
        AS TOTAL_TEMPFILE_SIZE_GB
FROM
    DBA_TEMP_FILES;

-- ------------------------------------------------------------
-- 17. Migration readiness screening summary
-- ------------------------------------------------------------

PROMPT
PROMPT 17. MIGRATION READINESS SCREENING SUMMARY
PROMPT

SELECT
    'Application Schemas' AS ASSESSMENT,
    COUNT(*) AS FINDING_COUNT
FROM
    DBA_USERS
WHERE
    ORACLE_MAINTAINED = 'N'

UNION ALL

SELECT
    'Invalid Objects',
    COUNT(*)
FROM
    DBA_OBJECTS
WHERE
    STATUS = 'INVALID'
    AND OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    )

UNION ALL

SELECT
    'Partitioned Tables',
    COUNT(*)
FROM
    DBA_PART_TABLES
WHERE
    OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    )

UNION ALL

SELECT
    'Database Links',
    COUNT(*)
FROM
    DBA_DB_LINKS
WHERE
    OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    )
    OR OWNER = 'PUBLIC'

UNION ALL

SELECT
    'Scheduler Jobs',
    COUNT(*)
FROM
    DBA_SCHEDULER_JOBS
WHERE
    OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    )

UNION ALL

SELECT
    'Materialized Views',
    COUNT(*)
FROM
    DBA_MVIEWS
WHERE
    OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    )

UNION ALL

SELECT
    'External Tables',
    COUNT(*)
FROM
    DBA_EXTERNAL_TABLES
WHERE
    OWNER IN (
        SELECT USERNAME
        FROM DBA_USERS
        WHERE ORACLE_MAINTAINED = 'N'
    );

PROMPT
PROMPT ============================================================
PROMPT MIGRATION READINESS REPORT COMPLETED
PROMPT ============================================================
PROMPT Output: migration_readiness_report_output.txt
PROMPT
PROMPT IMPORTANT:
PROMPT This report is an initial metadata screening tool.
PROMPT It does not establish final AWS migration compatibility.
PROMPT Review findings against the selected AWS target engine.
PROMPT ============================================================

SPOOL OFF

SET VERIFY ON
