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

q.execute("EXPLAIN PLAN FOR SELECT SUM(net_amount) FROM fact_sales WHERE store_sk=1 AND date_key=20261015")

q.execute("SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY())")
for row in q.fetchall():
    print(row[0])

c.close()
