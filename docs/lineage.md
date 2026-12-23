# Keys, grain and lineage

Grain: one row in fact_sales is one accepted sales transaction (one product per transaction_id).
Event grain: one row per event_id.

| Source | Business key | Raw | Staging | Target |
|---|---|---|---|---|
| sales_*.csv | transaction_id | raw_row | stg_sales | fact_sales |
| stores.csv | store_id | raw_row | stg_store | dim_store |
| customers.csv | customer_id | raw_row | stg_customer | dim_customer |
| products.csv, products_update_*.csv | product_id | raw_row | stg_product | dim_product (SCD2) |
| suppliers.csv | supplier_id | raw_row | stg_supplier | staging only |
| inventory_movements.csv | movement_id | raw_row | stg_inventory | fact_inventory |
| customer_activity.jsonl | event_id | raw_row | stg_event | S3 curated/events (Glue reads the raw file) |

Failed rows from any source go to rej_row with batch_id, line_no, category, reason and original payload.
