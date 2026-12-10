
-- ============================================================
-- Copyright (c) 2026 Sumit Gupta
-- Author       : Sumit Gupta
-- Maintainer   : Sumit Gupta
-- File Name    : 04_dms_final_cdc_validation.md
-- Developed By : Sumit Gupta
-- GitHub       : sumitmasters2007
-- Repository   : Oracle to AWS Database Migration – Scripts Toolkit
-- GitHub Path  : 11-oracle-to-aws-migration/07-cutover-and-rollback/04_dms_final_cdc_validation.md

-- Purpose:
-- This document defines the final validation procedure for AWS DMS before switching application connectivity from the Oracle source database to the AWS target database.


-- Compatibility: Oracle Database 19c
-- Execution    : SQL*Plus / SQLcl / SQL Developer
-- Access       : Read-only database access

 IMPORTANT:
============================================================

## 1. Purpose

The validation confirms:

- AWS DMS replication task is in the expected state.
- Full-load processing has completed.
- CDC is processing source changes.
- No unexplained table-level errors exist.
- CDC latency has reached an acceptable level.
- DMS validation results have been reviewed.
- Source and target data reconciliation is complete.
- The application is ready for production cutover.

**Important:** Low CDC latency alone does not prove that the source and target databases are synchronized. It must be supported by table statistics, validation results, transaction checks, and application-level reconciliation.

## 2. Prerequisites

Before starting:

- [ ] Final data synchronization checklist (`03_final_data_synchronization_checklist.md`) is completed.
- [ ] AWS DMS replication instance is available.
- [ ] Correct replication task and task ARN are identified.
- [ ] Source Oracle endpoint is healthy.
- [ ] Target endpoint is reachable.
- [ ] DMS task logs are accessible.
- [ ] CloudWatch monitoring is available.
- [ ] Application write-freeze approval is obtained.
- [ ] Source and target database access is available.
- [ ] Business owners have agreed on acceptable validation tolerances.

Record the migration details:

| Parameter | Value |
|---|---|
| AWS Region | `<aws-region>` |
| DMS Replication Task ID | `<replication-task-id>` |
| DMS Replication Task ARN | `<replication-task-arn>` |
| Source Database | `<oracle-source>` |
| Target Database | `<aws-target>` |
| Source Schema | `<source-schema>` |
| Target Schema | `<target-schema>` |
| Write Freeze Time | `<timestamp-with-timezone>` |
| Final Validation Time | `<timestamp-with-timezone>` |

## 3. Validate DMS Replication Task Status

Use the AWS Management Console:

1. Open AWS Database Migration Service.
2. Navigate to **Database migration tasks**.
3. Select the migration task.
4. Review task status.
5. Review task details and recent events.
6. Confirm that the task is not in a failed or unexpected stopped state.

Alternatively, use AWS CLI:

```bash
aws dms describe-replication-tasks \
  --filters Name=replication-task-id,Values=<replication-task-id> \
  --region <aws-region>
```

Review the following response fields:

- `Status`
- `ReplicationTaskArn`
- `ReplicationTaskIdentifier`
- `MigrationType`
- `StopReason`
- `LastFailureMessage`
- `ReplicationTaskStats`

**Acceptance criteria:**

- [ ] Correct replication task is identified.
- [ ] Task status is appropriate for the current migration phase.
- [ ] No unexplained task failure exists.
- [ ] No unexpected task stop or restart has occurred.
- [ ] Last failure message is empty or has been investigated and resolved.
- [ ] Task statistics have been reviewed.

Task status varies by migration phase. Do not assume that `running` alone means the migration is complete.

## 4. Validate Full-Load Completion

For tasks configured with full load and CDC:

- [ ] All expected tables have completed full load.
- [ ] No tables remain in an unexpected loading state.
- [ ] No tables are suspended or failed.
- [ ] Full-load errors have been investigated.
- [ ] Tables with warnings have been reviewed.
- [ ] DMS table statistics have been captured.

Use AWS CLI:

```bash
aws dms describe-table-statistics \
  --replication-task-arn <replication-task-arn> \
  --region <aws-region>
```

Review available table-level fields, including:

| Field | Purpose |
|---|---|
| `TableName` | Table being migrated |
| `TableState` | Current DMS table state |
| `FullLoadRows` | Rows loaded during full load |
| `FullLoadErrorRows` | Rows with full-load errors |
| `Inserts` | CDC insert operations |
| `Updates` | CDC update operations |
| `Deletes` | CDC delete operations |
| `LastUpdateTime` | Last reported table-statistics update |
| `ValidationState` | DMS validation state, when supported |
| `ValidationFailedRecords` | Failed validation records, when available |
| `ValidationPendingRecords` | Pending validation records, when available |
| `ValidationSuspendedRecords` | Suspended validation records, when available |

