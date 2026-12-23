# RetailX Architecture

## 1. Overview

RetailX has two cooperating but distinct data paths:

1. **Retail transaction warehouse path:** local source files → Python/Oracle ingestion and validation → Oracle dimensional warehouse → analytical SQL/reconciliation. A Python publishing script is provided to export Oracle sales facts as partitioned Parquet to S3.
2. **Customer activity event path:** customer activity JSONL in S3 → AWS Glue/PySpark → curated Parquet outputs → Glue Data Catalog/Crawler → Athena. Step Functions orchestrates Glue and Lambda output validation.

## 2. Logical architecture

```mermaid
flowchart LR
  subgraph Local["Local development environment"]
    SRC["CSV and JSONL files"]
    PROF["Python profiling"]
    ING["Python ingestion"]
    ORA[("Oracle raw / staging")]
    VAL["Validation and reject classification"]
    WH[("Oracle star schema")]
    SQL["Analytics, SCD2 proof, reconciliation"]
    PUB["Python / PyArrow Parquet publisher"]
    SRC --> PROF
    SRC --> ING --> ORA --> VAL --> WH
    WH --> SQL
    WH --> PUB
  end

  subgraph AWS["AWS customer activity path"]
    S3R[("S3 raw customer activity")]
    GLUE["AWS Glue PySpark ETL"]
    S3C[("S3 curated events and daily summary")]
    CAT["Glue Crawler / Data Catalog"]
    ATH["Athena"]
    SFN["Step Functions"]
    LAMBDA["Lambda output validation"]
    CW["CloudWatch Logs"]
    S3R --> GLUE --> S3C --> CAT --> ATH
    SFN --> GLUE
    SFN --> LAMBDA --> CW
  end
  PUB -. "sales Parquet publishing capability" .-> S3C
```

The dotted publishing arrow indicates a separate publishing capability, not evidence that the Oracle fact-sales Parquet output is the same dataset as the deployed customer-activity Glue output.

## 3. Oracle transaction path

1. Source batches are loaded into raw structures.
2. Python/PLSQL processing converts and validates typed values.
3. Rows are classified and rejected rows retain batch/line/reason/payload context.
4. Accepted sales records are loaded into `fact_sales` with dimension lookups.
5. Product dimension history uses SCD Type 2 effective date ranges.
6. Reconciliation compares source classification totals and staging/fact financial totals.

## 4. Customer activity AWS path

1. Raw JSONL activity data is stored in S3.
2. AWS Glue reads nested event attributes using Spark.
3. Event fields are normalized and flattened.
4. Valid events are de-duplicated by event identifier.
5. Daily activity is aggregated by activity date, customer, and event type.
6. Curated Parquet outputs are written to S3.
7. Glue Crawler discovers the output schema and registers tables.
8. Athena queries the catalogued tables.
9. Step Functions coordinates Glue execution and Lambda output checks.
10. Lambda execution logs are sent to CloudWatch.

## 5. Deployed workflow

```mermaid
stateDiagram-v2
  [*] --> RunGlueETL
  RunGlueETL --> ValidateOutputs: Glue succeeds
  RunGlueETL --> WorkflowFailed: Catch States.ALL
  ValidateOutputs --> [*]: Validation succeeds
  ValidateOutputs --> WorkflowFailed: Catch States.ALL
  WorkflowFailed --> [*]
```

The incident drill temporarily used a validation-only workflow to avoid launching another Glue run. Lambda was configured to raise a controlled test exception. The execution followed the Catch path to `WorkflowFailed`. After the drill, the test environment variable was removed and the normal Glue → Lambda workflow definition restored.

## 6. Deployed AWS resource inventory

| Resource type | Resource name |
|---|---|
| S3 bucket | `retailx-data-shubham-2026` |
| Glue ETL job | `retailx-customer-activity-etl` |
| Glue crawler | `retailx-customer-activity-crawler` |
| Glue database | `retailx_db` |
| Glue tables | `events`, `daily_summary` |
| Lambda function | `retailx-validate-output` |
| Step Functions state machine | `retailx-customer-activity-workflow` |
| CloudWatch log group | `/aws/lambda/retailx-validate-output` |

## 7. Region note

The Lambda ARN observed during implementation contained `ap-southeast-2`. Verify the region of the S3 bucket, Glue job, crawler, Athena workgroup, Step Functions state machine, and CloudWatch log group in the AWS console before recording a single region for all resources.
