# RetailX Enterprise Data Platform

An end-to-end retail data engineering solution combining Oracle-based transactional ingestion and warehousing, Python validation and reconciliation, PySpark processing, and AWS analytics/orchestration services.

> **Submission note:** This documentation distinguishes between components verified in the local project and components verified in the AWS account. Replace bracketed placeholders and add your own screenshots before submission. Never include `.env`, passwords, access keys, or other credentials.

## 1. Project overview

RetailX simulates a multi-store retail business operating across six Indian cities. The platform ingests imperfect retail source data, profiles and validates it, records accepted and rejected rows, loads a dimensional warehouse, supports analytical SQL, and processes customer activity events in AWS.

### Main capabilities

- Profile CSV and JSONL source data.
- Ingest source batches into Oracle raw/staging structures.
- Apply data-quality rules and classify rows as accepted, rejected, duplicated, conflicted, or quarantined.
- Reconcile source records and financial totals.
- Build a star-schema warehouse with product SCD Type 2 history.
- Run analytical SQL and verify an index-backed access path.
- Process nested customer activity JSONL using AWS Glue/PySpark.
- Store curated Parquet outputs in Amazon S3 and query catalogued data with Athena.
- Validate expected S3 outputs with Lambda and orchestrate processing/validation with Step Functions.
- Capture execution evidence in CloudWatch Logs.

## 2. Architecture

```mermaid
flowchart TD
    A[Retail CSV and JSONL source files] --> B[Python profiling]
    A --> C[Oracle raw and staging]
    C --> D[Validation and reject handling]
    D --> E[Oracle star schema]
    E --> F[Analytical SQL and reconciliation]
    E --> G[Python Parquet publishing code]
    A --> H[Amazon S3 raw data]
    H --> I[AWS Glue PySpark customer activity ETL]
    I --> J[Curated Parquet: events]
    I --> K[Curated Parquet: daily summary]
    J --> L[Glue Data Catalog / Crawler]
    K --> L
    L --> M[Amazon Athena]
    I --> N[Amazon S3 quarantine output]
    O[Step Functions workflow] --> I
    O --> P[Lambda output validation]
    P --> Q[CloudWatch Logs]
```

The Oracle sales warehouse and the AWS customer-activity processing path are related parts of the RetailX solution, but they are separate processing paths. Do not imply that the deployed customer-activity Glue job loads the Oracle sales fact table.

## 3. Technology stack

| Area | Technology |
|---|---|
| Relational database | Oracle AI Database Free, local Docker container |
| Programming and orchestration | Python 3.11 |
| Data manipulation and validation | Python, Pandas |
| Parquet generation | PyArrow |
| Automated tests | pytest |
| Distributed processing | AWS Glue / Apache Spark (PySpark) |
| Object storage | Amazon S3 |
| Catalog and discovery | AWS Glue Data Catalog and Crawler |
| SQL analytics on S3 | Amazon Athena |
| Workflow orchestration | AWS Step Functions |
| Serverless output validation | AWS Lambda |
| Logs | Amazon CloudWatch |

## 4. Repository layout

```text
retailx-data-platform/
├── aws/
│   ├── athena.sql
│   ├── flatten_events.py
│   ├── glue_customer_activity.py
│   ├── glue_policy.json
│   ├── state_machine.json
│   └── stepfunctions_policy.json
├── data/
│   └── raw/                  # Local source data; excluded from Git
├── docs/
│   ├── CHALLENGE.md
│   ├── DATA_DICTIONARY.md
│   ├── data_quality.md
│   ├── iam.md
│   ├── lineage.md
│   ├── profile.csv
│   └── reconciliation.csv
├── sql/
│   ├── 01_tables.sql
│   ├── 02_warehouse.sql
│   ├── 03_package.sql
│   ├── 07_analytics.sql
│   ├── 08_reconcile.sql
│   ├── 09_scd2_proof.sql
│   └── 10_tuning.sql
├── src/
│   ├── profile.py
│   ├── publish.py
│   ├── reconcile.py
│   ├── rules.py
│   ├── run_daily.py
│   ├── run_pipeline.py
│   └── validation_template.py
├── tests/
│   └── test_rules.py
├── .env.example
├── .gitignore
├── requirements.txt
└── README.md
```

Some SQL and AWS JSON files are starter/reference templates. In particular, `aws/state_machine.json` and `aws/athena.sql` contain older placeholder names (`retailx-flatten`, `retailx`, and `BUCKET`) and must not be treated as exact exports of the currently deployed AWS workflow/catalog without updating them.

## 5. Local setup

### Prerequisites

- Python 3.11
- Docker Desktop with Linux containers enabled
- Oracle Free container image
- Git (optional, for version control)

### Create and activate the virtual environment

```powershell
cd D:\retailx-data-platform
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

### Configure environment

Copy `.env.example` to `.env`, then set the Oracle connection values and S3 bucket/state machine values if using the corresponding publishing/orchestration scripts.

```powershell
Copy-Item .env.example .env
```

Do not commit `.env`. The repository `.gitignore` excludes it.

### Start Oracle (example)

Use a private password and do not paste it into source control or project documentation.

```powershell
docker run -d --name ora -p 1521:1521 `
  -e ORACLE_PASSWORD=<private_sys_password> `
  -e APP_USER=retailx `
  -e APP_USER_PASSWORD=<private_app_password> `
  gvenzl/oracle-free:23-slim-faststart
