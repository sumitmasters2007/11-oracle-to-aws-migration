-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : database_links_assessment.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/01-source-assessment/database_links_assessment.sql
-- Purpose      : Assess Oracle database links for AWS migration
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access
-- Description:
--   1. Count total database links
--   2. Count links by owner
--   3. Display complete database link inventory
--   4. Identify public database links
--   5. Identify private database links
--   6. Group links by remote connection target
--   7. Identify database link dependencies
--  Important: This script does not execute remote database links. Database link passwords are not displayed.
-- ============================================================

SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 100
SET LINESIZE 250
SET TRIMSPOOL ON
SET TAB OFF
SET LONG 2000
SET SERVEROUTPUT ON

COLUMN OWNER FORMAT A25
COLUMN DB_LINK FORMAT A45
COLUMN USERNAME FORMAT A30
COLUMN HOST FORMAT A100
COLUMN CREATED FORMAT A20
COLUMN LINK_TYPE FORMAT A15
COLUMN NAME FORMAT A35
COLUMN TYPE FORMAT A20
COLUMN REFERENCED_OWNER FORMAT A25
COLUMN REFERENCED_NAME FORMAT A35
COLUMN REFERENCED_TYPE FORMAT A20
COLUMN REFERENCED_LINK_NAME FORMAT A45

SPOOL database_links_assessment_output.txt

PROMPT
PROMPT ============================================================
PROMPT 1. TOTAL DATABASE LINKS
PROMPT ============================================================

SELECT COUNT(*) AS TOTAL_DATABASE_LINKS
FROM DBA_DB_LINKS;

PROMPT
PROMPT ============================================================
PROMPT 2. DATABASE LINKS BY OWNER
PROMPT ============================================================

SELECT
    OWNER,
    COUNT(*) AS DATABASE_LINK_COUNT
FROM DBA_DB_LINKS
GROUP BY OWNER
ORDER BY DATABASE_LINK_COUNT DESC, OWNER;

PROMPT
PROMPT ============================================================
PROMPT 3. COMPLETE DATABASE LINK INVENTORY
PROMPT ============================================================

SELECT
    OWNER,
    DB_LINK,
    USERNAME,
    HOST,
    CREATED
FROM DBA_DB_LINKS
ORDER BY OWNER, DB_LINK;

PROMPT
PROMPT ============================================================
PROMPT 4. PUBLIC DATABASE LINKS
PROMPT ============================================================

SELECT
    OWNER,
    DB_LINK,
    USERNAME,
    HOST,
    CREATED
FROM DBA_DB_LINKS
WHERE OWNER = 'PUBLIC'
ORDER BY DB_LINK;

PROMPT
PROMPT ============================================================
PROMPT 5. PRIVATE DATABASE LINKS
PROMPT ============================================================

SELECT
    OWNER,
    DB_LINK,
    USERNAME,
    HOST,
    CREATED
FROM DBA_DB_LINKS
WHERE OWNER <> 'PUBLIC'
ORDER BY OWNER, DB_LINK;

PROMPT
PROMPT ============================================================
PROMPT 6. DATABASE LINKS BY REMOTE CONNECTION TARGET
PROMPT ============================================================

SELECT
    HOST,
    COUNT(*) AS LINK_COUNT,
    COUNT(DISTINCT OWNER) AS OWNER_COUNT
FROM DBA_DB_LINKS
GROUP BY HOST
ORDER BY LINK_COUNT DESC, HOST;

PROMPT
PROMPT ============================================================
PROMPT 7. DATABASE LINK DEPENDENCIES
PROMPT ============================================================

SELECT
    OWNER,
    NAME,
    TYPE,
    REFERENCED_OWNER,
    REFERENCED_NAME,
    REFERENCED_TYPE,
    REFERENCED_LINK_NAME
FROM DBA_DEPENDENCIES
WHERE REFERENCED_LINK_NAME IS NOT NULL
ORDER BY OWNER, NAME, REFERENCED_LINK_NAME;

PROMPT
PROMPT ============================================================
PROMPT 8. DATABASE LINK COUNTS BY LINK OWNER TYPE
PROMPT ============================================================

SELECT
    CASE
        WHEN OWNER = 'PUBLIC' THEN 'PUBLIC'
        ELSE 'PRIVATE'
    END AS LINK_OWNER_TYPE,
    COUNT(*) AS TOTAL_LINKS
FROM DBA_DB_LINKS
GROUP BY
    CASE
        WHEN OWNER = 'PUBLIC' THEN 'PUBLIC'
        ELSE 'PRIVATE'
    END
ORDER BY LINK_OWNER_TYPE;

PROMPT
PROMPT ============================================================
PROMPT 9. DATABASE LINKS WITH MISSING USERNAME
PROMPT ============================================================

SELECT
    OWNER,
    DB_LINK,
    HOST,
    CREATED
FROM DBA_DB_LINKS
WHERE USERNAME IS NULL
ORDER BY OWNER, DB_LINK;

PROMPT
PROMPT ============================================================
PROMPT 10. DATABASE LINK ASSESSMENT SUMMARY
PROMPT ============================================================

SELECT
    COUNT(*) AS TOTAL_LINKS,
    COUNT(DISTINCT OWNER) AS TOTAL_OWNERS,
    COUNT(DISTINCT HOST) AS UNIQUE_REMOTE_TARGETS,
    SUM(CASE WHEN OWNER = 'PUBLIC' THEN 1 ELSE 0 END)
        AS PUBLIC_LINKS,
    SUM(CASE WHEN OWNER <> 'PUBLIC' THEN 1 ELSE 0 END)
        AS PRIVATE_LINKS
FROM DBA_DB_LINKS;

PROMPT
PROMPT ============================================================
PROMPT DATABASE LINK ASSESSMENT COMPLETED
PROMPT ============================================================

SPOOL OFF

SET ECHO OFF
