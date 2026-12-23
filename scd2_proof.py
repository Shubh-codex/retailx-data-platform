import os, oracledb
from dotenv import load_dotenv
load_dotenv(dotenv_path=".env", override=True)

c = oracledb.connect(user=os.getenv("ORA_USER"), password=os.getenv("ORA_PWD"), dsn=os.getenv("ORA_DSN"))
q = c.cursor()
q.execute("""
SELECT p.product_id, p.product_sk, p.eff_from, p.eff_to, p.is_current,
       COUNT(f.transaction_id), MIN(f.txn_ts), MAX(f.txn_ts)
FROM dim_product p LEFT JOIN fact_sales f ON f.product_sk=p.product_sk
WHERE p.product_id IN (SELECT product_id FROM dim_product GROUP BY product_id HAVING COUNT(*)>1)
GROUP BY p.product_id, p.product_sk, p.eff_from, p.eff_to, p.is_current
ORDER BY p.product_id, p.eff_from
""")
rows = q.fetchall()
print("TOTAL VERSION ROWS:", len(rows))
for row in rows[:15]:
    print(row)
print("LAST 5 ROWS:")
for row in rows[-5:]:
    print(row)
c.close()
