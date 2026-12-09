-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 05_schema_migration_assessments.sql
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/04-schema-migration/05_schema_migration_assessments.sql
-- Purpose      : Consolidated Oracle schema migration assessment
-- Migration    : Oracle to AWS (RDS / EC2 / Aurora PostgreSQL)
-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

-- ASSESSMENTS:
--   01. Foreign key constraints
--   02. Unique constraints
--   03. Check constraints
--   04. Index inventory
--   05. Index column details
--   06. Partitioning assessment
--   07. Partition key columns
--   08. Sequence inventory
--   09. View inventory
--   10. Materialized view inventory
--   11. Stored procedures and functions
--   12. Packages and package bodies
--   13. Trigger inventory
--   14. Synonym inventory
--   15. Database link inventory
--   16. LOB column assessment
--   17. External table assessment
--   18. Object dependency analysis
--   19. Invalid object assessment
--   20. Schema storage assessment
--   21. Schema object summary
--   22. Migration assessment collection metadata

-- IMPORTANT:
--   Read-only assessment script.
--   Does not create, alter, or drop database objects.
--   Does not export application data.
--   Does not execute table COUNT(*) operations.

============================================================
SET ECHO ON
SET FEEDBACK ON
SET VERIFY OFF
SET PAGESIZE 100
SET LINESIZE 260
SET TRIMSPOOL ON
SET TAB OFF

COLUMN OWNER FORMAT A25
COLUMN TABLE_NAME FORMAT A35
COLUMN CONSTRAINT_NAME FORMAT A35
COLUMN REFERENCED_OWNER FORMAT A25
COLUMN REFERENCED_CONSTRAINT FORMAT A35
COLUMN COLUMN_NAMES FORMAT A90
COLUMN INDEX_NAME FORMAT A35
COLUMN INDEX_TYPE FORMAT A25
COLUMN OBJECT_NAME FORMAT A40
COLUMN OBJECT_TYPE FORMAT A25
COLUMN SEQUENCE_NAME FORMAT A40
COLUMN VIEW_NAME FORMAT A40
COLUMN MVIEW_NAME FORMAT A40
COLUMN TRIGGER_NAME FORMAT A40
COLUMN SYNONYM_NAME FORMAT A40
COLUMN DB_LINK FORMAT A40
COLUMN HOST FORMAT A50
COLUMN COLUMN_NAME FORMAT A35
COLUMN SEGMENT_NAME FORMAT A40
COLUMN TABLESPACE_NAME FORMAT A25
COLUMN STATUS FORMAT A15
COLUMN VALIDATED FORMAT A15
COLUMN WAITING_OBJECT FORMAT A40

PROMPT
PROMPT =====================================================================
PROMPT 01. FOREIGN KEY CONSTRAINT ASSESSMENT
PROMPT =====================================================================

SELECT
    C.OWNER,
    C.TABLE_NAME,
    C.CONSTRAINT_NAME,
    C.R_OWNER AS REFERENCED_OWNER,
    RC.TABLE_NAME AS REFERENCED_TABLE,
    C.R_CONSTRAINT_NAME AS REFERENCED_CONSTRAINT,
    C.DELETE_RULE,
    C.STATUS,
    C.VALIDATED,
    C.DEFERRABLE
FROM DBA_CONSTRAINTS C
JOIN DBA_USERS U
    ON U.USERNAME = C.OWNER
LEFT JOIN DBA_CONSTRAINTS RC
    ON RC.OWNER = C.R_OWNER
   AND RC.CONSTRAINT_NAME = C.R_CONSTRAINT_NAME
WHERE C.CONSTRAINT_TYPE = 'R'
  AND U.ORACLE_MAINTAINED = 'N'
ORDER BY C.OWNER, C.TABLE_NAME;

PROMPT
PROMPT FOREIGN KEY COLUMN MAPPING
PROMPT =====================================================================

SELECT
    C.OWNER,
    C.TABLE_NAME,
    C.CONSTRAINT_NAME,
    CC.COLUMN_NAME,
    CC.POSITION,
    C.R_OWNER AS REFERENCED_OWNER,
    RC.TABLE_NAME AS REFERENCED_TABLE,
    RCC.COLUMN_NAME AS REFERENCED_COLUMN