```

The project was tested against Oracle AI Database Free 23.26.4.0.0 in the local container. The application connection used the `FREEPDB1` service.

## 6. Local execution order

Run from the repository root with the virtual environment activated.

```powershell
python src/profile.py
python src/run_pipeline.py --init
python src/reconcile.py
python -m pytest -q
```

`--init` is for initial schema/setup according to the pipeline implementation. Do not repeatedly initialize an already populated database unless the script's behavior and data impact are understood.

Additional verified project scripts used during development:

```powershell
python check_reconciliation.py
python check_scd2.py
python scd2_proof.py
python run_analytics.py
python run_tuning.py
```

The tuning index `IX_FACT_STORE_DATE` was verified as `VALID`, with columns `STORE_SK`, `DATE_KEY`, and `NET_AMOUNT`. An execution plan showed an `INDEX RANGE SCAN` on that index. A controlled before/after benchmark was not established in the recorded evidence.

## 7. AWS implementation

The AWS customer-activity path was verified with the following resources:

- S3 bucket: `retailx-data-shubham-2026`
- Glue job: `retailx-customer-activity-etl`
- Glue crawler: `retailx-customer-activity-crawler`
- Glue database: `retailx_db`
- Glue Catalog tables: `events`, `daily_summary`
- Lambda: `retailx-validate-output`
- Step Functions state machine: `retailx-customer-activity-workflow`
- CloudWatch log group: `/aws/lambda/retailx-validate-output`

The Lambda checks for Parquet files under:
- `curated/customer_activity/events/`
- `curated/customer_activity/daily_summary/`

Athena verification recorded:
- `events`: 20,000 rows
- `daily_summary`: 19,854 rows

The Step Functions workflow was executed successfully before the incident drill. A separate controlled failure test confirmed that the Lambda error was caught and routed to the `WorkflowFailed` state. The Lambda failure-test environment variable was subsequently removed and the normal workflow definition restored. Do not describe the intentional incident-drill execution as a successful data-processing run.

The actual Lambda ARN showed AWS region `ap-southeast-2`. Confirm the region in the AWS console for each resource before documenting a region-wide deployment statement. The old `docs/iam.md` region value should not be assumed correct.

## 8. Verified results

### Whole-source reconciliation

| Measure | Verified result |
|---|---:|
| Total source rows across 38 batches/files | 384,160 |
| Accepted | 382,715 |
| Rejected | 950 |
| Exact duplicates | 493 |
| Conflicted | 2 |
| Quarantined | 0 |
| Unexplained rows across batches | 0 |
| Staging net amount | 2,141,334,875.63 |
| Fact net amount | 2,141,334,875.63 |

The classification totals reconcile:

`382,715 + 950 + 493 + 2 + 0 = 384,160`

The staging and fact net amounts match exactly at the recorded precision.

### Warehouse and analytics

- Star-schema dimension and fact tables were created.
- Product SCD Type 2 history was verified: 1,200 current product versions and 180 historical versions (360 total version rows).
- Historical and current product versions were checked against sales dates.
- All 10 analytical SQL queries in `sql/07_analytics.sql` were executed successfully.
- The index `IX_FACT_STORE_DATE` was confirmed valid and used by an observed execution plan.

### Automated tests

The recorded test run reported **7 tests passed**. Re-run `python -m pytest -q` before final submission and capture a fresh screenshot.

## 9. Data quality

The supplied `docs/data_quality.md` documents detected source defects, including duplicate sales rows, invalid timestamps, invalid quantities/prices/discounts, unknown products, blank customers, conflicting transaction IDs, product cost/list-price warnings, and inventory movement sign issues.

Do not add issue counts together to calculate a total because issue categories may overlap.

## 10. Security and cost controls

- Keep `.env` out of Git and out of screenshots.
- Use IAM roles for AWS services and least-privilege permissions where practical.
- Enable MFA on human AWS identities.
- Avoid root access keys.
- Check AWS Billing and Cost Explorer after running Glue, Athena, and other metered services.
- Keep S3 project data if the project will be resumed; S3 storage continues to incur charges.
- Disable unused schedules/triggers.
- Do not leave Glue jobs or crawlers running.
- Retain screenshots and evidence before deleting CloudWatch logs.
- Do not delete the S3 bucket or core AWS resources until the submission is complete and a backup has been made.

## 11. Team contributions

Complete this table with actual names and contributions. Do not leave invented or blank contribution claims in the submitted copy.

| Member | Contribution | Evidence |
|---|---|---|
| [Name] | [Actual contribution] | [Files / screenshots / implementation] |

## 12. Submission evidence

See [`docs/SUBMISSION_CHECKLIST.md`](docs/SUBMISSION_CHECKLIST.md) for the screenshot and demo checklist.

## 13. Known limitations / documentation notes

1. The local `aws/state_machine.json` is an older template and does not match the deployed state machine definition. Use the deployed AWS definition as the source of truth, then export/update the local JSON before claiming exact code parity.
2. `aws/athena.sql` contains a placeholder bucket and older database/table names. The deployed Athena database is `retailx_db`; the customer activity catalog tables are `events` and `daily_summary`.
3. `src/publish.py` publishes Oracle sales data to `curated/fact_sales/`; the verified AWS Glue customer-activity workflow writes to `curated/customer_activity/`. Keep these paths distinct in the architecture and demo.
4. The `src/run_daily.py` orchestration script expects `STATE_MACHINE_ARN` and an S3 event input path. Do not claim this local daily script was production-scheduled unless it was separately executed and verified.
5. Index validity and index usage are verified; measured before/after query latency improvement is not yet documented.
