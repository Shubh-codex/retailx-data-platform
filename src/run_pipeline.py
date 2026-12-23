import argparse, csv, glob, hashlib, json, logging, os, re
import oracledb
from dotenv import load_dotenv

load_dotenv()
logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s",
                    handlers=[logging.StreamHandler(), logging.FileHandler("pipeline.log")])
SALES = ("transaction_id,transaction_ts,store_id,customer_id,product_id,quantity,unit_price,"
         "discount_pct,payment_method,channel,gross_amount,net_amount")
PRODUCT = "product_id,product_name,category,unit_cost,list_price,supplier_id"
SPEC = [  # (kind, filename pattern, header)
    ("store", r"stores.*\.csv", "store_id,store_name,city,region,open_date"),
    ("supplier", r"suppliers.*\.csv", "supplier_id,supplier_name,supplier_city,risk_tier"),
    ("customer", r"customers.*\.csv", "customer_id,customer_name,city,segment,signup_date,email"),
    ("product_update", r"products_update.*\.csv", PRODUCT + ",effective_from"),
    ("product", r"products\.csv", PRODUCT),
    ("inventory", r"inventory.*\.csv",
     "movement_id,movement_ts,store_id,product_id,movement_type,quantity_delta,reference_id"),
    ("sales", r"sales_.*\.csv", SALES),
    ("event", r".*\.jsonl", None)]
ORDER = ["store", "supplier", "customer", "product", "product_update", "inventory", "sales", "event"]

def classify(name):
    return next(((k, h) for k, p, h in SPEC if re.fullmatch(p, name)), ("unknown", None))

def connect():
    return oracledb.connect(user=os.environ["ORA_USER"], password=os.environ["ORA_PWD"],
                            dsn=os.environ["ORA_DSN"])

def init(con):
    cur = con.cursor()
    for f in sorted(glob.glob("sql/0[123]_*.sql")):
        for stmt in re.split(r"^/\s*$", open(f, encoding="utf-8-sig").read(), flags=re.M):
            if stmt.strip():
                try:
                    cur.execute(stmt.strip())
                except oracledb.DatabaseError as e:
                    if e.args[0].code not in (955, 1):  # already exists / already seeded
                        raise
    con.commit()
    cur.execute("SELECT name, line, text FROM user_errors")
    errors = cur.fetchall()
    if errors:
        raise SystemExit(errors)

def read(path, kind):
    """Return header and a list of (values, payload, parse_error)."""
    with open(path, encoding="utf-8-sig", newline="") as f:
        if kind == "event":
            out = []
            for line in f.read().splitlines():
                try:
                    j = json.loads(line)
                    out.append(([j.get(k) for k in ("event_id", "event_ts", "customer_id", "event_type")], line, None))
                except (ValueError, AttributeError):
                    out.append(([], line, "BAD_JSON"))
            return None, out
        r = csv.reader(f)
        header = ",".join(next(r, []))
        n = len(header.split(","))
        return header, [(v, "|".join(v), None if len(v) == n else "FIELD_COUNT") for v in r]

def load(con, path, fail=False):
    name = os.path.basename(path)
    kind, expected = classify(name)
    with open(path, "rb") as fh:
        digest = hashlib.sha256(fh.read()).hexdigest()
    cur = con.cursor()

    def log(status, msg=""):
        logging.info("%s %s %s", name, status, msg)
        cur.execute("INSERT INTO etl_log(file_name,status,message) VALUES(:1,:2,:3)", [name, status, msg[:2000]])

    try:
        cur.execute("SELECT 1 FROM etl_batch WHERE file_hash=:1", [digest])
        if cur.fetchone():
            log("SKIPPED", "same content already processed")
            con.commit()
            return
        header, rows = read(path, kind)
        ok = kind != "unknown" and (kind == "event" or header == expected)
        status = "LOADED" if ok else "QUARANTINED"
        bid = cur.var(int)
        cur.execute("INSERT INTO etl_batch(file_name,file_hash,kind,row_count,status) "
                    "VALUES(:1,:2,:3,:4,:5) RETURNING batch_id INTO :6",
                    [name, digest, kind, len(rows), status, bid])
        b = bid.getvalue()[0]
        raw, bad = [], []
        for i, (v, payload, err) in enumerate(rows, 1):
            cols = [None if x is None else str(x) for x in v[:12]]
            raw.append([b, i, name] + cols + [None] * (12 - len(cols)) + [payload[:4000]])
            if not ok:
                bad.append([b, i, "QUARANTINED", "SCHEMA_DRIFT", payload[:4000]])
            elif err:
                bad.append([b, i, "REJECTED", err, payload[:4000]])
        if raw:
            cur.setinputsizes(None, None, 200, *[4000] * 13)
            cur.executemany("INSERT INTO raw_row(batch_id,line_no,src_file,c1,c2,c3,c4,c5,c6,c7,c8,c9,"
                            "c10,c11,c12,payload) VALUES(" + ",".join(f":{i}" for i in range(1, 17)) + ")", raw)
        if bad:
            cur.executemany("INSERT INTO rej_row VALUES(:1,:2,:3,:4,:5)", bad)
        if ok:
            if kind == "sales":
                cur.callproc("etl.sales", [b])
            else:
                cur.callproc("etl.master", [b, kind])
        if fail:
            raise RuntimeError("simulated crash before commit")
        log(status, f"rows={len(rows)} header={header}")
        con.commit()
    except Exception as e:
        con.rollback()
        log("FAILED", str(e))
        con.commit()
        raise

def sort_key(path):
    kind = classify(os.path.basename(path))[0]
    return (ORDER.index(kind) if kind in ORDER else 99, path)

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--init", action="store_true")
    ap.add_argument("--file")
    ap.add_argument("--dir", default="data/raw")
    ap.add_argument("--fail", action="store_true")
    a = ap.parse_args()
    con = connect()
    if a.init:
        init(con)
    for f in [a.file] if a.file else sorted(glob.glob(a.dir + "/*.*"), key=sort_key):
        load(con, f, a.fail)
