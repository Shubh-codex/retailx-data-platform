# Keys, Grain and Lineage

## Data grain

- `fact_sales`: one accepted sales transaction row (one product per `transaction_id` in the challenge model).
- Customer activity `events`: one curated row per accepted unique `event_id`.
- `daily_summary`: one row per activity date, customer, and event type.

## Source-to-target lineage

| Source | Business key | Raw / landing | Staging / processing | Target |
|---|---|---|---|---|
| `sales_*.csv` | `transaction_id` | raw row | `stg_sales` | `fact_sales` |
| `stores.csv` | `store_id` | raw row | `stg_store` | `dim_store` |
| `customers.csv` | `customer_id` | raw row | `stg_customer` | `dim_customer` |
| `products.csv`, `products_update_*.csv` | `product_id` | raw row | `stg_product` | `dim_product` (SCD Type 2) |
| `suppliers.csv` | `supplier_id` | raw row | `stg_supplier` | staging/reference data |
| `inventory_movements.csv` | `movement_id` | raw row | `stg_inventory` | `fact_inventory` |
| `customer_activity.jsonl` | `event_id` | S3 raw JSONL | Glue/PySpark flatten, validate, deduplicate | S3 curated events and daily summary Parquet |

Rejected source rows are recorded in `rej_row` with batch, line, category, reason, and original payload context as implemented by the Oracle pipeline.

## SCD Type 2

Product dimension versions use effective date ranges. The recorded proof showed the previous version ending at the effective date and the new current version beginning at that date. Sales before and after the effective date were associated with the corresponding product version.

## Separate output paths

The local `src/publish.py` script publishes Oracle sales data under `curated/fact_sales/`. The deployed customer-activity Glue job writes under `curated/customer_activity/`. These are separate datasets and should be described separately.
