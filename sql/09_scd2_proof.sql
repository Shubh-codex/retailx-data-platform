SELECT p.product_id, p.product_sk, p.category, p.list_price, p.eff_from, p.eff_to, p.is_current,
 COUNT(f.transaction_id) sales, MIN(f.txn_ts) first_sale, MAX(f.txn_ts) last_sale
FROM dim_product p LEFT JOIN fact_sales f ON f.product_sk=p.product_sk
WHERE p.product_id IN (SELECT product_id FROM dim_product GROUP BY product_id HAVING COUNT(*)>1)
GROUP BY p.product_id, p.product_sk, p.category, p.list_price, p.eff_from, p.eff_to, p.is_current
ORDER BY p.product_id, p.eff_from;
