EXPLAIN PLAN FOR SELECT SUM(net_amount) FROM fact_sales WHERE store_sk=1 AND date_key=20261015;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);
CREATE INDEX ix_fact_store_date ON fact_sales(store_sk, date_key, net_amount);
EXPLAIN PLAN FOR SELECT SUM(net_amount) FROM fact_sales WHERE store_sk=1 AND date_key=20261015;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);
