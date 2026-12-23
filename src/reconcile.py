import csv, sys
from run_pipeline import connect

def main():
    with open("sql/08_reconcile.sql", encoding="utf-8-sig") as f:
        report, totals = [s.strip() for s in f.read().split(";") if s.strip()]
    cur = connect().cursor()
    rows = cur.execute(report).fetchall()
    names = [d[0] for d in cur.description]
    with open("docs/reconciliation.csv", "w", newline="") as out:
        csv.writer(out).writerows([names] + rows)
    staging, fact = cur.execute(totals).fetchone()
    unexplained = [r[0] for r in rows if r[-1] != 0]
    for i, n in enumerate(names[1:-1], 1):
        print(n, sum(r[i] for r in rows))
    print("staging_net", staging, "fact_net", fact)
    if unexplained or staging != fact:
        sys.exit(f"RECONCILIATION FAILED {unexplained}")
    print("reconciliation OK")

if __name__ == "__main__":
    main()
