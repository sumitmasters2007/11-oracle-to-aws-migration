
-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 03_final_data_synchronization_checklist.md
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/07-cutover-and-rollback/03_final_data_synchronization_checklist.md

-- Purpose:
-- This document defines the controlled final synchronization procedure before production cutover.


-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

 IMPORTANT:
============================================================


## 1. Purpose

This document defines the controlled final synchronization procedure before production cutover.

The objectives are to:

- Minimize data loss during migration.
- Complete outstanding change data capture (CDC).
- Reconcile source and target data.
- Coordinate application write freeze.
- Confirm target database readiness.
- Obtain authorization before application traffic is redirected.

## 2. Migration Information

| Item | Details |
|---|---|
| Source database | Oracle 19c |
| Target database | AWS target |
| Migration method | AWS DMS / approved migration tooling |
| Application schema | PORTAL |
| Planned synchronization date | To be confirmed |
| Write freeze start | To be confirmed |
| Final synchronization start | To be confirmed |
| Final synchronization completion | To be confirmed |
| DBA lead | To be assigned |
| AWS migration lead | To be assigned |
| Application owner | To be assigned |
| Change request | To be recorded |

## 3. Pre-Synchronization Readiness

### Source database

- [ ] Source database is available.
- [ ] Source database health assessment completed.
- [ ] No unresolved critical database alerts.
- [ ] Source backup completed and verified.
- [ ] Archive logging configuration reviewed.
- [ ] Supplemental logging requirements verified, if applicable.
- [ ] Long-running transactions identified.
- [ ] Active application sessions reviewed.
- [ ] Scheduled database jobs reviewed.
- [ ] Application batch processes identified.
- [ ] Database links and external dependencies documented.
- [ ] Final source connection details recorded.

### AWS target database

- [ ] Target database is available.
- [ ] Target database health verified.
- [ ] Required schema objects are present.
- [ ] Required users and privileges are configured.
- [ ] Primary keys and unique keys reviewed.
- [ ] Indexes reviewed.
- [ ] Constraints reviewed.
- [ ] Target storage capacity verified.
- [ ] Target backup configuration verified.
- [ ] Application connectivity tested.
- [ ] Monitoring and alerting enabled.

### AWS DMS

- [ ] Source endpoint is available.
- [ ] Target endpoint is available.
- [ ] Replication instance is healthy.
- [ ] Full-load phase completed.
- [ ] CDC phase operational, if applicable.
- [ ] Table-level load statistics reviewed.
- [ ] No unexplained suspended tables.
- [ ] DMS task logs reviewed.
- [ ] CDC latency reviewed.
- [ ] DMS data validation results reviewed, if enabled.
- [ ] DMS error handling reviewed.
- [ ] Final synchronization owner identified.

## 4. Application Write Freeze

The application write freeze is a controlled period during which application changes to the source database are stopped to establish a final synchronization point.

### Before enabling the freeze

- [ ] Business stakeholders notified.
- [ ] Application support team notified.
- [ ] Batch processing schedule reviewed.
- [ ] Scheduled application jobs identified.
- [ ] External integrations reviewed.
- [ ] Application write-freeze procedure approved.
- [ ] Read-only or maintenance mode procedure tested, if applicable.
- [ ] Rollback decision authority available.

### Execute write freeze

- [ ] Application write traffic stopped.
- [ ] New transactions prevented on the source.
- [ ] Batch jobs paused through the approved operational process.
- [ ] External writers stopped or controlled.
- [ ] Background processing stopped or verified idle.
- [ ] Existing transactions allowed to complete or handled under an approved plan.
- [ ] Application owners confirm write freeze.

**Important:** Do not terminate database sessions indiscriminately. Identify application sessions and coordinate transaction completion with the application and DBA teams.

## 5. Confirm Source Database Quiescence

After application writes are stopped:

- [ ] Review active application sessions.
- [ ] Review open transactions.
- [ ] Review long-running transactions.
- [ ] Review blocking sessions.
- [ ] Confirm application writes have stopped.
- [ ] Confirm scheduled jobs are not modifying migrated tables.
- [ ] Confirm external integrations are not writing to the source.
- [ ] Record the agreed final synchronization point.

Capture:

| Item | Recorded Value |
|---|---|
| Application write freeze timestamp | |
| Source database timestamp | |
| Source SCN, if captured | |
| Outstanding transactions | |
| Active application sessions | |
| DBA confirmation | |
| Application owner confirmation | |

## 6. Final AWS DMS Synchronization

AWS DMS must be monitored using the AWS Management Console, AWS CLI, or supported monitoring interfaces.

### Full-load validation

- [ ] Full-load phase completed.
- [ ] All expected tables processed.
- [ ] No unexplained table failures.
- [ ] Table-level statistics reviewed.
- [ ] Table selection rules reviewed.
- [ ] Transformation rules reviewed.
- [ ] Table error details reviewed.

### CDC validation

