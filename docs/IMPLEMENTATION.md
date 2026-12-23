# RetailX Implementation Notes

## 1. Local Python components

| File | Responsibility |
|---|---|
| `src/profile.py` | Profile source datasets and produce profiling evidence |
| `src/rules.py` | Reusable row validation rules |
| `src/run_pipeline.py` | Oracle pipeline initialization and batch ingestion |
| `src/reconcile.py` | Reconcile classifications and financial totals |
| `src/publish.py` | Upload raw files and publish Oracle sales facts as Parquet to S3 |
| `src/run_daily.py` | Run ingestion, reconciliation, publishing, then start Step Functions |
| `tests/test_rules.py` | Automated tests for validation behavior |

The project was run with Python 3.11.9 in a virtual environment.

## 2. Oracle database

The local Oracle container used Oracle AI Database Free 23.26.4.0.0 and the `FREEPDB1` pluggable database service.

SQL scripts:

| Script | Purpose |
|---|---|
| `sql/01_tables.sql` | Raw/staging and supporting database objects |
| `sql/02_warehouse.sql` | Warehouse dimensions and fact tables |
| `sql/03_package.sql` | ETL package and processing procedures |
| `sql/07_analytics.sql` | Analytical query set |
| `sql/08_reconcile.sql` | SQL reconciliation checks |
| `sql/09_scd2_proof.sql` | Product history proof queries |
| `sql/10_tuning.sql` | Execution plan and index tuning exercise |

Warehouse objects verified included `DIM_DATE`, `DIM_STORE`, `DIM_CUSTOMER`, `DIM_PRODUCT`, `DIM_TENDER`, `FACT_INVENTORY`, and `FACT_SALES`.

Product dimension history used SCD Type 2 effective date boundaries. The recorded proof showed 1,200 current product versions and 180 historical versions.

## 3. Data quality and reconciliation

The pipeline classifies source rows into mutually exclusive outcome categories. The recorded full-source reconciliation was:

| Classification | Rows |
|---|---:|
| Accepted | 382,715 |
| Rejected | 950 |
| Duplicated | 493 |
| Conflicted | 2 |
| Quarantined | 0 |
| **Total** | **384,160** |

No unexplained rows were found across 38 batches. Staging and fact net amounts both reconciled to `2141334875.63`.

The classification order and exact business rules are implemented in the pipeline code. Refer to `docs/data_quality.md`, `docs/reconciliation.csv`, and `docs/profile.csv`.

## 4. PySpark customer activity processing

The checked-in reference script `aws/glue_customer_activity.py` uses AWS Glue libraries and PySpark to:

- Read nested JSONL input.
- Flatten event, device, and context attributes.
- Normalize event type and missing campaign values.
- Separate valid and invalid events.
- De-duplicate valid records by `event_id`.
- Aggregate daily activity by date, customer, and event type.
- Write Parquet output for events, daily summary, and quarantine.

The deployed AWS job was named `retailx-customer-activity-etl`. Its output paths were verified under:

- `curated/customer_activity/events/`
- `curated/customer_activity/daily_summary/`

The deployed job's actual script should be exported or copied from the AWS Glue console into the repository before claiming that the checked-in reference script is byte-for-byte identical to the deployed version.

## 5. Glue Catalog and Athena

Glue Crawler `retailx-customer-activity-crawler` successfully catalogued two tables in database `retailx_db`:

- `events`
- `daily_summary`

Athena verification returned 20,000 rows in `events` and 19,854 rows in `daily_summary`.

Note: `aws/athena.sql` is an older template containing `retailx` and `fact_sales` definitions with a placeholder `BUCKET`. It is not the exact SQL used to verify the deployed `retailx_db` customer activity tables. Update or label that template before including it as deployed SQL evidence.

## 6. Lambda validation

Lambda function `retailx-validate-output` checks the expected Parquet output prefixes in the S3 bucket. It reports PASS for each output prefix when Parquet files exist and raises an exception if an expected output is missing.

A successful Lambda test returned SUCCESS and reported Parquet files for both `events` and `daily_summary`.

## 7. Step Functions

The deployed state machine is `retailx-customer-activity-workflow`. Its normal workflow:

1. Runs Glue job `retailx-customer-activity-etl` using the synchronous Glue integration.
2. Invokes Lambda `retailx-validate-output`.
3. Uses Catch handlers to route task failures to `WorkflowFailed`.

The local `aws/state_machine.json` is an older, mismatched template and should not be used as the deployed workflow definition. Export the actual deployed definition from AWS and replace or rename the stale template before submission.

## 8. Performance tuning

The index `IX_FACT_STORE_DATE` was confirmed `VALID` with columns:

1. `STORE_SK`
2. `DATE_KEY`
3. `NET_AMOUNT`

An execution plan showed an `INDEX RANGE SCAN` on `IX_FACT_STORE_DATE`. This confirms index validity and observed index use. A controlled before/after latency benchmark is not included in the available evidence.
