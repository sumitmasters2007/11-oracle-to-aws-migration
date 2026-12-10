- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 06_dms_target_endpoint_check.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/05-aws-dms-migration/06_dms_target_endpoint_check.sql
-- Purpose      : Assess Oracle target readiness for AWS DMS.
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- Important:
--   READ-ONLY assessment.
--   No schemas, tables, or database objects are created.
============================================================

SET PAGESIZE 200
SET LINESIZE 240
SET VERIFY OFF
SET FEEDBACK ON
SET TRIMSPOOL ON

-- SPOOL dms_target_endpoint_check.log

PROMPT
PROMPT ============================================================
PROMPT 1. TARGET DATABASE IDENTITY
PROMPT ============================================================

SELECT
    name,
    dbid,
    db_unique_name,
    database_role,
    open_mode,
    log_mode,
    platform_name
FROM
    v$database;

PROMPT
PROMPT ============================================================
PROMPT 2. TARGET DATABASE VERSION
PROMPT ============================================================

SELECT
    banner
FROM
    v$version
WHERE
    banner LIKE 'Oracle Database%';

PROMPT
PROMPT ============================================================
PROMPT 3. TARGET INSTANCE STATUS
PROMPT ============================================================

SELECT
    instance_name,
    host_name,
    version,
    status,
    database_status
FROM
    v$instance;

PROMPT
PROMPT ============================================================
PROMPT 4. TARGET CHARACTER SET
PROMPT ============================================================

SELECT
    parameter,
    value
FROM
    nls_database_parameters
WHERE
    parameter IN (
        'NLS_CHARACTERSET',
        'NLS_NCHAR_CHARACTERSET'
    )
ORDER BY
    parameter;

PROMPT
PROMPT ============================================================
PROMPT 5. TARGET SCHEMA EXISTENCE
PROMPT ============================================================

-- Replace TARGET_SCHEMA with the destination schema name.

SELECT
    username,
    account_status,
    default_tablespace,
    temporary_tablespace,
    created
FROM
    dba_users
WHERE
    username = 'TARGET_SCHEMA';

PROMPT
PROMPT ============================================================
PROMPT 6. TARGET TABLESPACE INVENTORY
PROMPT ============================================================

SELECT
    tablespace_name,
    status,
    contents,
    logging,
    bigfile
FROM
    dba_tablespaces
ORDER BY
    tablespace_name;

PROMPT
PROMPT ============================================================
PROMPT 7. TARGET TABLESPACE FREE SPACE
PROMPT ============================================================

SELECT
    df.tablespace_name,
    ROUND(SUM(df.bytes) / 1024 / 1024, 2) AS allocated_mb,
    ROUND(NVL(fs.free_bytes, 0) / 1024 / 1024, 2) AS free_mb,
    ROUND(
        (SUM(df.bytes) - NVL(fs.free_bytes, 0))
        / 1024 / 1024,
        2
    ) AS used_mb,
    ROUND(
        (SUM(df.bytes) - NVL(fs.free_bytes, 0))
        / NULLIF(SUM(df.bytes), 0) * 100,
        2
    ) AS used_percent
FROM
    dba_data_files df
LEFT JOIN (
    SELECT
        tablespace_name,
        SUM(bytes) AS free_bytes
    FROM
        dba_free_space
    GROUP BY
        tablespace_name
) fs
    ON fs.tablespace_name = df.tablespace_name
GROUP BY
    df.tablespace_name,
    fs.free_bytes
ORDER BY
    df.tablespace_name;

PROMPT
PROMPT ============================================================
PROMPT 8. TARGET DATAFILE AUTOEXTEND STATUS
PROMPT ============================================================

SELECT
    tablespace_name,
    file_name,
    ROUND(bytes / 1024 / 1024, 2) AS current_size_mb,
    autoextensible,
    ROUND(maxbytes / 1024 / 1024, 2) AS max_size_mb
FROM
    dba_data_files
