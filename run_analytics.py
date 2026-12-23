import os
import re
import oracledb
from dotenv import load_dotenv

load_dotenv(dotenv_path=".env", override=True)

conn = oracledb.connect(
    user=os.getenv("ORA_USER"),
    password=os.getenv("ORA_PWD"),
    dsn=os.getenv("ORA_DSN")
)

with open("sql/07_analytics.sql", encoding="utf-8") as f:
    sql = f.read()

queries = [
    q.strip()
    for q in re.split(r";", re.sub(r"--.*", "", sql))
    if q.strip()
]

cur = conn.cursor()

for i, query in enumerate(queries, 1):
    print(f"\nQUERY {i}")
    cur.execute(query)
    rows = cur.fetchmany(5)
    print("COLUMNS:", [col[0] for col in cur.description])
    for row in rows:
        print(row)
    print("FIRST 5 ROWS DISPLAYED")

cur.close()
conn.close()
print("\nALL ANALYTICS QUERIES EXECUTED")
