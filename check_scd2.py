import os, oracledb
from dotenv import load_dotenv
load_dotenv(dotenv_path=".env", override=True)

c = oracledb.connect(
    user=os.getenv("ORA_USER"),
    password=os.getenv("ORA_PWD"),
    dsn=os.getenv("ORA_DSN")
)
q = c.cursor()
q.execute("""
SELECT is_current, COUNT(*) versions,
       COUNT(DISTINCT product_id) products
FROM dim_product
WHERE product_sk > 0
GROUP BY is_current
ORDER BY is_current
""")
for row in q.fetchall():
    print(row)

q.execute("""
SELECT COUNT(*) products_with_history
FROM (
    SELECT product_id
    FROM dim_product
    WHERE product_sk > 0
    GROUP BY product_id
    HAVING COUNT(*) > 1
)
""")
print("PRODUCTS_WITH_HISTORY:", q.fetchone()[0])
c.close()