ORDER BY
    tablespace_name,
    file_name;

PROMPT
PROMPT ============================================================
PROMPT 9. TARGET USER SYSTEM PRIVILEGES
PROMPT ============================================================

SELECT
    grantee,
    privilege,
    admin_option
FROM
    dba_sys_privs
WHERE
    grantee = 'TARGET_SCHEMA'
ORDER BY
    privilege;

PROMPT
PROMPT ============================================================
PROMPT 10. TARGET USER ROLE PRIVILEGES
PROMPT ============================================================

SELECT
    grantee,
    granted_role,
    admin_option,
    default_role
FROM
    dba_role_privs
WHERE
    grantee = 'TARGET_SCHEMA'
ORDER BY
    granted_role;

PROMPT
PROMPT ============================================================
PROMPT 11. EXISTING TARGET OBJECTS
PROMPT ============================================================

SELECT
    owner,
    object_type,
    COUNT(*) AS object_count
FROM
    dba_objects
WHERE
    owner = 'TARGET_SCHEMA'
GROUP BY
    owner,
    object_type
ORDER BY
    object_type;

PROMPT
PROMPT ============================================================
PROMPT 12. INVALID TARGET OBJECTS
PROMPT ============================================================

SELECT
    owner,
    object_type,
    object_name,
    status
FROM
    dba_objects
WHERE
    owner = 'TARGET_SCHEMA'
    AND status = 'INVALID'
ORDER BY
    object_type,
    object_name;

PROMPT
PROMPT ============================================================
PROMPT 13. TARGET SCHEMA SEGMENT SIZE
PROMPT ============================================================

SELECT
    owner,
    segment_type,
    COUNT(*) AS segment_count,
    ROUND(SUM(bytes) / 1024 / 1024, 2) AS allocated_mb,
    ROUND(SUM(bytes) / 1024 / 1024 / 1024, 2) AS allocated_gb
FROM
    dba_segments
WHERE
    owner = 'TARGET_SCHEMA'
GROUP BY
    owner,
    segment_type
ORDER BY
    allocated_mb DESC;

PROMPT
PROMPT ============================================================
PROMPT 14. TARGET SCHEMA OBJECT COUNT
PROMPT ============================================================

SELECT
    owner,
    COUNT(*) AS total_objects,
    SUM(CASE WHEN object_type = 'TABLE' THEN 1 ELSE 0 END)
        AS table_count,
    SUM(CASE WHEN object_type = 'INDEX' THEN 1 ELSE 0 END)
        AS index_count,
    SUM(CASE WHEN object_type = 'VIEW' THEN 1 ELSE 0 END)
        AS view_count,
    SUM(CASE WHEN status = 'INVALID' THEN 1 ELSE 0 END)
        AS invalid_object_count
FROM
    dba_objects
WHERE
    owner = 'TARGET_SCHEMA'
GROUP BY
    owner;

PROMPT
PROMPT ============================================================
PROMPT 15. TARGET READINESS SUMMARY
PROMPT ============================================================

SELECT
    'DATABASE OPEN MODE' AS check_name,
    open_mode AS current_value,
    CASE
        WHEN open_mode IN ('READ WRITE', 'READ ONLY')
            THEN 'PASS'
        ELSE 'REVIEW'
    END AS assessment
FROM
    v$database

UNION ALL

SELECT
    'TARGET SCHEMA',
    NVL(
        (SELECT username
         FROM dba_users
         WHERE username = 'TARGET_SCHEMA'),
        'NOT CREATED'
    ),
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM dba_users
            WHERE username = 'TARGET_SCHEMA'
              AND account_status = 'OPEN'
        ) THEN 'PASS'
        ELSE 'REVIEW'
    END
FROM
    dual;

PROMPT
PROMPT ============================================================
PROMPT TARGET DATABASE ASSESSMENT COMPLETED
PROMPT ============================================================

-- SPOOL OFF

-- ============================================================================
-- END OF SCRIPT
-- ============================================================================
