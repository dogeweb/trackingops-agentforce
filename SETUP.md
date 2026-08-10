# TrackingOps Salesforce deployment and demo setup

This guide reproduces the verified synthetic Core Fallback path. It does not configure Agentforce runtime, Knowledge, Prompt Builder, native Data 360, Entitlements, or Milestones. Agentforce spec/bundle generation and an Agent Script compilation checkpoint are available, but the repaired read facade, current script revision, publication, activation, actions, and tests remain unverified gates.

## Prerequisites

- Salesforce CLI with `sf project deploy validate`, `sf project deploy start`, `sf project deploy quick`, `sf apex run`, `sf apex run test`, and `sf data query` available.
- An approved non-production Salesforce org with API 67.0 compatibility.
- A local checkout with the root `sfdx-project.json`, `force-app`, `scripts/apex`, and `package.json`.
- Node/npm for Jest. The recorded local run used `npm run test:lwc:coverage`.
- Synthetic data only. Do not use production records.

## Authorize and select an org

```bash
sf org login web --alias trackingops-dev --set-default
export TARGET_ORG='trackingops-dev'
sf org display --target-org "$TARGET_ORG"
```

Replace the alias with the approved target. Do not publish usernames, IDs, URLs, or credentials.

## Validate and deploy

The seven-class validation command used for the final evidence is:

```bash
sf project deploy validate --source-dir force-app --target-org "$TARGET_ORG" \
  --test-level RunSpecifiedTests \
  --tests TrackingPlanValidatorTest \
  --tests TrackingOpsAutomationTest \
  --tests RemediationApprovalServiceTest \
  --tests TrackingOpsP0IntegrityRepairTest \
  --tests TrackingOpsServiceCoverageTest \
  --tests TrackingOpsIntendedUserSecurityTest \
  --tests TrackingOpsServerOwnershipSecurityTest \
  --json
```

The recorded release validation was `0Affj00000MUuuYCAT`, with 194/194 components, 39/39 tests, zero errors, and zero coverage warnings. That ID is historical evidence and is not portable to another org. After your own validation succeeds, copy its job ID and quick deploy it with:

```bash
export VALIDATION_JOB_ID='your-successful-validation-job-id'
sf project deploy quick --job-id "$VALIDATION_JOB_ID" --target-org "$TARGET_ORG" --json
```

For a normal deployment instead of quick deploy:

```bash
sf project deploy start --source-dir force-app --target-org "$TARGET_ORG" \
  --test-level RunSpecifiedTests \
  --tests TrackingPlanValidatorTest \
  --tests TrackingOpsAutomationTest \
  --tests RemediationApprovalServiceTest \
  --tests TrackingOpsP0IntegrityRepairTest \
  --tests TrackingOpsServiceCoverageTest \
  --tests TrackingOpsIntendedUserSecurityTest \
  --tests TrackingOpsServerOwnershipSecurityTest \
  --wait 30 --json
```

The recorded exact quick deploy was `0Affj00000MVQSzCAP`, with 194/194 succeeded. Do not treat an old job ID as current evidence.

## Permission sets and manual boundaries

Assign the deployed Admin permission set to the approved demo user:

```bash
sf org assign permset --name TrackingOps_Admin --target-org "$TARGET_ORG"
```

Intended least-privilege users use `TrackingOps_Implementation_Consultant` or `TrackingOps_Read_Only_Stakeholder` as appropriate. The deployed historical `TrackingOps_Agent_User` is not used by the executable demo; its repaired local metadata is read-only and has not been deployment-validated. Verify effective access before any future Agentforce check.

Manual UI work remains required for the interactive record page/Screen Flow interview, screenshots, and any external capability. The historical `AgentforceAiAssist` generation blocker is resolved for generation only; Agentforce runtime remains unavailable because no current read action is deployed/bound and no agent is published or active. Native Data 360, Knowledge, Prompt Builder, and Entitlement/Milestone setup is not part of the verified path.

## Deterministic demo sequence

If not already set, define the approved alias once:

```bash
export TARGET_ORG='your-approved-org-alias'
```

Reset and seed the initial failure:

```bash
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/reset.apex
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/seed.apex
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/verify_initial_gate.apex
```

