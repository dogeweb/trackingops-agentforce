# Local deterministic-validation build notes

> Historical build note. Current verified status is maintained in docs/FEATURE_STATUS.md and docs/DEPLOYMENT_EVIDENCE.md.

## Source behavior

- `TrackingPlanValidator` evaluates only `Approved` requirements through normalized evidence and returns structured errors. It validates requested Asset ownership, evaluates only requirements/evidence in that Asset scope, and expands platform `All` requirements across the implementation's owned Assets. An implementation-wide run remains aggregate (`Validation_Run__c.Asset__c` is blank); it is not represented as a per-Asset result.
- A required requirement contributes to coverage/readiness only after its event/property evidence is current and below the duplicate threshold. Missing evidence is `Insufficient Evidence` with telemetry source `Unavailable`, never an implied `Data 360` result.
- Native Data 360 consumption is deliberately **manual-only**. `TelemetryEvidenceProviderFactory` returns the actionable `DATA360_PROVIDER_MANUAL_ONLY` error until a supported native provider is verified. No Data 360 resource, Data 360 provider, `Observed_Telemetry__c`, Core Fallback provider, or fallback decision was created.
- The fake provider is **test-only**. It is neither Data 360 nor Core Fallback and cannot be injected outside `Test.isRunningTest()`. Its persisted test runs are explicitly labeled `Test Only`, never `Data 360` or `Core Fallback`.
- Reusing the same requested execution ID reuses the immutable run and does not insert duplicate findings. Callers must provide an execution ID when they need retry stability; generated IDs are unique per invocation.

## Go-live guard boundary

`Required_Onboarding_Tasks_Complete__c` is automation-owned. A later Flow or deterministic Apex service must compute it from required Tasks; it must never be treated as an LLM statement or an unverified user claim. The `Live_Go_Live_Gate` validation rule uses the Default custom-metadata readiness and freshness thresholds, authoritative latest status/run, actual latest telemetry evidence timestamp, current open Critical/High count, review/signoff flags, and that automation-owned flag.

## Provenance and finding lifecycle

- Immutable runs persist the provider-supplied latest evidence timestamp and provider-issued external evidence IDs; validation never fabricates either. `Completed_At__c` remains an action timestamp and is not the freshness authority.
- A newly persisted implementation-level run updates the authoritative Implementation fields. It resolves prior `Open`/`Remediating` findings no longer observed and marks prior matching findings `Superseded`, leaving the newly observed findings open. Open Critical and blocking counters are then derived from the remaining actual open/remediating findings. These fields allow a later approval guard to reject a stale finding by comparing its run with `Latest_Validation_Run__c`; this task does not alter the approval Flow/guard.

## Security and verification limitation

Classes use `inherited sharing`, object CRUD checks, and `Security.stripInaccessible` before persistence. Meaningful field-level/unauthorized-user tests require deployed field permissions and real permission-set assignments; those are not locally verifiable before the foundation metadata is deployed. Apex tests were authored only and were not run under this local-only task.
