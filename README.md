# 11-oracle-to-aws-migration
A practical collection of Oracle SQL scripts for source database assessment, migration readiness, performance baselining, data validation, and post-migration verification for Oracle-to-AWS database migrations (Amazon RDS, Aurora PostgreSQL, and EC2).


# Oracle to AWS Database Migration – Scripts Toolkit

A comprehensive collection of practical Oracle SQL scripts designed to support end-to-end database migration initiatives from on-premises Oracle environments to Amazon Web Services (AWS).

This toolkit helps Oracle DBAs, Database Engineers, Cloud Architects, and Migration Specialists assess source databases, identify migration challenges, establish performance baselines, validate migrated data, and perform post-migration health checks.

### Key Features

- **Source Database Assessment:** Oracle version, database configuration, schemas, tables, tablespaces, database size, and installed components.
- **Migration Readiness Analysis:** Unsupported data types, database features, PL/SQL dependencies, partitioning, character sets, and compatibility checks.
- **Performance Baseline:** SQL execution statistics, CPU utilization, wait events, and workload analysis.
- **Data Validation:** Row-count comparisons, table-level validation, schema object verification, and sequence checks.
- **Post-Migration Verification:** Target database health, schema validation, indexes, statistics, and application connectivity.

### Supported AWS Migration Targets

- Amazon RDS for Oracle
- Amazon RDS for PostgreSQL
- Amazon Aurora PostgreSQL-Compatible Edition
- Oracle and PostgreSQL databases hosted on Amazon EC2

### Migration Technologies

Designed to complement AWS Database Migration Service (AWS DMS), Oracle Data Pump, AWS Schema Conversion Tool (AWS SCT), Ora2Pg, and other database migration utilities.

### Project Objective

To provide reusable, practical, and DBA-friendly scripts that simplify Oracle database migration assessment, reduce migration risks, improve data validation, and support successful cloud database modernization.

**Note:** These scripts support assessment, preparation, and validation. Actual data movement and schema conversion require appropriate migration tools and target-specific procedures.