FROM DBA_CONSTRAINTS C
JOIN DBA_CONS_COLUMNS CC
    ON CC.OWNER = C.OWNER
   AND CC.CONSTRAINT_NAME = C.CONSTRAINT_NAME
   AND CC.TABLE_NAME = C.TABLE_NAME
LEFT JOIN DBA_CONSTRAINTS RC
    ON RC.OWNER = C.R_OWNER
   AND RC.CONSTRAINT_NAME = C.R_CONSTRAINT_NAME
LEFT JOIN DBA_CONS_COLUMNS RCC
    ON RCC.OWNER = RC.OWNER
   AND RCC.CONSTRAINT_NAME = RC.CONSTRAINT_NAME
   AND RCC.POSITION = CC.POSITION
WHERE C.CONSTRAINT_TYPE = 'R'
ORDER BY C.OWNER, C.TABLE_NAME, C.CONSTRAINT_NAME, CC.POSITION;

PROMPT
PROMPT FOREIGN KEY STATUS SUMMARY
PROMPT =====================================================================

SELECT
    OWNER,
    STATUS,
    VALIDATED,
    COUNT(*) AS FOREIGN_KEY_COUNT
FROM DBA_CONSTRAINTS
WHERE CONSTRAINT_TYPE = 'R'
GROUP BY OWNER, STATUS, VALIDATED
ORDER BY OWNER, STATUS;

PROMPT
PROMPT =====================================================================
PROMPT 02. UNIQUE CONSTRAINT ASSESSMENT
PROMPT =====================================================================

SELECT
    C.OWNER,
    C.TABLE_NAME,
    C.CONSTRAINT_NAME,
    C.STATUS,
    C.VALIDATED,
    C.DEFERRABLE,
    C.INDEX_OWNER,
    C.INDEX_NAME
FROM DBA_CONSTRAINTS C
WHERE C.CONSTRAINT_TYPE = 'U'
ORDER BY C.OWNER, C.TABLE_NAME;

PROMPT
PROMPT UNIQUE CONSTRAINT COLUMNS
PROMPT =====================================================================

SELECT
    C.OWNER,
    C.TABLE_NAME,
    C.CONSTRAINT_NAME,
    CC.POSITION,
    CC.COLUMN_NAME
FROM DBA_CONSTRAINTS C
JOIN DBA_CONS_COLUMNS CC
    ON CC.OWNER = C.OWNER
   AND CC.CONSTRAINT_NAME = C.CONSTRAINT_NAME
   AND CC.TABLE_NAME = C.TABLE_NAME
WHERE C.CONSTRAINT_TYPE = 'U'
ORDER BY C.OWNER, C.TABLE_NAME, C.CONSTRAINT_NAME, CC.POSITION;

PROMPT
PROMPT =====================================================================
PROMPT 03. CHECK CONSTRAINT ASSESSMENT
PROMPT =====================================================================

SELECT
    OWNER,
    TABLE_NAME,
    CONSTRAINT_NAME,
    STATUS,
    VALIDATED,
    SEARCH_CONDITION_VC
FROM DBA_CONSTRAINTS
WHERE CONSTRAINT_TYPE = 'C'
ORDER BY OWNER, TABLE_NAME, CONSTRAINT_NAME;

PROMPT
PROMPT CHECK CONSTRAINT STATUS SUMMARY
PROMPT =====================================================================

SELECT
    OWNER,
    STATUS,
    VALIDATED,
    COUNT(*) AS CHECK_CONSTRAINT_COUNT
FROM DBA_CONSTRAINTS
WHERE CONSTRAINT_TYPE = 'C'
GROUP BY OWNER, STATUS, VALIDATED
ORDER BY OWNER, STATUS;

PROMPT
PROMPT =====================================================================
PROMPT 04. INDEX INVENTORY
PROMPT =====================================================================

