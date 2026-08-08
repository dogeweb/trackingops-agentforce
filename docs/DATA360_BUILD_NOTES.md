# Data 360 local-only build notes

## Scope completed locally

This bounded phase added only local design/input assets:

- `docs/DATA360_NATIVE_DESIGN.md` — proposed native lifecycle and evidence contract.
- `data/data360/` — deterministic synthetic CSV inputs, compact dictionary, and a
  machine-readable mapping contract.

Nothing was deployed, retrieved, installed, published, loaded, or sent to an org.
The CSV files are marked **PROPOSED DATA 360 INPUT — NOT INGESTED**.

## Provider and fallback decision

Native provider implementation remains blocked. The only observed evidence is
PSL/Tooling-entity visibility; it does not establish a supported way for Apex or
another authorized service to consume Data 360 aggregate output. Accordingly,
`TelemetryEvidenceProviderFactory` remains manual-only and returns
`DATA360_PROVIDER_MANUAL_ONLY` outside tests.

No fallback decision was made. This phase did not create `Observed_Telemetry__c`, a
`CoreTelemetryProvider`, a fake runtime provider, generated Data 360 metadata, or
any local ingestion claim. A Core Fallback can be considered only after approved
native setup verification proves a blocker and an explicit decision/approval is
recorded.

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
