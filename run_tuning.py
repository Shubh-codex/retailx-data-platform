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

query = "SELECT SUM(net_amount) FROM fact_sales WHERE store_sk=1 AND date_key=20261015"

print("\n--- BEFORE INDEX ---")
q.execute("EXPLAIN PLAN FOR " + query)
q.execute("SELECT plan_table_output FROM TABLE(DBMS_XPLAN.DISPLAY())")
for row in q.fetchall():
    print(row[0])

print("\n--- CREATING INDEX ---")
q.execute("""
CREATE INDEX ix_fact_store_date
ON fact_sales(store_sk, date_key, net_amount)
""")
c.commit()
print("Index created.")

print("\n--- AFTER INDEX ---")
q.execute("EXPLAIN PLAN FOR " + query)
q.execute("SELECT plan_table_output FROM TABLE(DBMS_XPLAN.DISPLAY())")
for row in q.fetchall():
    print(row[0])

c.close()
