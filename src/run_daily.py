"""Daily run: load, reconcile, publish, then start the Step Functions state machine."""
import json, os, subprocess, sys
from dotenv import load_dotenv

load_dotenv(dotenv_path=".env", override=True)
for script in ("run_pipeline.py", "reconcile.py", "publish.py"):
    subprocess.run([sys.executable, f"src/{script}"], check=True)

import boto3
arn = os.environ["STATE_MACHINE_ARN"]
path = f"s3://{os.environ['S3_BUCKET']}/raw/event/dt=static/customer_activity.jsonl"
run = boto3.client("stepfunctions", region_name=arn.split(":")[3]).start_execution(
    stateMachineArn=arn, input=json.dumps({"input_path": path}))
print("started", run["executionArn"])
