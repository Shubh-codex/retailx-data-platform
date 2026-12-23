# RetailX data platform

CSV/JSONL -> Oracle raw -> typed staging and rejects -> star schema -> Parquet on S3 -> Glue -> Athena.

Grain: one row in fact_sales is one accepted sales transaction.

## Setup
1. Python 3.11: `py -3.11 -m venv .venv`, activate, `pip install -r requirements.txt`
2. Copy .env.example to .env and fill it in. Put the source files in data/raw.
3. Oracle: `docker run -d --name ora -p 1521:1521 -e ORACLE_PASSWORD=<sys> -e APP_USER=retailx -e APP_USER_PASSWORD=<ORA_PWD> gvenzl/oracle-free:23-slim-faststart`

## Run order (from the repo root)
1. `python src/profile.py`
2. `python src/run_pipeline.py --init` (first run), then `python src/run_pipeline.py` to prove reruns skip
3. `python src/reconcile.py`
4. `python -m pytest -q`
5. sql/07_analytics.sql, 09_scd2_proof.sql, 10_tuning.sql in an Oracle client
6. AWS: create the bucket, `python src/publish.py`, aws/athena.sql, Glue job, state machine
7. `python src/run_daily.py` (needs STATE_MACHINE_ARN)

## Reconciliation
source = accepted + rejected + duplicate + conflict + quarantined. Each row gets one class, checked in this order:
duplicate, rejected, conflict, accepted. Expected for sales: 300,500 = 299,055 + 950 + 493 + 2.

## Assumptions
Blank customers map to -1. Duplicates of rejected rows count as duplicates. Conflicting IDs are quarantined.
quantity_delta is a signed change. Customers are SCD Type 1. Product history uses half-open date ranges.
Oracle runs locally and publishes curated data to S3.

## Team contributions and trade-offs
| Member | Contribution | Trade-off |
|---|---|---|
| | | |
