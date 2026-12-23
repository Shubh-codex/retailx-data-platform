-- Replace BUCKET. Run one statement at a time.
CREATE DATABASE retailx;
CREATE EXTERNAL TABLE retailx.fact_sales(transaction_id string, store_id string, city string,
 product_id string, category string, quantity int, net_amount decimal(14,2))
PARTITIONED BY (sale_date string) STORED AS PARQUET LOCATION 's3://BUCKET/curated/fact_sales/';
MSCK REPAIR TABLE retailx.fact_sales;
CREATE EXTERNAL TABLE retailx.events(event_id string, event_ts timestamp, customer_id string,
 event_type string, device_type string, device_os string, campaign string, source string)
PARTITIONED BY (event_date string) STORED AS PARQUET LOCATION 's3://BUCKET/curated/events/';
MSCK REPAIR TABLE retailx.events;
SELECT city, SUM(net_amount) revenue FROM retailx.fact_sales GROUP BY city ORDER BY revenue DESC;
