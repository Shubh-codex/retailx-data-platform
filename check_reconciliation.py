import os
import oracledb
from dotenv import load_dotenv

load_dotenv(dotenv_path=".env", override=True)
c = oracledb.connect(
    user=os.getenv("ORA_USER"),
    password=os.getenv("ORA_PWD"),
    dsn=os.getenv("ORA_DSN")
)
q = c.cursor()

q.execute("""
WITH acc AS (
 SELECT batch_id FROM stg_sales UNION ALL SELECT batch_id FROM stg_store
 UNION ALL SELECT batch_id FROM stg_supplier UNION ALL SELECT batch_id FROM stg_customer
 UNION ALL SELECT batch_id FROM stg_product UNION ALL SELECT batch_id FROM stg_inventory
 UNION ALL SELECT batch_id FROM stg_event
),
a AS (SELECT batch_id, COUNT(*) accepted FROM acc GROUP BY batch_id),
r AS (
 SELECT batch_id,
 COUNT(CASE category WHEN 'REJECTED' THEN 1 END) rejected,
 COUNT(CASE category WHEN 'DUPLICATE' THEN 1 END) duplicated,
 COUNT(CASE category WHEN 'CONFLICT' THEN 1 END) conflicted,
 COUNT(CASE category WHEN 'QUARANTINED' THEN 1 END) quarantined
 FROM rej_row GROUP BY batch_id
)
SELECT b.file_name,
 b.row_count, NVL(a.accepted,0), NVL(r.rejected,0),
 NVL(r.duplicated,0), NVL(r.conflicted,0), NVL(r.quarantined,0),
 b.row_count-NVL(a.accepted,0)-NVL(r.rejected,0)-NVL(r.duplicated,0)
 -NVL(r.conflicted,0)-NVL(r.quarantined,0)
FROM etl_batch b
LEFT JOIN a ON a.batch_id=b.batch_id
LEFT JOIN r ON r.batch_id=b.batch_id
ORDER BY b.batch_id
""")

rows = q.fetchall()
print("BATCHES:", len(rows))
for row in rows:
    if row[-1] != 0:
        print("CHECK FAILED:", row)
print("BATCHES WITH UNEXPLAINED ROWS:", sum(1 for r in rows if r[-1] != 0))
print("TOTAL UNEXPLAINED:", sum(r[-1] for r in rows))

c.close()