- [ ] CDC task is operational.
- [ ] Source changes are being captured.
- [ ] Target changes are being applied.
- [ ] CDC latency reviewed.
- [ ] Outstanding changes have been processed.
- [ ] No unresolved CDC errors remain.
- [ ] No unexpected suspended tables.
- [ ] Final replication state recorded.

### Record final DMS metrics

| Metric | Value |
|---|---|
| Replication task identifier | |
| Replication task status | |
| Full-load status | |
| CDC status | |
| Tables loaded | |
| Tables with errors | |
| CDC source latency | |
| CDC target latency | |
| Validation failures | |
| Final monitoring timestamp | |

**Important:** A low or zero CDC latency value alone is not proof that all data has been synchronized. Confirm task status, table-level statistics, errors, and the source/target consistency point.

## 7. Data Reconciliation

Perform the final reconciliation after CDC has caught up.

### Schema validation

- [ ] Table inventory compared.
- [ ] Column definitions reviewed.
- [ ] Data types reviewed.
- [ ] Primary keys reviewed.
- [ ] Foreign keys reviewed.
- [ ] Indexes reviewed.
- [ ] Views and procedures reviewed where supported.
- [ ] Invalid objects investigated.

### Table-level validation

- [ ] Critical table row counts compared.
- [ ] High-volume tables reviewed.
- [ ] Empty tables investigated.
- [ ] Tables with unexpected differences investigated.
- [ ] DMS table errors resolved.
- [ ] Data filters and transformations reviewed.

### Business data validation

- [ ] Critical business records reconciled.
- [ ] Financial or transactional totals compared, where applicable.
- [ ] Date and timestamp conversions reviewed.
- [ ] Numeric precision reviewed.
- [ ] Null-value behavior reviewed.
- [ ] Character-set conversions reviewed.
- [ ] LOB data validated for critical tables.
- [ ] Application-specific validation completed.

For high-risk tables, perform additional row-level or checksum-based validation using stable business keys.

## 8. Data Consistency Requirements

Final source and target comparisons must refer to equivalent data states.

Where possible:

1. Capture a consistent source snapshot or SCN.
2. Confirm the source write freeze.
3. Allow DMS CDC to process all relevant changes.
4. Confirm the final synchronization state.
5. Compare source and target at the agreed consistency point.
6. Document exceptions and accepted differences.

Do not compare row counts collected at unrelated timestamps and treat the differences as conclusive migration errors.

For Oracle-to-PostgreSQL or other heterogeneous migrations, use target-native validation queries and account for differences in data types, collations, and database semantics.

## 9. Final Synchronization Approval

| Team | Responsibility | Approval |
|---|---|---|
| Oracle DBA | Source database consistency | |
| AWS DBA / Cloud Team | Target database readiness | |
| Migration Team | DMS synchronization | |
| Application Team | Write freeze and testing | |
| Business Owner | Business data reconciliation | |
| Change Management | Cutover authorization | |

## 10. Go / No-Go Criteria

### GO

- [ ] Application write freeze confirmed.
- [ ] Final CDC synchronization completed.
- [ ] No unresolved critical DMS errors.
- [ ] Critical table reconciliation completed.
- [ ] Target database is healthy.
- [ ] Application connectivity is confirmed.
- [ ] Rollback strategy is approved.
- [ ] Business and technical approvals received.

### NO-GO

- [ ] CDC is not caught up or its completion cannot be established.
- [ ] Critical tables have unexplained data discrepancies.
- [ ] DMS has unresolved critical failures.
- [ ] Source application writes are still occurring unexpectedly.
- [ ] Target database is unstable.
- [ ] Required recovery or rollback procedures are unavailable.
- [ ] Required approvals are missing.

## 11. Final Synchronization Decision

| Field | Value |
|---|---|
| Final decision | GO / NO-GO |
| Source write freeze confirmed | |
| Final CDC completion confirmed | |
| Reconciliation completed | |
| Open critical exceptions | |
| Decision owner | |
| Approval timestamp | |
| Comments | |

## 12. Post-Synchronization Actions

After synchronization approval:

- [ ] Preserve source validation logs.
- [ ] Preserve target validation logs.
- [ ] Export or retain DMS task statistics.
- [ ] Retain CloudWatch monitoring evidence.
- [ ] Record final synchronization timestamp.
- [ ] Record final source consistency point.
- [ ] Record outstanding exceptions.
- [ ] Confirm application cutover authorization.
- [ ] Proceed to `05_application_cutover_checklist.md` only after the approved cutover decision.

## 13. Important Rollback Consideration

After production writes begin on the AWS target, the target may contain changes not present on the original Oracle source.

Switching the application back to Oracle without reconciling those writes can cause data loss or inconsistent application behavior.

Before cutover, define:

- The rollback decision window.
- The last safe rollback point.
- Whether reverse replication is supported.
- How target-side writes will be reconciled.
- The maximum acceptable data loss.
- Who authorizes rollback.

Do not resume source-side writes after cutover unless the approved rollback and data-reconciliation procedure has been executed.

---

**Document Control:** This checklist must be completed and approved during the production cutover window. Record all timestamps in a consistent time zone.
