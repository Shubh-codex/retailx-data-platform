# WP7 — Incident Drill and Failure Handling

## Objective

Demonstrate that the RetailX Step Functions workflow detects a downstream validation failure and routes it to an explicit failure state instead of continuing as if processing succeeded.

## Components

- Step Functions: `retailx-customer-activity-workflow`
- Lambda: `retailx-validate-output`
- Failure state: `WorkflowFailed`

## Test method

1. A controlled Lambda test mode was added using the environment variable `VALIDATION_TEST_MODE=fail`.
2. The Lambda handler raised a deliberate exception when that value was set to `fail`.
3. To avoid starting another Glue ETL run during the drill, the state machine definition was temporarily changed to start directly at `ValidateOutputs`.
4. The Lambda invocation failed.
5. The Step Functions Catch handler routed the error to `WorkflowFailed`.
6. The execution displayed a Failed status because it reached the explicit Fail state.

## Expected result

The execution is expected to be marked **Failed**. This is the correct outcome for this negative test: the purpose is to prove that failure is detected and handled.

## Recovery

After the drill:

1. The `VALIDATION_TEST_MODE` environment variable was removed from Lambda.
2. The normal state machine definition was restored:
   - `RunGlueETL`
   - `ValidateOutputs`
   - `WorkflowFailed` as the Catch destination.
3. The normal definition was saved.
4. No additional Glue execution was started solely for cleanup.

## Evidence

Attach screenshots showing:

- The incident drill execution graph.
- The Lambda error in the execution details.
- The Catch transition to `WorkflowFailed`.
- The restored normal state machine definition.
- The Lambda environment variable list showing the test flag is absent.

Do not describe the incident drill as a real outage. It was a controlled simulation.