Field availability and values can vary by DMS version, task configuration, and endpoint type.

**Acceptance criteria:**

- [ ] Every expected table is accounted for.
- [ ] Full load is complete for all required tables.
- [ ] No unexplained full-load errors remain.
- [ ] Table-level exceptions have documented resolutions.
- [ ] Table statistics are saved as migration evidence.

## 5. Validate CDC Processing

Confirm that the task is continuing to capture and apply source changes.

Review:

- [ ] CDC processing is enabled for the task.
- [ ] CDC changes are being applied to the target.
- [ ] No unexplained CDC errors exist.
- [ ] No table is suspended unexpectedly.
- [ ] No source capture issue is reported.
- [ ] No target apply issue is reported.
- [ ] DMS logs show no unresolved replication errors.

Review CDC-related task events and logs through the AWS DMS Console and CloudWatch.

If the application write freeze has been approved and all source transactions have been addressed, verify that the target has caught up with the source.

**Important:** A running CDC task does not necessarily mean that all outstanding source changes have been applied.

## 6. Validate CDC Latency in CloudWatch

Open:

**AWS Console → CloudWatch → Metrics → AWS/DMS**

Locate the replication task and review the available CDC metrics.

Important metrics include:

| Metric | Description |
|---|---|
| `CDCLatencySource` | Delay associated with reading changes from the source |
| `CDCLatencyTarget` | Delay associated with applying changes to the target |

AWS CLI example for source latency:

```bash
aws cloudwatch get-metric-statistics \
  --namespace AWS/DMS \
  --metric-name CDCLatencySource \
  --dimensions Name=ReplicationTaskIdentifier,Value=<replication-task-id> \
  --start-time <start-time-utc> \
  --end-time <end-time-utc> \
  --period 60 \
  --statistics Average Maximum \
  --region <aws-region>
```

AWS CLI example for target latency:

```bash
aws cloudwatch get-metric-statistics \
  --namespace AWS/DMS \
  --metric-name CDCLatencyTarget \
  --dimensions Name=ReplicationTaskIdentifier,Value=<replication-task-id> \
  --start-time <start-time-utc> \
  --end-time <end-time-utc> \
  --period 60 \
  --statistics Average Maximum \
  --region <aws-region>
```

Replace all placeholders with valid values. Confirm the metric dimensions and availability in CloudWatch for the selected task before relying on the CLI output.

**Acceptance criteria:**

- [ ] Source latency has been reviewed.
- [ ] Target latency has been reviewed.
- [ ] Latency is within the approved cutover threshold.
- [ ] Latency remains stable over the agreed observation period.
- [ ] No unexplained latency spikes exist.
- [ ] Outstanding source transactions have been considered.

Do not define a universal zero-latency requirement. The acceptable threshold depends on the workload, task configuration, and cutover plan.

## 7. Validate DMS Data Validation Results

If DMS data validation is enabled and supported for the selected source and target endpoint combination, review its results.

Check:

- [ ] Validation is enabled where applicable.
- [ ] Validation has completed for required tables.
- [ ] Failed validation records have been investigated.
- [ ] Pending validation records have been reviewed.
- [ ] Suspended validation records have been investigated.
- [ ] Unsupported data types or objects have documented workarounds.
- [ ] Validation exceptions have business approval.

Use:

```bash
aws dms describe-table-statistics \
  --replication-task-arn <replication-task-arn> \
  --region <aws-region>
```

Review the available `ValidationState` and validation record counters.

Do not assume that DMS validation is available for every engine combination or data type. Confirm compatibility for the actual migration configuration.

## 8. Validate Source Database Readiness

Before the final cutover:

- [ ] Application writes are frozen or controlled.
- [ ] Long-running transactions have been reviewed.
- [ ] Uncommitted transactions have been addressed.
- [ ] Source database remains available.
- [ ] Archive logging and redo generation are healthy.
- [ ] No unresolved source-side replication errors exist.
- [ ] Final source-side checks are complete.

Refer to:

`02_source_database_pre_cutover_checks.sql`

Record the final source write-freeze timestamp and the agreed consistency point, such as an SCN where applicable to the migration design.

## 9. Validate Target Database Readiness

On the target database:

- [ ] Target database is available.
- [ ] Required schemas and objects exist.
- [ ] Required tables are present.
- [ ] Indexes and constraints are reviewed.
- [ ] Required users and privileges are configured.
- [ ] Target tablespaces or storage capacity are sufficient.
- [ ] No unexpected invalid objects remain.
- [ ] Application connectivity has been tested.
- [ ] Target-side data reconciliation is complete.

