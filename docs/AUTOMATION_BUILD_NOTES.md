# Local automation build notes

> Historical build note. Current verified status is maintained in docs/FEATURE_STATUS.md and docs/DEPLOYMENT_EVIDENCE.md.

Current runtime status supersedes the historical queue reference below: the verified queue is `TrackingOps_Remediation`.

## Scope and evidence boundary

This local-only unit adds source for the Closed Won handoff and human-approved remediation control. It has not been deployed, compiled, Flow-validated, or run in an org.

## Closed Won handoff

- `ClosedWonHandoffService` is an `inherited sharing`, collection invocable service. It accepts Closed Won Opportunity IDs, queries Opportunity Products in bulk, and uses `Implementation__c.Source_Opportunity_Key__c` as the idempotency backstop.
- The MVP scope is generalized from Product2 Name/Family (not product IDs): products whose name/family contains `web` create the Web Asset; products containing `mobile` create both iOS and Android Assets. Thus the LumenCasa Web Analytics + Mobile Analytics sale creates exactly three Assets. A non-mobile sale does not fabricate mobile assets.
- Each new implementation receives the six required Task subjects: Sponsor Confirmation, Technical Discovery, Tracking Plan Import, Telemetry Connection, Validation, and Go-Live Review. Asset and Task database keys use the existing Opportunity-derived keys.
- The service uses a savepoint: a failed batch returns structured errors and rolls back new work rather than reporting partial handoff success. An existing implementation returns `succeeded=true`, `alreadyExists=true`, and creates no additional records.
- `Closed_Won_TrackingOps_Handoff` is an after-save Opportunity Flow guarded by `ISCHANGED(StageName)` and `Closed Won`; it delegates creation/idempotency to the collection-safe invocable service. Its custom-error fault path is intended to surface an actionable failure to the transaction user. Builder/deploy validation remains required for the exact Flow action binding and fault rendering.

## Confirmed remediation

- `Review_And_Execute_Remediation` displays current finding evidence, action, and status, presents a required Approve/Reject radio decision, and invokes Apex only on explicit `Approve`. Reject deliberately writes neither Case, Task, nor audit record in this bounded implementation.
- The Flow captures the approval service's `outcome`, `errorCode`, and `errorMessage`. It reaches the success screen only when `outcome = Succeeded`; every returned non-success result reaches an honest failure screen showing the returned safe code/message and stating that no Case or Task is reported successful. An Apex action fault remains on a separate fault screen and likewise never reports success.
- `RemediationApprovalService` rechecks finding-to-implementation/Asset linkage, open finding status, latest validation freshness from `TrackingOps_Config__mdt.Default`, current implementation access, queue availability, record type availability, and execution-key idempotency immediately before DML.
- Approval is one transaction: recommendation audit, Implementation Blocker Case, remediation Task, Implementation health update, and recommendation success state either commit together or roll back. The service returns record IDs only after the commit path.
- Queue routing is intentionally strict. The manual `TrackingOps_Blockers` Case queue and `QueueSobject` membership must exist. Its absence returns `QUEUE_MANUAL_SETUP_REQUIRED`; the service creates no fallback owner, queue, Case, Task, recommendation, or health update.

## Local test coverage authored, not run

`TrackingOpsAutomationTest` contains no `SeeAllData=true` coverage for bulk handoff/idempotency, name/family-derived scope, rejection, stale evidence, resolved finding, missing queue/no partial work, and duplicate approval. It creates a test Queue only for the successful idempotency path. It depends on the locally sourced Implementation Blocker Case record type and Default custom metadata being available after an approved deployment.

## Required org-only verification

1. Deploy-preview/validate the two Flows; confirm the Apex invocable wrapper bindings and record-trigger custom-error behavior in Flow Builder.
2. Create/retrieve the `TrackingOps_Blockers` Queue and Case queue membership through the approved supported workflow.
3. Run `TrackingOpsAutomationTest` with the deployed Case record type and Default configuration; add `System.runAs`/field-permission coverage after permission-set FLS is finalized.
4. Exercise a Closed Won bulk update, replay it, rejection, stale approval, missing queue, and approved remediation in an authorized org. Capture query evidence without exposing org/user identifiers.
