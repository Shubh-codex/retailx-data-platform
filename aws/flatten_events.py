import argparse
from pyspark.sql import SparkSession, functions as F
from pyspark.sql.types import StringType as S, StructType

ap = argparse.ArgumentParser()
for x in ("--input_path", "--output_path", "--reject_path"):
    ap.add_argument(x, required=True)
a, _ = ap.parse_known_args()
spark = SparkSession.builder.appName("flatten").getOrCreate()

def struct(*names):
    s = StructType()
    for n in names:
        s.add(n, S())
    return s

schema = (struct("event_id", "event_ts", "customer_id", "event_type")
          .add("device", struct("type", "os")).add("context", struct("campaign", "source"))
          .add("_corrupt", S()))
df = spark.read.schema(schema).option("columnNameOfCorruptRecord", "_corrupt").json(a.input_path).cache()
df = df.withColumn("ts", F.to_timestamp("event_ts", "yyyy-MM-dd HH:mm:ss"))
valid = F.col("_corrupt").isNull() & F.col("event_id").isNotNull() & F.col("ts").isNotNull()
good = df.filter(valid).dropDuplicates(["event_id"]).select(
    "event_id", F.col("ts").alias("event_ts"), "customer_id", "event_type",
    F.col("device.type").alias("device_type"), F.col("device.os").alias("device_os"),
    F.col("context.campaign").alias("campaign"), F.col("context.source").alias("source"),
    F.to_date("ts").cast("string").alias("event_date"))
bad = df.filter(~valid)
total, ng, nb = df.count(), good.count(), bad.count()
print(f"source={total} accepted={ng} rejected={nb} duplicates={total - ng - nb}")
good.write.mode("overwrite").partitionBy("event_date").parquet(a.output_path)
bad.write.mode("overwrite").json(a.reject_path)
