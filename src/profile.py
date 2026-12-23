import glob, os, pandas as pd

rows = []
for f in sorted(glob.glob("data/raw/*.*")):
    if f.endswith(".csv"):
        df = pd.read_csv(f)
    else:
        df = pd.json_normalize(pd.read_json(f, lines=True).to_dict("records"))
    for c in df:
        rows.append((os.path.basename(f), os.path.getsize(f), len(df), c,
                     str(df[c].dtype), round(df[c].isna().mean() * 100, 3)))
os.makedirs("docs", exist_ok=True)
pd.DataFrame(rows, columns=["file", "bytes", "rows", "column", "type", "null_pct"]
             ).to_csv("docs/profile.csv", index=False)
print("wrote docs/profile.csv")