SELECT
    OWNER,
    TABLE_OWNER,
    TABLE_NAME,
    INDEX_NAME,
    INDEX_TYPE,
    UNIQUENESS,
    STATUS,
    TABLESPACE_NAME,
    PARTITIONED,
    LOGGING,
    VISIBILITY,
    DISTINCT_KEYS,
    LEAF_BLOCKS,
    CLUSTERING_FACTOR,
    LAST_ANALYZED
FROM DBA_INDEXES
WHERE TABLE_OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY TABLE_OWNER, TABLE_NAME, INDEX_NAME;

PROMPT
PROMPT INDEX COUNTS BY SCHEMA AND TYPE
PROMPT =====================================================================

SELECT
    TABLE_OWNER,
    INDEX_TYPE,
    UNIQUENESS,
    STATUS,
    COUNT(*) AS INDEX_COUNT
FROM DBA_INDEXES
WHERE TABLE_OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY TABLE_OWNER, INDEX_TYPE, UNIQUENESS, STATUS
ORDER BY TABLE_OWNER, INDEX_TYPE;

PROMPT
PROMPT UNUSABLE INDEXES
PROMPT =====================================================================

SELECT
    OWNER,
    INDEX_NAME,
    TABLE_OWNER,
    TABLE_NAME,
    STATUS,
    INDEX_TYPE
FROM DBA_INDEXES
WHERE STATUS = 'UNUSABLE'
ORDER BY OWNER, INDEX_NAME;

PROMPT
PROMPT =====================================================================
PROMPT 05. INDEX COLUMN DETAILS
PROMPT =====================================================================

SELECT
    INDEX_OWNER,
    INDEX_NAME,
    TABLE_OWNER,
    TABLE_NAME,
    COLUMN_POSITION,
    COLUMN_NAME,
    DESCEND
FROM DBA_IND_COLUMNS
WHERE TABLE_OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY
    TABLE_OWNER,
    TABLE_NAME,
    INDEX_NAME,
    COLUMN_POSITION;

PROMPT
PROMPT =====================================================================
PROMPT 06. PARTITIONING ASSESSMENT
PROMPT =====================================================================

SELECT
    OWNER,
    TABLE_NAME,
    PARTITIONING_TYPE,
    SUBPARTITIONING_TYPE,
    PARTITION_COUNT,
    DEF_SUBPARTITION_COUNT
FROM DBA_PART_TABLES
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT PARTITION COUNTS BY TABLE
PROMPT =====================================================================

SELECT
    TABLE_OWNER,
    TABLE_NAME,
    COUNT(*) AS PARTITION_COUNT
FROM DBA_TAB_PARTITIONS
WHERE TABLE_OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY TABLE_OWNER, TABLE_NAME
ORDER BY TABLE_OWNER, TABLE_NAME;

PROMPT
PROMPT PARTITION DETAILS
PROMPT =====================================================================

SELECT
    TABLE_OWNER,
    TABLE_NAME,
    PARTITION_NAME,
    PARTITION_POSITION,
    TABLESPACE_NAME,
    NUM_ROWS,
    BLOCKS,
    LAST_ANALYZED
FROM DBA_TAB_PARTITIONS
WHERE TABLE_OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY TABLE_OWNER, TABLE_NAME, PARTITION_POSITION;

PROMPT
PROMPT SUBPARTITION DETAILS
PROMPT =====================================================================

SELECT
    TABLE_OWNER,
    TABLE_NAME,
    PARTITION_NAME,
    SUBPARTITION_NAME,
    SUBPARTITION_POSITION,
    TABLESPACE_NAME,
    NUM_ROWS,
    BLOCKS
FROM DBA_TAB_SUBPARTITIONS
WHERE TABLE_OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY
    TABLE_OWNER,
    TABLE_NAME,
    PARTITION_NAME,
    SUBPARTITION_POSITION;

PROMPT
PROMPT =====================================================================
PROMPT 07. PARTITION KEY COLUMN ASSESSMENT
PROMPT =====================================================================

SELECT
    OWNER,
    NAME AS TABLE_NAME,
    OBJECT_TYPE,
    COLUMN_NAME,
    COLUMN_POSITION
