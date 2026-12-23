-- 1 Revenue by city and month
SELECT s.city, d.mon, SUM(f.net_amount) revenue FROM fact_sales f JOIN dim_store s USING(store_sk)
JOIN dim_date d USING(date_key) GROUP BY s.city, d.mon ORDER BY 1,2;
-- 2 Top 3 products per store
SELECT * FROM (SELECT s.store_id, p.product_id, SUM(f.net_amount) revenue,
 DENSE_RANK() OVER(PARTITION BY s.store_id ORDER BY SUM(f.net_amount) DESC) rnk
 FROM fact_sales f JOIN dim_store s USING(store_sk) JOIN dim_product p USING(product_sk)
 GROUP BY s.store_id, p.product_id) WHERE rnk<=3 ORDER BY store_id, rnk;
-- 3 Daily trend and running total
SELECT d.day_date, SUM(f.net_amount) revenue,
 SUM(SUM(f.net_amount)) OVER(PARTITION BY d.mon ORDER BY d.day_date) running_total
FROM fact_sales f JOIN dim_date d USING(date_key) GROUP BY d.mon, d.day_date ORDER BY d.day_date;
-- 4 Customers above their city average
SELECT * FROM (SELECT c.customer_id, c.city, SUM(f.net_amount) spend,
 AVG(SUM(f.net_amount)) OVER(PARTITION BY c.city) city_avg
 FROM fact_sales f JOIN dim_customer c USING(customer_sk) WHERE customer_sk>0
 GROUP BY c.customer_id, c.city) WHERE spend>city_avg;
-- 5 More than five bills
SELECT c.customer_id, COUNT(*) bills FROM fact_sales f JOIN dim_customer c USING(customer_sk)
WHERE customer_sk>0 GROUP BY c.customer_id HAVING COUNT(*)>5;
-- 6 Quarter and city with subtotals
SELECT d.qtr, s.city, SUM(f.net_amount) revenue FROM fact_sales f JOIN dim_store s USING(store_sk)
JOIN dim_date d USING(date_key) GROUP BY ROLLUP(d.qtr, s.city);
-- 7 Category pivoted by city
SELECT * FROM (SELECT p.category, s.city, f.net_amount FROM fact_sales f
 JOIN dim_store s USING(store_sk) JOIN dim_product p USING(product_sk))
PIVOT(SUM(net_amount) FOR city IN('Delhi' delhi,'Jaipur' jaipur,'Kanpur' kanpur,
 'Lucknow' lucknow,'Noida' noida,'Varanasi' varanasi));
-- 8 Store-days with no sales
SELECT s.store_id, d.day_date FROM dim_store s CROSS JOIN dim_date d
WHERE s.store_sk>0 AND d.day_date BETWEEN DATE '2026-10-01' AND DATE '2026-10-31'
AND NOT EXISTS(SELECT 1 FROM fact_sales f WHERE f.store_sk=s.store_sk AND f.date_key=d.date_key);
-- 9 On-hand, with negative exceptions flagged
SELECT store_id, product_id, SUM(quantity_delta) on_hand,
 CASE WHEN SUM(quantity_delta)<0 THEN 'NEGATIVE' ELSE 'OK' END flag
FROM fact_inventory GROUP BY store_id, product_id ORDER BY on_hand;
-- 10 Second-highest revenue product
SELECT * FROM (SELECT p.product_id, SUM(f.net_amount) revenue,
 DENSE_RANK() OVER(ORDER BY SUM(f.net_amount) DESC) rnk
 FROM fact_sales f JOIN dim_product p USING(product_sk) GROUP BY p.product_id) WHERE rnk=2;