The seed transitions the synthetic Opportunity to Closed Won. Verify one Implementation, three Assets with stable telemetry keys, five approved requirements, six onboarding Tasks, a Core Fallback authoritative Fail at 71.43%, the Android missing `order_value` Critical finding, and the Web 3% duplicate-spike High finding.

Attempting Live before prerequisites is a required controlled failure. The server-owned guard rejects the forged/non-authoritative attempt.

Approve remediation twice to demonstrate explicit approval and idempotent reuse:

```bash
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/approve_remediation.apex
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/approve_remediation.apex
```

The result must be one audited recommendation, one queue-routed Implementation Blocker Case, and one remediation Task. Completing the remediation Task alone must not validate or launch.

Complete only the remediation Task to demonstrate that the task lifecycle does not launch by itself:

```bash
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/complete_remediation_task.apex
```

Load corrected evidence:

```bash
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/load_corrected_telemetry.apex
```

The corrected authoritative Core Fallback run must be Pass at 100%, with zero duplicate rate and the original findings Resolved. Complete go-live, which first proves the premature Live rejection and then completes the six onboarding Tasks plus one remediation Task, records synthetic review/signoff, and transitions to Live only after the gate passes:

```bash
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/complete_go_live.apex
```

The complete sequence is `reset → seed → approve twice → complete remediation work → corrected telemetry → complete_go_live`. The scripts are intentionally stage-bound. Run reset before a fresh demo.

## SOQL verification pointers

Use `sf data query` with redacted output. Verify by business keys, not published record IDs:

```bash
sf data query --target-org "$TARGET_ORG" --query "SELECT Id, StageName FROM Opportunity WHERE Name LIKE 'LumenCasa%'"
sf data query --target-org "$TARGET_ORG" --query "SELECT Id, Status__c, Health__c, Readiness_Score__c, Telemetry_Mode__c FROM Implementation__c WHERE Telemetry_Key__c = 'LCI-FY27-IMPLEMENTATION'"
sf data query --target-org "$TARGET_ORG" --query "SELECT Id, Platform__c, Telemetry_Key__c FROM Asset WHERE Account.Name LIKE 'LumenCasa%'"
sf data query --target-org "$TARGET_ORG" --query "SELECT Id, Overall_Status__c, Coverage_Percent__c, Duplicate_Rate__c, Telemetry_Source__c, Evidence_At__c, Completed_At__c FROM Validation_Run__c ORDER BY CreatedDate DESC"
sf data query --target-org "$TARGET_ORG" --query "SELECT Id, Type__c, Severity__c, Status__c, Evidence__c FROM Validation_Finding__c WHERE Implementation__r.Telemetry_Key__c = 'LCI-FY27-IMPLEMENTATION'"
```

`Evidence_At__c` is the freshness authority. `Completed_At__c` is process completion only.

## Local and post-deploy tests

```bash
npm install
npm run test:lwc:coverage
sf apex run test --target-org "$TARGET_ORG" \
  --class-names TrackingPlanValidatorTest,RemediationApprovalServiceTest,TrackingOpsP0IntegrityRepairTest,TrackingOpsServiceCoverageTest,TrackingOpsAutomationTest,TrackingOpsIntendedUserSecurityTest,TrackingOpsServerOwnershipSecurityTest \
  --result-format human --wait 30
```

The final post-deploy run was `707fj00000rR2c0AAC`: 39/39 methods, zero failures, Tooling result `05mfj000000eSGvAAM`. Jest passed 1 suite/12 tests with 87.62% statements, 73.21% branches, 96% functions, and 91.25% lines. The latest focused Code Analyzer result had 0 Critical and 0 High, with 311 Moderate and 23 Low findings. Final source conversion, `git diff --check`, and the current source secret-pattern scan also passed.

## Reset

Always reset before repeating the demo:

```bash
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/reset.apex
```

Reset performs fixture ownership checks before DML and aborts rather than deleting ambiguous data. Full runtime details are in [`docs/SYNTHETIC_RUNTIME_SEED.md`](docs/SYNTHETIC_RUNTIME_SEED.md) and [`docs/CORE_FALLBACK_RUNBOOK.md`](docs/CORE_FALLBACK_RUNBOOK.md).