FROM DBA_PART_KEY_COLUMNS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, NAME, OBJECT_TYPE, COLUMN_POSITION;

PROMPT
PROMPT =====================================================================
PROMPT 08. SEQUENCE INVENTORY
PROMPT =====================================================================

SELECT
    SEQUENCE_OWNER,
    SEQUENCE_NAME,
    MIN_VALUE,
    MAX_VALUE,
    INCREMENT_BY,
    CYCLE_FLAG,
    ORDER_FLAG,
    CACHE_SIZE,
    LAST_NUMBER
FROM DBA_SEQUENCES
WHERE SEQUENCE_OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY SEQUENCE_OWNER, SEQUENCE_NAME;

PROMPT
PROMPT SEQUENCE COUNTS BY SCHEMA
PROMPT =====================================================================

SELECT
    SEQUENCE_OWNER,
    COUNT(*) AS SEQUENCE_COUNT
FROM DBA_SEQUENCES
WHERE SEQUENCE_OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY SEQUENCE_OWNER
ORDER BY SEQUENCE_OWNER;

PROMPT
PROMPT =====================================================================
PROMPT 09. VIEW INVENTORY
PROMPT =====================================================================

SELECT
    OWNER,
    VIEW_NAME,
    TEXT_LENGTH,
    TEXT_VC
FROM DBA_VIEWS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, VIEW_NAME;

PROMPT
PROMPT VIEW COUNTS BY SCHEMA
PROMPT =====================================================================

SELECT
    OWNER,
    COUNT(*) AS VIEW_COUNT
FROM DBA_VIEWS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER
ORDER BY OWNER;

PROMPT
PROMPT =====================================================================
PROMPT 10. MATERIALIZED VIEW INVENTORY
PROMPT =====================================================================

SELECT
    OWNER,
    MVIEW_NAME,
    CONTAINER_NAME,
    UPDATABLE,
    REFRESH_MODE,
    REFRESH_METHOD,
    BUILD_MODE,
    FAST_REFRESHABLE,
    LAST_REFRESH_TYPE,
    LAST_REFRESH_DATE,
    STALENESS
FROM DBA_MVIEWS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, MVIEW_NAME;

PROMPT
PROMPT =====================================================================
PROMPT 11. PROCEDURE AND FUNCTION INVENTORY
PROMPT =====================================================================

SELECT
    OWNER,
    OBJECT_NAME,
    OBJECT_TYPE,
    STATUS,
    CREATED,
    LAST_DDL_TIME
FROM DBA_OBJECTS
WHERE OBJECT_TYPE IN ('PROCEDURE', 'FUNCTION')
  AND OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, OBJECT_TYPE, OBJECT_NAME;

PROMPT
PROMPT PROCEDURE AND FUNCTION COUNTS
PROMPT =====================================================================

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS OBJECT_COUNT
FROM DBA_OBJECTS
WHERE OBJECT_TYPE IN ('PROCEDURE', 'FUNCTION')
  AND OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, OBJECT_TYPE
ORDER BY OWNER, OBJECT_TYPE;

PROMPT
PROMPT =====================================================================
PROMPT 12. PACKAGE AND PACKAGE BODY INVENTORY
PROMPT =====================================================================

SELECT
    OWNER,
    OBJECT_NAME,
    OBJECT_TYPE,
    STATUS,
    CREATED,
    LAST_DDL_TIME
FROM DBA_OBJECTS
WHERE OBJECT_TYPE IN ('PACKAGE', 'PACKAGE BODY')
  AND OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, OBJECT_NAME, OBJECT_TYPE;

PROMPT
PROMPT =====================================================================
PROMPT 13. TRIGGER INVENTORY
PROMPT =====================================================================

SELECT
    OWNER,
    TRIGGER_NAME,
    TRIGGER_TYPE,
    TRIGGERING_EVENT,
    TABLE_OWNER,
    TABLE_NAME,
    STATUS,
    WHEN_CLAUSE
FROM DBA_TRIGGERS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, TABLE_NAME, TRIGGER_NAME;

PROMPT
PROMPT TRIGGER COUNTS BY SCHEMA AND STATUS
PROMPT =====================================================================

