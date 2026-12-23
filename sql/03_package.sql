CREATE OR REPLACE PACKAGE etl AS
  PROCEDURE sales(p NUMBER);
  PROCEDURE master(p NUMBER, k VARCHAR2);
END;
/
CREATE OR REPLACE PACKAGE BODY etl AS
PROCEDURE sales(p NUMBER) IS
BEGIN
  DELETE FROM wk_sales;
  INSERT INTO wk_sales
  SELECT line_no, payload, c1,
    TO_DATE(c2 DEFAULT NULL ON CONVERSION ERROR,'YYYY-MM-DD HH24:MI:SS'), c3, c4, c5,
    TO_NUMBER(c6 DEFAULT NULL ON CONVERSION ERROR), TO_NUMBER(c7 DEFAULT NULL ON CONVERSION ERROR),
    TO_NUMBER(c8 DEFAULT NULL ON CONVERSION ERROR), c9, c10,
    TO_NUMBER(c11 DEFAULT NULL ON CONVERSION ERROR), TO_NUMBER(c12 DEFAULT NULL ON CONVERSION ERROR),
    NULL, NULL
  FROM raw_row r WHERE batch_id=p
    AND NOT EXISTS(SELECT 1 FROM rej_row j WHERE j.batch_id=p AND j.line_no=r.line_no);

  UPDATE wk_sales w SET reasons = RTRIM(
    CASE WHEN transaction_id IS NULL OR LENGTH(transaction_id)>30 THEN 'BAD_TXN_ID,' END ||
    CASE WHEN txn_ts IS NULL THEN 'BAD_TS,' END ||
    CASE WHEN quantity IS NULL OR quantity<=0 OR quantity<>TRUNC(quantity) THEN 'BAD_QTY,' END ||
    CASE WHEN unit_price IS NULL OR unit_price<0 THEN 'BAD_PRICE,' END ||
    CASE WHEN discount_pct IS NULL OR discount_pct NOT BETWEEN 0 AND 1 THEN 'BAD_DISCOUNT,' END ||
    CASE WHEN payment_method IS NULL OR payment_method NOT IN('UPI','Card','Cash','NetBanking') THEN 'BAD_PAYMENT,' END ||
    CASE WHEN channel IS NULL OR channel NOT IN('Store','Web','Mobile') THEN 'BAD_CHANNEL,' END ||
    CASE WHEN NOT EXISTS(SELECT 1 FROM dim_store s WHERE s.store_id=w.store_id AND s.store_sk>0) THEN 'UNKNOWN_STORE,' END ||
    CASE WHEN NOT EXISTS(SELECT 1 FROM dim_product d WHERE d.product_id=w.product_id AND d.product_sk>0) THEN 'UNKNOWN_PRODUCT,' END ||
    CASE WHEN gross_amount IS NULL OR ABS(quantity*unit_price-gross_amount)>0.01 THEN 'BAD_GROSS,' END ||
    CASE WHEN net_amount IS NULL OR ABS(gross_amount*(1-discount_pct)-net_amount)>0.01 THEN 'BAD_NET,' END, ',');

  UPDATE wk_sales SET category='DUPLICATE' WHERE line_no IN(
    SELECT line_no FROM (SELECT line_no, ROW_NUMBER() OVER(PARTITION BY payload ORDER BY line_no) n
    FROM wk_sales) WHERE n>1);
  UPDATE wk_sales w SET category='DUPLICATE' WHERE category IS NULL AND EXISTS(
    SELECT 1 FROM stg_sales s WHERE s.transaction_id=w.transaction_id AND s.payload=w.payload);
  UPDATE wk_sales SET category='REJECTED' WHERE category IS NULL AND reasons IS NOT NULL;
  UPDATE wk_sales w SET category='CONFLICT' WHERE category IS NULL AND (
    EXISTS(SELECT 1 FROM stg_sales s WHERE s.transaction_id=w.transaction_id)
    OR w.transaction_id IN(SELECT transaction_id FROM wk_sales WHERE category IS NULL
       GROUP BY transaction_id HAVING COUNT(*)>1));

  INSERT INTO rej_row SELECT p, line_no, category,
    CASE category WHEN 'DUPLICATE' THEN 'EXACT_DUPLICATE' WHEN 'CONFLICT' THEN 'ID_CONFLICT'
    ELSE reasons END, payload FROM wk_sales WHERE category IS NOT NULL;
  INSERT INTO stg_sales SELECT p, line_no, payload, transaction_id, txn_ts, store_id, customer_id,
    product_id, quantity, unit_price, discount_pct, payment_method, channel, gross_amount, net_amount
  FROM wk_sales WHERE category IS NULL;

  INSERT INTO fact_sales
  SELECT s.transaction_id, TO_NUMBER(TO_CHAR(s.txn_ts,'YYYYMMDD')), st.store_sk,
    NVL(c.customer_sk,-1), d.product_sk, t.tender_sk, s.txn_ts, s.quantity, s.unit_price,
    s.discount_pct, s.gross_amount, s.net_amount, s.batch_id
  FROM stg_sales s
  JOIN dim_store st ON st.store_id=s.store_id
  JOIN dim_product d ON d.product_id=s.product_id AND s.txn_ts>=d.eff_from AND s.txn_ts<d.eff_to
  JOIN dim_tender t ON t.channel=s.channel AND t.payment_method=s.payment_method
  LEFT JOIN dim_customer c ON c.customer_id=s.customer_id
  WHERE s.batch_id=p;
