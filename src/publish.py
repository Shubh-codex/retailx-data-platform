import glob, io, os, re
from decimal import Decimal
from itertools import groupby
import boto3, oracledb, pyarrow as pa, pyarrow.parquet as pq
from run_pipeline import classify, connect

bucket = os.environ["S3_BUCKET"]
s3 = boto3.client("s3")
for f in glob.glob("data/raw/*.*"):
    name = os.path.basename(f)
    m = re.search(r"\d{4}-\d\d-\d\d|\d{8}", name)
    dt = m.group() if m else "static"
    s3.upload_file(f, bucket, f"raw/{classify(name)[0]}/dt={dt}/{name}")

oracledb.defaults.fetch_decimals = True
cur = connect().cursor()
cur.execute("""SELECT TO_CHAR(f.txn_ts,'YYYY-MM-DD'), f.transaction_id, s.store_id, s.city,
 p.product_id, p.category, f.quantity, f.net_amount FROM fact_sales f
 JOIN dim_store s ON s.store_sk=f.store_sk JOIN dim_product p ON p.product_sk=f.product_sk
 ORDER BY 1""")
schema = pa.schema([("transaction_id", pa.string()), ("store_id", pa.string()), ("city", pa.string()),
                    ("product_id", pa.string()), ("category", pa.string()), ("quantity", pa.int32()),
                    ("net_amount", pa.decimal128(14, 2))])
for day, rows in groupby(cur.fetchall(), key=lambda r: r[0]):
    recs = [dict(zip(schema.names, r[1:])) for r in rows]
    for r in recs:
        r["quantity"] = int(r["quantity"])
        r["net_amount"] = r["net_amount"].quantize(Decimal("0.01"))
    buf = io.BytesIO()
    pq.write_table(pa.Table.from_pylist(recs, schema=schema), buf)
    s3.put_object(Bucket=bucket, Key=f"curated/fact_sales/sale_date={day}/part.parquet", Body=buf.getvalue())
print("published")
