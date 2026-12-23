CREATE TABLE etl_batch(batch_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 file_name VARCHAR2(200), file_hash VARCHAR2(64) UNIQUE, kind VARCHAR2(30),
 row_count NUMBER, status VARCHAR2(20), loaded_at TIMESTAMP DEFAULT SYSTIMESTAMP)
/
CREATE TABLE etl_log(logged_at TIMESTAMP DEFAULT SYSTIMESTAMP, file_name VARCHAR2(200),
 status VARCHAR2(20), message VARCHAR2(2000))
/
CREATE TABLE raw_row(batch_id NUMBER, line_no NUMBER, src_file VARCHAR2(200),
 c1 VARCHAR2(4000), c2 VARCHAR2(4000), c3 VARCHAR2(4000), c4 VARCHAR2(4000),
 c5 VARCHAR2(4000), c6 VARCHAR2(4000), c7 VARCHAR2(4000), c8 VARCHAR2(4000),
 c9 VARCHAR2(4000), c10 VARCHAR2(4000), c11 VARCHAR2(4000), c12 VARCHAR2(4000),
 payload VARCHAR2(4000), ingested_at TIMESTAMP DEFAULT SYSTIMESTAMP,
 PRIMARY KEY(batch_id,line_no))
/
CREATE OR REPLACE TRIGGER raw_row_immutable BEFORE UPDATE OR DELETE ON raw_row
BEGIN RAISE_APPLICATION_ERROR(-20001,'raw data is immutable'); END;
/
CREATE TABLE rej_row(batch_id NUMBER, line_no NUMBER, category VARCHAR2(20),
 reasons VARCHAR2(400), payload VARCHAR2(4000), PRIMARY KEY(batch_id,line_no))
/
CREATE GLOBAL TEMPORARY TABLE wk_sales(line_no NUMBER, payload VARCHAR2(4000),
 transaction_id VARCHAR2(4000), txn_ts DATE, store_id VARCHAR2(4000),
 customer_id VARCHAR2(4000), product_id VARCHAR2(4000), quantity NUMBER,
 unit_price NUMBER, discount_pct NUMBER, payment_method VARCHAR2(4000),
 channel VARCHAR2(4000), gross_amount NUMBER, net_amount NUMBER,
 reasons VARCHAR2(400), category VARCHAR2(20)) ON COMMIT DELETE ROWS
/
CREATE TABLE stg_sales(batch_id NUMBER, line_no NUMBER, payload VARCHAR2(4000),
 transaction_id VARCHAR2(30) PRIMARY KEY, txn_ts DATE, store_id VARCHAR2(10),
 customer_id VARCHAR2(10), product_id VARCHAR2(10), quantity NUMBER(9),
 unit_price NUMBER(12,2), discount_pct NUMBER(5,4), payment_method VARCHAR2(20),
 channel VARCHAR2(20), gross_amount NUMBER(14,2), net_amount NUMBER(14,2))
/
CREATE TABLE stg_store(batch_id NUMBER, line_no NUMBER, store_id VARCHAR2(10),
 store_name VARCHAR2(100), city VARCHAR2(50), region VARCHAR2(50), open_date DATE)
/
CREATE TABLE stg_supplier(batch_id NUMBER, line_no NUMBER, supplier_id VARCHAR2(10),
 supplier_name VARCHAR2(100), supplier_city VARCHAR2(50), risk_tier VARCHAR2(10))
/
CREATE TABLE stg_customer(batch_id NUMBER, line_no NUMBER, customer_id VARCHAR2(10),
 customer_name VARCHAR2(100), city VARCHAR2(50), segment VARCHAR2(50),
 signup_date DATE, email VARCHAR2(200))
/
CREATE TABLE stg_product(batch_id NUMBER, line_no NUMBER, product_id VARCHAR2(10),
 product_name VARCHAR2(100), category VARCHAR2(50), unit_cost NUMBER(12,2),
 list_price NUMBER(12,2), supplier_id VARCHAR2(10), effective_from DATE)
/
CREATE TABLE stg_inventory(batch_id NUMBER, line_no NUMBER, movement_id VARCHAR2(20),
 movement_ts DATE, store_id VARCHAR2(10), product_id VARCHAR2(10),
 movement_type VARCHAR2(20), quantity_delta NUMBER(9), reference_id VARCHAR2(30))
/
CREATE TABLE stg_event(batch_id NUMBER, line_no NUMBER, event_id VARCHAR2(20),
 event_ts DATE, customer_id VARCHAR2(10), event_type VARCHAR2(30))
/