END;

PROCEDURE master(p NUMBER, k VARCHAR2) IS
BEGIN
  INSERT INTO rej_row
  SELECT p, line_no, CASE WHEN n>1 THEN 'DUPLICATE' ELSE 'REJECTED' END,
    CASE WHEN n>1 THEN 'DUPLICATE_KEY' ELSE 'INVALID_VALUE' END, payload
  FROM (SELECT r.*, ROW_NUMBER() OVER(PARTITION BY c1 ORDER BY line_no) n
        FROM raw_row r WHERE batch_id=p) r
  WHERE NOT EXISTS(SELECT 1 FROM rej_row j WHERE j.batch_id=p AND j.line_no=r.line_no) AND (n>1 OR c1 IS NULL
   OR (k='store' AND TO_DATE(c5 DEFAULT NULL ON CONVERSION ERROR,'YYYY-MM-DD') IS NULL)
   OR (k='customer' AND TO_DATE(c5 DEFAULT NULL ON CONVERSION ERROR,'YYYY-MM-DD') IS NULL)
   OR (k IN('product','product_update') AND (
        NVL(TO_NUMBER(c4 DEFAULT NULL ON CONVERSION ERROR),-1)<0
     OR NVL(TO_NUMBER(c5 DEFAULT NULL ON CONVERSION ERROR),-1)<0))
   OR (k='product_update' AND TO_DATE(c7 DEFAULT NULL ON CONVERSION ERROR,'YYYY-MM-DD') IS NULL)
   OR (k='event' AND TO_DATE(c2 DEFAULT NULL ON CONVERSION ERROR,'YYYY-MM-DD HH24:MI:SS') IS NULL)
   OR (k='inventory' AND (TO_DATE(c2 DEFAULT NULL ON CONVERSION ERROR,'YYYY-MM-DD') IS NULL
     OR TO_NUMBER(c6 DEFAULT NULL ON CONVERSION ERROR) IS NULL
     OR c5 IS NULL OR c5 NOT IN('SALE','RECEIPT','RETURN','ADJUSTMENT')
     OR NOT EXISTS(SELECT 1 FROM dim_store s WHERE s.store_id=r.c3)
     OR NOT EXISTS(SELECT 1 FROM dim_product d WHERE d.product_id=r.c4))));

  IF k='store' THEN
    INSERT INTO stg_store SELECT p,line_no,c1,c2,c3,c4,TO_DATE(c5,'YYYY-MM-DD') FROM raw_row r
    WHERE batch_id=p AND line_no NOT IN(SELECT line_no FROM rej_row WHERE batch_id=p);
    MERGE INTO dim_store d USING (SELECT * FROM stg_store WHERE batch_id=p) s ON(d.store_id=s.store_id)
    WHEN NOT MATCHED THEN INSERT(store_id,store_name,city,region)
    VALUES(s.store_id,s.store_name,s.city,s.region);
  ELSIF k='supplier' THEN
    INSERT INTO stg_supplier SELECT p,line_no,c1,c2,c3,c4 FROM raw_row
    WHERE batch_id=p AND line_no NOT IN(SELECT line_no FROM rej_row WHERE batch_id=p);
  ELSIF k='customer' THEN
    INSERT INTO stg_customer SELECT p,line_no,c1,c2,c3,c4,TO_DATE(c5,'YYYY-MM-DD'),c6 FROM raw_row
    WHERE batch_id=p AND line_no NOT IN(SELECT line_no FROM rej_row WHERE batch_id=p);
    MERGE INTO dim_customer d USING (SELECT * FROM stg_customer WHERE batch_id=p) s
    ON(d.customer_id=s.customer_id)
    WHEN MATCHED THEN UPDATE SET d.customer_name=s.customer_name, d.city=s.city, d.segment=s.segment
    WHEN NOT MATCHED THEN INSERT(customer_id,customer_name,city,segment)
    VALUES(s.customer_id,s.customer_name,s.city,s.segment);
  ELSIF k='product' THEN
    INSERT INTO stg_product SELECT p,line_no,c1,c2,c3,TO_NUMBER(c4),TO_NUMBER(c5),c6,NULL FROM raw_row
    WHERE batch_id=p AND line_no NOT IN(SELECT line_no FROM rej_row WHERE batch_id=p);
    INSERT INTO dim_product(product_id,product_name,category,unit_cost,list_price,supplier_id,
      eff_from,eff_to,is_current)
    SELECT product_id,product_name,category,unit_cost,list_price,supplier_id,
      DATE '1900-01-01',DATE '9999-12-31','Y' FROM stg_product s WHERE batch_id=p
      AND NOT EXISTS(SELECT 1 FROM dim_product d WHERE d.product_id=s.product_id);
  ELSIF k='product_update' THEN
    INSERT INTO stg_product SELECT p,line_no,c1,c2,c3,TO_NUMBER(c4),TO_NUMBER(c5),c6,
      TO_DATE(c7,'YYYY-MM-DD') FROM raw_row
    WHERE batch_id=p AND line_no NOT IN(SELECT line_no FROM rej_row WHERE batch_id=p);
    UPDATE dim_product d SET is_current='N', eff_to=(SELECT s.effective_from FROM stg_product s
      WHERE s.batch_id=p AND s.product_id=d.product_id)
    WHERE is_current='Y' AND EXISTS(SELECT 1 FROM stg_product s WHERE s.batch_id=p
      AND s.product_id=d.product_id AND s.effective_from>d.eff_from
      AND (s.product_name<>d.product_name OR s.category<>d.category OR s.unit_cost<>d.unit_cost
        OR s.list_price<>d.list_price OR s.supplier_id<>d.supplier_id));
    INSERT INTO dim_product(product_id,product_name,category,unit_cost,list_price,supplier_id,
      eff_from,eff_to,is_current)
    SELECT product_id,product_name,category,unit_cost,list_price,supplier_id,
      effective_from,DATE '9999-12-31','Y' FROM stg_product s WHERE batch_id=p
      AND NOT EXISTS(SELECT 1 FROM dim_product d WHERE d.product_id=s.product_id AND d.is_current='Y');
  ELSIF k='inventory' THEN
    INSERT INTO stg_inventory SELECT p,line_no,c1,TO_DATE(c2,'YYYY-MM-DD'),c3,c4,c5,TO_NUMBER(c6),c7
    FROM raw_row WHERE batch_id=p AND line_no NOT IN(SELECT line_no FROM rej_row WHERE batch_id=p);
    MERGE INTO fact_inventory f USING (SELECT * FROM stg_inventory WHERE batch_id=p) s
    ON(f.movement_id=s.movement_id)
    WHEN NOT MATCHED THEN INSERT VALUES(s.movement_id,s.movement_ts,s.store_id,s.product_id,
      s.movement_type,s.quantity_delta);
  ELSIF k='event' THEN
    INSERT INTO stg_event SELECT p,line_no,c1,TO_DATE(c2,'YYYY-MM-DD HH24:MI:SS'),c3,c4 FROM raw_row
    WHERE batch_id=p AND line_no NOT IN(SELECT line_no FROM rej_row WHERE batch_id=p);
  END IF;
END;
END;
/