SELECT
    OWNER,
    STATUS,
    COUNT(*) AS TRIGGER_COUNT
FROM DBA_TRIGGERS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, STATUS
ORDER BY OWNER, STATUS;

PROMPT
PROMPT =====================================================================
PROMPT 14. SYNONYM INVENTORY
PROMPT =====================================================================

SELECT
    OWNER,
    SYNONYM_NAME,
    TABLE_OWNER,
    TABLE_NAME,
    DB_LINK
FROM DBA_SYNONYMS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, SYNONYM_NAME;

PROMPT
PROMPT =====================================================================
PROMPT 15. DATABASE LINK INVENTORY
PROMPT =====================================================================

SELECT
    OWNER,
    DB_LINK,
    USERNAME,
    HOST,
    CREATED
FROM DBA_DB_LINKS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, DB_LINK;

PROMPT
PROMPT =====================================================================
PROMPT 16. LOB COLUMN ASSESSMENT
PROMPT =====================================================================

SELECT
    OWNER,
    TABLE_NAME,
    COLUMN_NAME,
    SEGMENT_NAME,
    INDEX_NAME,
    TABLESPACE_NAME,
    CHUNK,
    PCTVERSION,
    RETENTION,
    IN_ROW,
    SECUREFILE,
    COMPRESSION,
    DEDUPLICATION
FROM DBA_LOBS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, TABLE_NAME, COLUMN_NAME;

PROMPT
PROMPT LOB STORAGE SUMMARY
PROMPT =====================================================================

SELECT
    OWNER,
    SECUREFILE,
    IN_ROW,
    COUNT(*) AS LOB_COLUMN_COUNT
FROM DBA_LOBS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, SECUREFILE, IN_ROW
ORDER BY OWNER, SECUREFILE;

PROMPT
PROMPT =====================================================================
PROMPT 17. EXTERNAL TABLE ASSESSMENT
PROMPT =====================================================================

SELECT
    OWNER,
    TABLE_NAME,
    TYPE_NAME,
    DEFAULT_DIRECTORY_NAME,
    ACCESS_TYPE
FROM DBA_EXTERNAL_TABLES
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT EXTERNAL TABLE LOCATION DETAILS
PROMPT =====================================================================

SELECT
    OWNER,
    TABLE_NAME,
    LOCATION,
    DIRECTORY_OWNER,
    DIRECTORY_NAME
FROM DBA_EXTERNAL_LOCATIONS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, TABLE_NAME;

PROMPT
PROMPT =====================================================================
PROMPT 18. OBJECT DEPENDENCY ANALYSIS
PROMPT =====================================================================

SELECT
    OWNER,
    NAME AS OBJECT_NAME,
    TYPE AS OBJECT_TYPE,
    REFERENCED_OWNER,
    REFERENCED_NAME,
    REFERENCED_TYPE,
    DEPENDENCY_TYPE
FROM DBA_DEPENDENCIES
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, NAME, REFERENCED_OWNER, REFERENCED_NAME;

PROMPT
PROMPT OBJECT DEPENDENCY COUNTS
PROMPT =====================================================================

SELECT
    OWNER,
    TYPE AS OBJECT_TYPE,
    COUNT(*) AS DEPENDENCY_COUNT
FROM DBA_DEPENDENCIES
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, TYPE
ORDER BY OWNER, TYPE;

PROMPT
PROMPT CROSS-SCHEMA DEPENDENCIES
PROMPT =====================================================================

SELECT
    OWNER AS DEPENDENT_OWNER,
    NAME AS DEPENDENT_OBJECT,
    TYPE AS DEPENDENT_TYPE,
    REFERENCED_OWNER,
    REFERENCED_NAME,
    REFERENCED_TYPE
FROM DBA_DEPENDENCIES
WHERE OWNER <> REFERENCED_OWNER
  AND OWNER NOT IN ('SYS', 'SYSTEM')
  AND REFERENCED_OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, NAME;

PROMPT
PROMPT =====================================================================
PROMPT 19. INVALID OBJECT ASSESSMENT
PROMPT =====================================================================

