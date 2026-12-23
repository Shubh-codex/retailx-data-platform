
import sys
from awsglue.utils import getResolvedOptions
from pyspark.context import SparkContext
from awsglue.context import GlueContext
from awsglue.job import Job
from pyspark.sql import functions as F

args = getResolvedOptions(
    sys.argv,
    ["JOB_NAME", "INPUT_PATH", "OUTPUT_PATH"]
)

sc = SparkContext.getOrCreate()
glueContext = GlueContext(sc)
spark = glueContext.spark_session

job = Job(glueContext)
job.init(args["JOB_NAME"], args)

# Read nested JSONL events
raw = spark.read.json(args["INPUT_PATH"])

# Flatten nested fields and normalize values
events = raw.select(
    F.col("event_id"),
    F.to_timestamp("event_ts", "yyyy-MM-dd HH:mm:ss").alias("event_ts"),
    F.col("customer_id"),
    F.lower(F.trim("event_type")).alias("event_type"),
    F.col("device.type").alias("device_type"),
    F.col("device.os").alias("device_os"),
    F.when(
        F.col("context.campaign").isNull() |
        (F.col("context.campaign") == "None"),
        F.lit("Unknown")
    ).otherwise(F.col("context.campaign")).alias("campaign"),
    F.col("context.source").alias("source")
)

# Separate valid and invalid records
valid = events.filter(
    F.col("event_id").isNotNull() &
    F.col("customer_id").isNotNull() &
    F.col("event_ts").isNotNull() &
    F.col("event_type").isNotNull()
).dropDuplicates(["event_id"])

invalid = events.filter(
    F.col("event_id").isNull() |
    F.col("customer_id").isNull() |
    F.col("event_ts").isNull() |
    F.col("event_type").isNull()
)

# Daily customer activity aggregation
daily = valid.withColumn(
    "activity_date", F.to_date("event_ts")
).groupBy(
    "activity_date", "customer_id", "event_type"
).agg(
    F.count("*").alias("event_count"),
    F.countDistinct("device_type").alias("device_count")
)

# Write curated Parquet output
valid.write.mode("overwrite").partitionBy(
    "event_type"
).parquet(args["OUTPUT_PATH"] + "/events")

daily.write.mode("overwrite").parquet(
    args["OUTPUT_PATH"] + "/daily_summary"
)

invalid.write.mode("overwrite").parquet(
    args["OUTPUT_PATH"] + "/quarantine"
)

print("RAW:", events.count())
print("VALID:", valid.count())
print("INVALID:", invalid.count())
print("DAILY SUMMARY:", daily.count())

job.commit()
