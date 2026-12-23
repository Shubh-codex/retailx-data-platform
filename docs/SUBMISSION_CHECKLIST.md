# Final Submission and Demo Checklist

## A. Before submission

- [ ] Replace `[Name]` placeholders with actual team/member information.
- [ ] Confirm AWS resource regions from the AWS console.
- [ ] Update the local stale `aws/state_machine.json` using the actual deployed Step Functions definition, or clearly label it as an older template.
- [ ] Update or label `aws/athena.sql`; it currently contains `BUCKET` and older `retailx` / `fact_sales` definitions.
- [ ] Export/copy the actual deployed Glue script into the repository if code parity is required.
- [ ] Re-run `python -m pytest -q` and capture the current output.
- [ ] Ensure `.env`, credentials, access keys, and raw data are excluded from the submission.
- [ ] Check `git status` and confirm no secret or large raw-data files are staged.
- [ ] Add final screenshots to a dedicated evidence folder (for example `docs/evidence/`).
- [ ] Confirm the final README links to the architecture, implementation, results, and incident-drill documents.

## B. Screenshots to capture

### Local / Oracle

- [ ] Project folder structure.
- [ ] Data profiling output or `docs/profile.csv`.
- [ ] Successful Oracle pipeline run.
- [ ] Reconciliation output showing 384,160 total rows and zero unexplained rows.
- [ ] Staging and fact net amount equality.
- [ ] Warehouse dimension and fact tables.
- [ ] SCD Type 2 proof showing historical/current product versions.
- [ ] Successful execution of the 10 analytics queries.
- [ ] Index verification showing `IX_FACT_STORE_DATE` is VALID.
- [ ] Execution plan showing `INDEX RANGE SCAN`.
- [ ] Fresh pytest result showing all tests passed.

### AWS

- [ ] S3 raw and curated customer activity prefixes.
- [ ] Successful Glue ETL job run.
- [ ] Glue Crawler successful run and catalog tables.
- [ ] Athena `events` count result: 20,000.
- [ ] Athena `daily_summary` count result: 19,854.
- [ ] Lambda successful output validation response.
- [ ] Step Functions successful normal execution graph.
- [ ] Step Functions incident drill graph showing the Catch path to `WorkflowFailed`.
- [ ] CloudWatch log evidence, if retained.

Before deleting CloudWatch logs, save the screenshots or export any logs required for the submission.

## C. Suggested demo sequence

1. Introduce the RetailX business problem and source datasets.
2. Show profiling and data-quality issues.
3. Explain Oracle ingestion, staging, reject handling, and reconciliation.
4. Demonstrate the row accounting equation and financial reconciliation.
5. Explain the star schema and product SCD Type 2.
6. Run or show the analytical SQL results.
7. Show the valid index and execution plan.
8. Explain the S3 → Glue/PySpark → Parquet → Glue Catalog → Athena path.
9. Show Lambda output validation and the normal Step Functions workflow.
10. Explain the controlled WP7 incident drill and recovery.
11. Close with limitations, cost controls, and future improvements.

## D. Final security and cleanup

- [ ] `.env` is not committed.
- [ ] `.env.example` contains no secrets.
- [ ] AWS IAM policies and roles are documented accurately.
- [ ] No scheduled Glue trigger or EventBridge rule is unintentionally active.
- [ ] No Glue job or crawler is currently running.
- [ ] S3 data is retained until submission evidence is backed up.
- [ ] Billing dashboard has been reviewed.

## E. Known items to disclose honestly

- The local `aws/state_machine.json` is an older template and differs from the deployed state machine.
- The local `aws/athena.sql` has placeholder bucket/database/table names and differs from the verified customer activity catalog.
- The deployed AWS customer activity path is distinct from the Oracle fact-sales Parquet publishing capability.
- Index validity and use were verified, but a measured before/after query latency improvement is not recorded.
- The WP7 failure was a controlled simulation, not a real production outage.