SELECT
    OWNER,
    OBJECT_NAME,
    OBJECT_TYPE,
    STATUS,
    CREATED,
    LAST_DDL_TIME
FROM DBA_OBJECTS
WHERE STATUS = 'INVALID'
  AND OWNER NOT IN ('SYS', 'SYSTEM')
ORDER BY OWNER, OBJECT_TYPE, OBJECT_NAME;

PROMPT
PROMPT INVALID OBJECT COUNTS
PROMPT =====================================================================

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS INVALID_OBJECT_COUNT
FROM DBA_OBJECTS
WHERE STATUS = 'INVALID'
  AND OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, OBJECT_TYPE
ORDER BY OWNER, OBJECT_TYPE;

PROMPT
PROMPT =====================================================================
PROMPT 20. SCHEMA STORAGE ASSESSMENT
PROMPT =====================================================================

SELECT
    OWNER,
    SEGMENT_TYPE,
    COUNT(*) AS SEGMENT_COUNT,
    ROUND(SUM(BYTES) / 1024 / 1024, 2) AS ALLOCATED_MB,
    ROUND(SUM(BYTES) / 1024 / 1024 / 1024, 2)
        AS ALLOCATED_GB
FROM DBA_SEGMENTS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, SEGMENT_TYPE
ORDER BY OWNER, SUM(BYTES) DESC;

PROMPT
PROMPT TOP 50 LARGEST SCHEMA SEGMENTS
PROMPT =====================================================================

SELECT *
FROM (
    SELECT
        OWNER,
        SEGMENT_NAME,
        SEGMENT_TYPE,
        TABLESPACE_NAME,
        ROUND(BYTES / 1024 / 1024, 2) AS ALLOCATED_MB,
        ROUND(BYTES / 1024 / 1024 / 1024, 2)
            AS ALLOCATED_GB
    FROM DBA_SEGMENTS
    WHERE OWNER NOT IN ('SYS', 'SYSTEM')
    ORDER BY BYTES DESC
)
WHERE ROWNUM <= 50;

PROMPT
PROMPT =====================================================================
PROMPT 21. SCHEMA OBJECT SUMMARY
PROMPT =====================================================================

SELECT
    OWNER,
    OBJECT_TYPE,
    COUNT(*) AS OBJECT_COUNT,
    SUM(CASE WHEN STATUS = 'INVALID' THEN 1 ELSE 0 END)
        AS INVALID_COUNT
FROM DBA_OBJECTS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, OBJECT_TYPE
ORDER BY OWNER, OBJECT_TYPE;

PROMPT
PROMPT =====================================================================
PROMPT 22. CONSTRAINT SUMMARY
PROMPT =====================================================================

SELECT
    OWNER,
    CONSTRAINT_TYPE,
    COUNT(*) AS CONSTRAINT_COUNT,
    SUM(CASE WHEN STATUS = 'ENABLED' THEN 1 ELSE 0 END)
        AS ENABLED_COUNT,
    SUM(CASE WHEN STATUS = 'DISABLED' THEN 1 ELSE 0 END)
        AS DISABLED_COUNT
FROM DBA_CONSTRAINTS
WHERE OWNER NOT IN ('SYS', 'SYSTEM')
GROUP BY OWNER, CONSTRAINT_TYPE
ORDER BY OWNER, CONSTRAINT_TYPE;

PROMPT
PROMPT =====================================================================
PROMPT 23. MIGRATION ASSESSMENT COLLECTION METADATA
PROMPT =====================================================================

SELECT
    SYS_CONTEXT('USERENV', 'DB_NAME') AS DATABASE_NAME,
    SYS_CONTEXT('USERENV', 'SESSION_USER') AS COLLECTION_USER,
    SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') AS CURRENT_SCHEMA,
    SYS_CONTEXT('USERENV', 'CON_NAME') AS CONTAINER_NAME,
    SYSDATE AS COLLECTION_DATE
FROM DUAL;

PROMPT
PROMPT =====================================================================
PROMPT SCHEMA MIGRATION REMAINING ASSESSMENTS COMPLETED
PROMPT =====================================================================

SET VERIFY ON
