-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : scheduler_jobs_assessment.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/01-source-assessment/scheduler_jobs_assessment.sql
-- Purpose      : Assess Oracle Scheduler jobs for AWS migration
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access
-- Description:
--   1. Total Scheduler jobs
--   2. Jobs by owner and status
--   3. Complete Scheduler job inventory
--   4. Enabled and disabled jobs
--   5. Job schedules and repeat intervals
--   6. Scheduler programs
--   7. Job execution history
--   8. Failed and broken jobs
--   9. Jobs with external executable actions
--  10. Scheduler assessment summary
--
-- Important:
--   This script is read-only and does not execute or modify jobs.
-- ============================================================


-- ============================================================
-- File Name   : scheduler_jobs_assessment.sql
-- Purpose     : Assess Oracle Scheduler jobs for AWS migration
-- Migration   : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
--
-- Developed By : Sumit Gupta
-- GitHub       : https://github.com/sumitmasters2007/oracle-performance-tuning
--
-- Description:
--   1. Total Scheduler jobs
--   2. Jobs by owner and status
--   3. Complete Scheduler job inventory
--   4. Enabled and disabled jobs
--   5. Job schedules and repeat intervals
--   6. Scheduler programs
--   7. Job execution history
--   8. Failed and broken jobs
--   9. Jobs with external executable actions
--  10. Scheduler assessment summary
--
-- Important:
--   This script is read-only and does not execute or modify jobs.
-- ============================================================

SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 100
SET LINESIZE 250
SET TRIMSPOOL ON
SET TAB OFF
SET LONG 5000
SET LONGCHUNKSIZE 5000

COLUMN OWNER FORMAT A25
COLUMN JOB_NAME FORMAT A40
COLUMN JOB_TYPE FORMAT A20
COLUMN JOB_ACTION FORMAT A70 WORD_WRAPPED
COLUMN PROGRAM_NAME FORMAT A40
COLUMN SCHEDULE_NAME FORMAT A40
COLUMN SCHEDULE_TYPE FORMAT A20
COLUMN REPEAT_INTERVAL FORMAT A65 WORD_WRAPPED
COLUMN STATE FORMAT A18
COLUMN ENABLED FORMAT A10
COLUMN AUTO_DROP FORMAT A10
COLUMN STATUS FORMAT A15
COLUMN ACTUAL_START_DATE FORMAT A35
COLUMN RUN_DURATION FORMAT A25
COLUMN ADDITIONAL_INFO FORMAT A60 WORD_WRAPPED

SPOOL scheduler_jobs_assessment_output.txt

PROMPT
PROMPT ============================================================
PROMPT 1. TOTAL SCHEDULER JOBS
PROMPT ============================================================

SELECT COUNT(*) AS TOTAL_SCHEDULER_JOBS
FROM DBA_SCHEDULER_JOBS;

PROMPT
PROMPT ============================================================
PROMPT 2. SCHEDULER JOBS BY OWNER AND STATE
PROMPT ============================================================

SELECT
    OWNER,
    STATE,
    COUNT(*) AS JOB_COUNT
FROM DBA_SCHEDULER_JOBS
GROUP BY OWNER, STATE
ORDER BY OWNER, STATE;

PROMPT
PROMPT ============================================================
PROMPT 3. COMPLETE SCHEDULER JOB INVENTORY
PROMPT ============================================================

SELECT
    OWNER,
    JOB_NAME,
    JOB_TYPE,
    JOB_ACTION,
    PROGRAM_NAME,
    SCHEDULE_NAME,
    SCHEDULE_TYPE,
    REPEAT_INTERVAL,
    ENABLED,
    STATE,
    AUTO_DROP,
    LAST_START_DATE,
    NEXT_RUN_DATE
FROM DBA_SCHEDULER_JOBS
ORDER BY OWNER, JOB_NAME;

PROMPT
PROMPT ============================================================
PROMPT 4. ENABLED SCHEDULER JOBS
PROMPT ============================================================

SELECT
    OWNER,
    JOB_NAME,
    JOB_TYPE,
    JOB_ACTION,
    REPEAT_INTERVAL,
    STATE,
    NEXT_RUN_DATE
FROM DBA_SCHEDULER_JOBS
WHERE ENABLED = 'TRUE'
ORDER BY OWNER, JOB_NAME;

PROMPT
PROMPT ============================================================
PROMPT 5. DISABLED SCHEDULER JOBS
PROMPT ============================================================

SELECT
    OWNER,
    JOB_NAME,
    JOB_TYPE,
    JOB_ACTION,
    REPEAT_INTERVAL,
    STATE
FROM DBA_SCHEDULER_JOBS
WHERE ENABLED = 'FALSE'
ORDER BY OWNER, JOB_NAME;

PROMPT
PROMPT ============================================================
PROMPT 6. SCHEDULER JOBS WITH SCHEDULE DETAILS
PROMPT ============================================================

