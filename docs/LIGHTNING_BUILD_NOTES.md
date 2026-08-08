# Local Lightning UX build notes

## Scope and truth boundary

This local-only slice adds `trackingReadinessPanel` and its read-only Apex transport,
`TrackingReadinessPanelController`. It is not deployed, compiled in an org, or tested
with Jest. It creates no data and contains no Flow, Agentforce, Knowledge, dashboard,
custom Lightning Type, telemetry provider, or approval execution.

The controller uses `inherited sharing`, `WITH USER_MODE`, object/field accessibility
checks, and implementation-scoped child queries. It returns persisted
`Implementation__c`, `Validation_Run__c`, and `Validation_Finding__c` values only.
It does not invoke `TrackingPlanValidator`, `TelemetryEvidenceProviderFactory`, or a
Data 360 endpoint. Local CSV fixtures and test-only evidence are never displayed as
live Data 360 evidence.

When no persisted run exists, the component shows an explicit
`DATA360_PROVIDER_MANUAL_ONLY` unavailable message. A persisted source is displayed
exactly as stored; the component does not infer a source mode.

## Component behavior

- States: loading, empty/no persisted validation, stale, controller/access error,
  blocked, and stored Pass/success.
- Displayed facts: stored readiness score, validation status and age, open Critical and
  High finding counts, source, platform, run/execution IDs, timestamp, uncertainty,
  and the first stored recommended action.
- Uses SLDS and Lightning base components with semantic sections, description lists,
  heading relationships, native Lightning buttons, and `aria-live`/status/alert
  communication.
- Approve and Reject are deliberately disabled because a confirmed remediation Flow
  does not exist. They do not write records or call Apex/Flow. A future host may set
  public `approvalAvailable` to `true`; only then the buttons dispatch a non-bubbling,
  non-composed `approvalrequest` event with `decision`, `implementationId`,
  `validationRunId`, and copied `findingIds`. The host must still use the future
  governed Screen Flow and atomic approval guard.

## Record-page placement boundary

No FlexiPage metadata was authored: there is no locally verified record-page source to
modify, and this task must not guess a page name or source layout. The LWC metadata is
valid for `lightning__RecordPage` and constrained to `Implementation__c`.

After approved deployment and only using the page editor route observed in the target
org, select the intended **Implementation** Lightning record page, add **Tracking
Readiness Panel** to the desired region, save, and activate according to the org's
observed assignment options. Confirm the component renders for a user with the needed
object/field permissions before describing placement as available.

## Authored tests (not run)

`force-app/main/default/lwc/trackingReadinessPanel/__tests__/trackingReadinessPanel.test.js`
uses the standard Apex wire-adapter test transport. It covers success, empty, stale,
blocked, wire-error, disabled controls, accessible live/status markup, and the future
event contract. The mock transport does not represent Data 360 or fixture telemetry.

No Jest package, configuration, script, or dependency was added because Jest tooling
is absent. Install and configure the approved Salesforce LWC Jest tooling separately,
then run the authored tests before claiming test evidence.

## Validation risks

- Apex/LWC compilation and metadata deployment are unverified locally until an
  approved deploy validation runs.
- `WITH USER_MODE` and the related Asset platform field require deployed object/field
  permissions; missing access intentionally produces an unavailable state.
- The current implementation-private sharing model depends on correct user access to
  the implementation and its related run/finding/Asset records. Verify account
  isolation with real permission-set assignments in the approved org.
- The event is a presentation seam only. It must not be connected to an action until
  the Screen Flow and atomic approval recheck are implemented and verified.
