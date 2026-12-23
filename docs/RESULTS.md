# RetailX Results and Verification

## 1. Source profiling

Profiling evidence is saved in `docs/profile.csv`. The data-quality report is `docs/data_quality.md`. Issue categories may overlap and must not be summed as if they were mutually exclusive.

## 2. End-to-end row reconciliation

Recorded output from `python src/reconcile.py`:

```text
ROW_COUNT 384160
ACCEPTED 382715
REJECTED 950
DUPLICATED 493
CONFLICTED 2
QUARANTINED 0
staging_net 2141334875.63
fact_net 2141334875.63
reconciliation OK
```

The row accounting equation holds:

`384160 = 382715 + 950 + 493 + 2 + 0`

A separate batch-level check reported:

```text
BATCHES: 38
BATCHES WITH UNEXPLAINED ROWS: 0
TOTAL UNEXPLAINED: 0
```

The recorded staging and fact net totals match exactly: `2,141,334,875.63`.

## 3. Warehouse and SCD Type 2

Recorded SCD2 verification:

- Current product versions: 1,200
- Historical product versions: 180
- Total version rows: 360
- Products with history: 180

A product proof showed sales before the effective date assigned to the historical product version and sales on/after the effective date assigned to the current version.

## 4. Analytical SQL

All 10 queries in `sql/07_analytics.sql` were executed successfully. The query set covered:

1. Revenue by city and month.
2. Top products per store using ranking.
3. Daily revenue trend and running total.
4. Customers above their city average.
5. Customers with more than five bills.
6. City/quarter subtotals using ROLLUP.
7. Category comparison using PIVOT.
8. Store-days without sales.
9. On-hand inventory and negative stock exceptions.
10. Second-highest revenue product.

## 5. Index verification

The index verification query returned:

```text
INDEX: [('IX_FACT_STORE_DATE', 'VALID')]
COLUMNS: [('STORE_SK', 1), ('DATE_KEY', 2), ('NET_AMOUNT', 3)]
```

The earlier execution plan showed an `INDEX RANGE SCAN` using `IX_FACT_STORE_DATE`.

This is evidence of index creation and use. Do not claim a measured speedup unless a controlled before/after benchmark is separately recorded.

## 6. Python tests

A prior recorded run reported 7 tests passed. Re-run before submission:

```powershell
python -m pytest -q
```

Capture the current test output as evidence.

## 7. AWS customer activity

Verified AWS outputs:

| Check | Result |
|---|---:|
| Glue job | Succeeded |
| Glue Crawler | Succeeded |
| Catalog tables | `events`, `daily_summary` |
| Athena `events` count | 20,000 |
| Athena `daily_summary` count | 19,854 |
| Lambda output validation | SUCCESS |
| Events Parquet files reported by Lambda | 8 |
| Daily summary Parquet files reported by Lambda | 1 |

These counts and file counts are from the recorded successful tests; rerun only if a fresh result is required.

## 8. Workflow and incident drill

- The normal Glue → Lambda Step Functions workflow completed successfully in an earlier execution.
- A controlled Lambda failure was enabled for the incident drill.
- The validation-only drill execution routed the Lambda error through Catch to `WorkflowFailed`.
- The failure was intentional and is not evidence of a failed production ETL run.
- The failure-test environment variable was removed afterward.
- The normal workflow definition was restored and saved.

## 9. Evidence to capture

See `SUBMISSION_CHECKLIST.md` for the complete screenshot checklist.
