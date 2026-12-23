WITH acc AS (
 SELECT batch_id FROM stg_sales UNION ALL SELECT batch_id FROM stg_store
 UNION ALL SELECT batch_id FROM stg_supplier UNION ALL SELECT batch_id FROM stg_customer
 UNION ALL SELECT batch_id FROM stg_product UNION ALL SELECT batch_id FROM stg_inventory
 UNION ALL SELECT batch_id FROM stg_event),
a AS (SELECT batch_id, COUNT(*) accepted FROM acc GROUP BY batch_id),
r AS (SELECT batch_id, COUNT(CASE category WHEN 'REJECTED' THEN 1 END) rejected,
  COUNT(CASE category WHEN 'DUPLICATE' THEN 1 END) duplicated,
  COUNT(CASE category WHEN 'CONFLICT' THEN 1 END) conflicted,
  COUNT(CASE category WHEN 'QUARANTINED' THEN 1 END) quarantined FROM rej_row GROUP BY batch_id)
SELECT b.file_name, b.row_count, NVL(accepted,0) accepted, NVL(rejected,0) rejected,
 NVL(duplicated,0) duplicated, NVL(conflicted,0) conflicted, NVL(quarantined,0) quarantined,
 b.row_count-NVL(accepted,0)-NVL(rejected,0)-NVL(duplicated,0)-NVL(conflicted,0)-NVL(quarantined,0) unexplained
FROM etl_batch b LEFT JOIN a ON a.batch_id=b.batch_id LEFT JOIN r ON r.batch_id=b.batch_id
ORDER BY b.batch_id;

SELECT (SELECT SUM(net_amount) FROM stg_sales) staging_net,
       (SELECT SUM(net_amount) FROM fact_sales) fact_net FROM dual;
