# IAM, Cost and Cleanup

## Account and region

- AWS account: [enter team/account alias only; do not publish account credentials]
- Resource region: Verify each resource in the AWS console before filling this field.
- The Lambda ARN observed during implementation used `ap-southeast-2`. Do not assume all other resources use the same region without checking.
- Human access: enable MFA. Do not create or use root access keys.

## Service roles

Document the actual role names and attached policies from IAM before submission.

| Principal | Required access purpose |
|---|---|
| Glue job role | Read the source S3 prefix and write curated/quarantine output prefixes; write required Glue/CloudWatch logs |
| Step Functions execution role | Start and monitor the Glue job and invoke the validation Lambda |
| Lambda execution role | List/read required S3 output prefixes and write CloudWatch logs |
| Developer identity | Upload project data and administer only the resources needed for the project |

Use least privilege. Avoid broad managed policies such as `PowerUserAccess` for long-term or production use. If a broad policy was used during development, disclose it as a development-time permission and replace it with scoped policies before production.

## Cost controls

- Check AWS Billing and Cost Explorer.
- Set a budget alert appropriate to the account.
- Do not leave Glue jobs or crawlers running.
- Disable unused scheduled Glue triggers and EventBridge rules.
- Athena charges are based on data scanned; avoid unnecessary repeated queries.
- S3 storage and requests may continue to incur charges while data remains.
- CloudWatch Logs storage and ingestion may incur charges.

## Safe pause / cleanup

For a project that will be resumed later:

1. Ensure Glue jobs and crawlers are not running.
2. Disable unused schedules/triggers.
3. Do not start another Glue job or Athena query unnecessarily.
4. Retain S3 raw and curated data required for the project.
5. Retain Lambda, Step Functions, Glue job, crawler, and catalog definitions.
6. Save required CloudWatch evidence before deleting log groups.
7. Review Billing and Cost Explorer.

Only delete the bucket and core resources after final submission, evidence backup, and an explicit decision that the project will not be resumed. Deleting the S3 bucket permanently removes project data unless separately backed up.