For heterogeneous migrations, use target-native SQL and data types when validating the target. Do not assume Oracle SQL or Oracle metadata views are available on PostgreSQL or another target engine.

Refer to the validation scripts in:

`06-post-migration-validation/`

## 10. Perform Final Data Reconciliation

Compare source and target data using an agreed consistent point.

Recommended checks:

| Validation | Source | Target | Result |
|---|---|---|---|
| Critical table row counts | `<count>` | `<count>` | `<pass/fail>` |
| Primary key counts | `<count>` | `<count>` | `<pass/fail>` |
| Required object counts | `<count>` | `<count>` | `<pass/fail>` |
| Business control totals | `<value>` | `<value>` | `<pass/fail>` |
| Recent transaction samples | `<result>` | `<result>` | `<pass/fail>` |
| Critical application records | `<result>` | `<result>` | `<pass/fail>` |

For high-value tables, consider:

- Primary-key-based comparisons.
- Business-critical aggregate totals.
- Date-range comparisons.
- Checksums or hashes using compatible data normalization.
- Sample record comparisons.
- Application-level functional validation.

**Important:** Row-count equality is not proof of full data equality. Differences in data types, timestamp precision, character encoding, null handling, and transformation rules must be considered.

## 11. Review DMS Logs and Exceptions

Review the DMS task logs and identify:

- Source connection errors.
- Target connection errors.
- Table mapping errors.
- Data conversion errors.
- Constraint violations.
- Duplicate-key errors.
- Truncation errors.
- LOB processing errors.
- CDC apply errors.
- Suspended tables.
- Validation discrepancies.

Maintain an exception register:

| Issue ID | Table | Description | Severity | Resolution | Owner | Status |
|---|---|---|---|---|---|---|
| `<id>` | `<table>` | `<issue>` | `<severity>` | `<resolution>` | `<owner>` | `<status>` |

No critical or unexplained data discrepancy should remain at approval time.

## 12. Final CDC Cutover Acceptance Checklist

### AWS DMS

- [ ] Correct replication task verified.
- [ ] Full-load processing completed.
- [ ] CDC processing reviewed.
- [ ] Table-level statistics captured.
- [ ] No unexplained failed or suspended tables.
- [ ] CDC source latency within approved threshold.
- [ ] CDC target latency within approved threshold.
- [ ] DMS logs reviewed.
- [ ] DMS validation results reviewed, where supported.

### Source and target databases

- [ ] Source write freeze confirmed.
- [ ] Source transactions reviewed.
- [ ] Target database healthy.
- [ ] Critical schema objects validated.
- [ ] Critical table counts reconciled.
- [ ] Business control totals reconciled.
- [ ] Critical application records validated.
- [ ] No unresolved critical data discrepancies.

### Production cutover

- [ ] Application owner approval received.
- [ ] DBA approval received.
- [ ] Cloud/infrastructure approval received.
- [ ] Business owner approval received.
- [ ] Cutover window confirmed.
- [ ] Rollback plan reviewed.
- [ ] Target connection details verified.
- [ ] Final go/no-go decision recorded.

## 13. Cutover Decision

**GO:** Proceed only when all mandatory checks pass, CDC has caught up to the approved consistency point, and required stakeholders approve.

**NO-GO:** Stop the cutover if any critical data discrepancy, unresolved replication error, unacceptable latency, or target-readiness issue remains.

If a no-go decision is made:

1. Keep application traffic on the source.
2. Preserve DMS task logs and CloudWatch evidence.
3. Investigate the failure.
4. Resolve the issue.
5. Repeat final CDC validation.
6. Obtain fresh approval before attempting cutover again.

## 14. Evidence to Retain

Save the following evidence with the migration change record:

- DMS task status output.
- DMS table statistics output.
- CloudWatch CDC latency screenshots or exports.
- DMS task logs and relevant events.
- Source write-freeze confirmation.
- Source and target reconciliation reports.
- Validation exception register.
- Final approval and go/no-go record.

## 15. Sign-Off

| Role | Name | Approval | Date |
|---|---|---|---|
| Oracle DBA | `<name>` | `<approved/pending>` | `<date>` |
| AWS DMS Engineer | `<name>` | `<approved/pending>` | `<date>` |
| Target DBA | `<name>` | `<approved/pending>` | `<date>` |
| Application Owner | `<name>` | `<approved/pending>` | `<date>` |
| Business Owner | `<name>` | `<approved/pending>` | `<date>` |
| Change Manager | `<name>` | `<approved/pending>` | `<date>` |

---

**Document Status:** Ready for migration-team customization and execution.

**Next Step:** Complete `05_application_cutover_checklist.md` before switching production application connectivity.
