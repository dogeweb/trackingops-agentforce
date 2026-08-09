# Local Lightning UX build notes

> Historical build note. Current verified status is maintained in docs/FEATURE_STATUS.md and docs/DEPLOYMENT_EVIDENCE.md.

## Scope and truth boundary

This local-only repair updates `trackingReadinessPanel` and its read-only Apex transport,
`TrackingReadinessPanelController`. It is not deployed, compiled in an org, seeded,
or connected to Agentforce. It creates no data, does not invoke a telemetry provider,
and performs no direct LWC record write.

The controller uses `inherited sharing`, `WITH USER_MODE`, object/field accessibility
checks, and implementation-scoped child queries. It returns persisted
`Implementation__c`, `Validation_Run__c`, and `Validation_Finding__c` values only.
It does not invoke `TrackingPlanValidator`, `TelemetryEvidenceProviderFactory`, or a
Data 360 endpoint. Local CSV fixtures and test-only evidence are never displayed as
live Data 360 evidence.

When no persisted run exists, the component shows an explicit unavailable message. A persisted source is displayed
exactly as stored; the component does not infer a source mode.

## Component behavior

- States: loading, empty/no persisted validation, stale, controller/access error,
  blocked, and stored Pass/success.
- Freshness authority: the controller calculates evidence age from
  `Validation_Run__c.Evidence_At__c`, and treats missing/old evidence as stale. This
  mirrors `ImplementationLiveGateService`; `Completed_At__c` remains a separately
  displayed validation-process timestamp and is never used for the panel freshness decision.
- Displayed facts: stored readiness score, validation status, evidence age, evidence-observed
  timestamp, completion timestamp, open Critical and
  High finding counts, source, platform, run/execution IDs, timestamp, uncertainty,
  and the first stored recommended action.
- Uses SLDS and Lightning base components with semantic sections, description lists,
  heading relationships, native Lightning buttons, and `aria-live`/status/alert
  communication.
- For the first current open Critical or High finding, **Review remediation** launches the
  existing `Review_And_Execute_Remediation` Screen Flow with only `implementationId`
  and `findingId` inputs. The Flow is the sole UI that captures Approve/Reject and invokes
  the server-owned nonce/version/evidence guard. The panel has no approve/reject write path.
- The panel reports committed work only when a terminal Flow output explicitly returns
  `outcome = Succeeded`. `Rejected`, missing/unknown output, and Flow errors are visibly
  non-success states. It requests a wired evidence refresh only after a terminal Flow
  completion; whether the refreshed record state changed remains an org-runtime fact.

## Record-page placement boundary

No FlexiPage metadata was authored: there is no locally verified record-page source to
modify, and this task must not guess a page name or source layout. The LWC metadata is
valid for `lightning__RecordPage` and constrained to `Implementation__c`.

After approved deployment and only using the page editor route observed in the target
org, select the intended **Implementation** Lightning record page, add **Tracking
Readiness Panel** to the desired region, save, and activate according to the org's
observed assignment options. Confirm the component renders for a user with the needed
object/field permissions before describing placement as available.

## Local test and conversion evidence

`force-app/main/default/lwc/trackingReadinessPanel/__tests__/trackingReadinessPanel.test.js`
uses the standard Apex wire-adapter test transport. It covers success, empty, stale,
blocked, wire-error, evidence-age labeling, the Flow launcher input IDs, absent control
without an actionable finding, rejected/failed non-success results, and refresh after
an explicit successful terminal Flow outcome. The mock transport does not represent
Data 360, a Flow interview, or a database write.

On 2026-08-09, the final `npm run test:lwc:coverage` passed 1 suite / 12 tests.
Coverage for `trackingReadinessPanel.js` was 87.62% statements, 73.21% branches,
96% functions, and 91.25% lines. It covers the Flow error path in addition to the
cases listed above. The local command checks rendering and JavaScript behavior only;
it is not deployment or interactive Flow evidence.

The focused Recommended Code Analyzer scan of the panel JavaScript, controller, and
controller coverage test recorded 0 Critical and 0 High findings (27 Moderate and 5 Low).
The remaining findings were not resolved in this bounded repair.

On 2026-08-09, `sf project convert source --source-dir "force-app/main/default"`
converted local source to a temporary Metadata API directory successfully. Conversion
is a local source-format check, not an org compilation, validation, or deployment.

## Validation risks

- Apex/LWC compilation and metadata deployment are unverified locally until an
  approved deploy validation runs.
- `WITH USER_MODE` and the related Asset platform field require deployed object/field
  permissions; missing access intentionally produces an unavailable state.
- The current implementation-private sharing model depends on correct user access to
  the implementation and its related run/finding/Asset records. Verify account
  isolation with real permission-set assignments in the approved org.
- `lightning-flow` wiring and Screen Flow completion outputs are not interactively verified
  in an org. Confirm that the deployed Flow receives both inputs, returns the documented
  output variables, honors the server guard for stale/current evidence, and refreshes the
  visible record data only after terminal completion.
- This bounded UX repair does not alter `RemediationApprovalService`. Its freshness
  recheck must be reviewed separately to ensure it also uses `Evidence_At__c`; the
  panel/controller and `ImplementationLiveGateService` now use that authoritative field.
- No runtime claim is made for the Flow launch, approval/rejection audit, Case/Task
  creation, or refreshed evidence. Those require approved deployment and an interactive
  user test with record/Flow error capture.