SELECT
    OWNER,
    JOB_NAME,
    SCHEDULE_OWNER,
    SCHEDULE_NAME,
    SCHEDULE_TYPE,
    START_DATE,
    REPEAT_INTERVAL,
    END_DATE
FROM DBA_SCHEDULER_JOBS
ORDER BY OWNER, JOB_NAME;

PROMPT
PROMPT ============================================================
PROMPT 7. SCHEDULER PROGRAM INVENTORY
PROMPT ============================================================

SELECT
    OWNER,
    PROGRAM_NAME,
    PROGRAM_TYPE,
    PROGRAM_ACTION,
    NUMBER_OF_ARGUMENTS,
    ENABLED
FROM DBA_SCHEDULER_PROGRAMS
ORDER BY OWNER, PROGRAM_NAME;

PROMPT
PROMPT ============================================================
PROMPT 8. SCHEDULER JOB EXECUTION HISTORY
PROMPT ============================================================

SELECT
    OWNER,
    JOB_NAME,
    STATUS,
    ACTUAL_START_DATE,
    RUN_DURATION,
    ERROR#,
    ADDITIONAL_INFO
FROM DBA_SCHEDULER_JOB_RUN_DETAILS
WHERE LOG_DATE >= SYSTIMESTAMP - INTERVAL '30' DAY
ORDER BY LOG_DATE DESC;

PROMPT
PROMPT ============================================================
PROMPT 9. FAILED SCHEDULER JOBS - LAST 30 DAYS
PROMPT ============================================================

SELECT
    OWNER,
    JOB_NAME,
    STATUS,
    ACTUAL_START_DATE,
    RUN_DURATION,
    ERROR#,
    ADDITIONAL_INFO
FROM DBA_SCHEDULER_JOB_RUN_DETAILS
WHERE STATUS = 'FAILED'
  AND LOG_DATE >= SYSTIMESTAMP - INTERVAL '30' DAY
ORDER BY LOG_DATE DESC;

PROMPT
PROMPT ============================================================
PROMPT 10. BROKEN OR FAILED-STATE SCHEDULER JOBS
PROMPT ============================================================

SELECT
    OWNER,
    JOB_NAME,
    STATE,
    ENABLED,
    FAILURE_COUNT,
    LAST_START_DATE,
    NEXT_RUN_DATE
FROM DBA_SCHEDULER_JOBS
WHERE STATE IN ('BROKEN', 'FAILED')
ORDER BY OWNER, JOB_NAME;

PROMPT
PROMPT ============================================================
PROMPT 11. JOBS USING EXTERNAL EXECUTABLE ACTIONS
PROMPT ============================================================

SELECT
    OWNER,
    JOB_NAME,
    JOB_TYPE,
    JOB_ACTION,
    ENABLED,
    STATE
FROM DBA_SCHEDULER_JOBS
WHERE JOB_TYPE = 'EXECUTABLE'
ORDER BY OWNER, JOB_NAME;

PROMPT
PROMPT ============================================================
PROMPT 12. JOBS BY JOB TYPE
PROMPT ============================================================

SELECT
    JOB_TYPE,
    COUNT(*) AS JOB_COUNT
FROM DBA_SCHEDULER_JOBS
GROUP BY JOB_TYPE
ORDER BY JOB_COUNT DESC;

PROMPT
PROMPT ============================================================
PROMPT 13. JOBS WITH REPEAT INTERVALS
PROMPT ============================================================

SELECT
    OWNER,
    JOB_NAME,
    REPEAT_INTERVAL,
    ENABLED,
    NEXT_RUN_DATE
FROM DBA_SCHEDULER_JOBS
WHERE REPEAT_INTERVAL IS NOT NULL
ORDER BY OWNER, JOB_NAME;

PROMPT
PROMPT ============================================================
PROMPT 14. SCHEDULER ASSESSMENT SUMMARY
PROMPT ============================================================

SELECT
    COUNT(*) AS TOTAL_JOBS,
    SUM(CASE WHEN ENABLED = 'TRUE' THEN 1 ELSE 0 END)
        AS ENABLED_JOBS,
    SUM(CASE WHEN ENABLED = 'FALSE' THEN 1 ELSE 0 END)
        AS DISABLED_JOBS,
    SUM(CASE WHEN JOB_TYPE = 'EXECUTABLE' THEN 1 ELSE 0 END)
        AS EXECUTABLE_JOBS,
    SUM(CASE WHEN REPEAT_INTERVAL IS NOT NULL THEN 1 ELSE 0 END)
        AS RECURRING_JOBS
FROM DBA_SCHEDULER_JOBS;

PROMPT
PROMPT ============================================================
PROMPT SCHEDULER JOB ASSESSMENT COMPLETED
PROMPT ============================================================

SPOOL OFF

SET ECHO OFF
