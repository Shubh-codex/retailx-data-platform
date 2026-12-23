# IAM, cost and cleanup

Account choice: one team account. Owner: <name>. Region: ap-south-1. MFA on; no root keys.

| Principal | Policy | Why |
|---|---|---|
| retailx-glue role | AWSGlueServiceRole + aws/glue_policy.json | Read raw and scripts; write only curated and quarantine |
| retailx-daily role | aws/stepfunctions_policy.json | Run one Glue job and the verification query |
| Developer IAM user | S3 on the project bucket, states:StartExecution on retailx-daily | Publish and trigger |

AWSGlueServiceRole is broader than the job needs; replacing it is a known improvement.
The log delivery actions use Resource "*" because they do not support narrower resources.

Cost controls: budget alert of about $5, Glue 2 x G.1X workers, 10 minute timeout, no retries.

Cleanup: empty and delete the bucket; delete the Glue job, state machine, Athena tables, IAM roles and log groups.
