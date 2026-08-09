# Data 360 local-only build notes

> Historical build note. Current verified status is maintained in docs/FEATURE_STATUS.md and docs/DEPLOYMENT_EVIDENCE.md.

> **Historical note — superseded runtime statements below.** These notes record the
> original local-only native-design increment. Since that increment, the synthetic
> `CoreTelemetryProvider` and `Observed_Telemetry__c` adapter were deployed and
> verified as **Core Fallback**. Native Data 360 remains **MANUAL-ONLY / UNVERIFIED**;
> the fallback is not Data 360 evidence.

## Scope completed locally

This bounded phase added only local design/input assets:

- `docs/DATA360_NATIVE_DESIGN.md` — proposed native lifecycle and evidence contract.
- `data/data360/` — deterministic synthetic CSV inputs, compact dictionary, and a
  machine-readable mapping contract.

Nothing was deployed, retrieved, installed, published, loaded, or sent to an org.
The CSV files are marked **PROPOSED DATA 360 INPUT — NOT INGESTED**.

## Historical provider and fallback decision

Native provider implementation remained blocked. The only observed evidence was
PSL/Tooling-entity visibility; it did not establish a supported way for Apex or
another authorized service to consume Data 360 aggregate output. The current
factory instead selects the verified Core Fallback; its unimplemented native branch
returns `DATA360_PROVIDER_MANUAL_ONLY`.

At the time of this local-only increment, no fallback decision had been made and no
fallback implementation had been created by this increment. That historical state
is no longer current: the deployed runtime now uses the verified synthetic **Core
Fallback** adapter. This does not change the native Data 360 boundary or create a
native ingestion claim.

## Current architecture status

- **Core Fallback — DEPLOYED AND VERIFIED:** `TelemetryEvidenceProviderFactory`
  selects `CoreTelemetryProvider`, which reads synthetic `Observed_Telemetry__c`
  evidence and persists `Telemetry_Source__c = Core Fallback`.
- **Native Data 360 — MANUAL-ONLY / UNVERIFIED:** no Data Stream, DLO, DMO mapping,
  relationship, Calculated Insight (or equivalent), native provider access, or
  native consumption has been configured or evidenced.
- The native extension must map fixture `implementation_key` to
  `Implementation__c.Telemetry_Key__c` and `asset_key` to `Asset.Telemetry_Key__c`.
  `Source_Opportunity_Key__c` and `TrackingOps_Key__c` remain handoff/idempotency
  keys, not telemetry relationship targets.
- `Validation_Run__c.Evidence_At__c` remains the authoritative observed-evidence
  freshness timestamp. A future native provider must derive it from aggregate
  `last_seen_at` and retain source receipt freshness separately.

## Approval and deployment gates

Before any native configuration or provider code:

1. Obtain explicit approval for org interaction/mutation and record an observed or
   current-official configuration path; do not use guessed Setup navigation.
2. Verify Data 360 provisioning, workspace/permission access, allowed synthetic
   source method, DLO/DMO relationship capability, calculated aggregate capability,
   refresh behavior, and a supported consuming access path.
3. Configure only the synthetic stream/DLO/DMO/relationship/aggregate after those
   checks. Capture redacted configuration, mapping, accepted/rejected row, and
   refresh evidence.
4. Load one approved fixture batch, measure latency, and reconcile its aggregate
   output to `trackingops-telemetry-mapping.yaml`. Do not claim ingestion merely
   because the local CSV exists.
5. Only after reconciliation and an explicit implementation approval, design and
   implement a real native provider, deploy preview/validate it, then run its Apex
   tests. The provider must preserve the validator's empty-evidence and explicit
   error behavior.

## Reconciliation expectation

The initial fixture has 16 raw rows: the repeated Web checkout `event_id` produces
50% duplicate rate, and the blank Android purchase `order_value` produces 0% valid
property rate. The corrected fixture has 15 rows, 0% Web checkout duplication, and
100% valid Android `order_value`. Both include the five project events for each of
the three Assets. Timestamps are fixed synthetic-anchor values, so they are not
runtime freshness proof; an approved validation must use the aligned fixture window
or a documented newly generated synthetic batch.

## Local validation performed

Permitted local-only checks are limited to CSV/YAML consistency and
`sf project list ignored --json`; no org command is permitted. This phase should
record exact command results in the primary integration documentation, not in the
restricted ledger files.
