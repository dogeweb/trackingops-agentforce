# Core Fallback runbook (synthetic-only)

`Telemetry_Provider_Config__mdt.Active` selects `CoreFallback`. This is a local source decision for a runnable synthetic demo; it is **not** Data 360 (formerly Data Cloud) and no telemetry has been seeded or deployed by this change.

## Controlled data contract

Create `Observed_Telemetry__c` records only after an approved deployment and seed action. Every row must contain:

- the target `Implementation__c` and its matching `Asset__c`;
- event/property, observed count, last-seen timestamp, duplicate rate, valid-property rate, and optional data type;
- `Provider__c = CoreFallback`, synthetic-only provenance text, and a stable external evidence ID;
- `Evidence_Hash__c`, computed as upper-case SHA-256 hexadecimal over these pipe-separated values in this exact order:

```text
ImplementationId|AssetId|EventName|PropertyName|DataType|ObservedCount|LastSeenAt|DuplicateRate|ValidPropertyRate|CoreFallback|Provenance|ExternalEvidenceId
```

The Apex provider rejects rows with a blank/mismatched provider, provenance, or hash. It also scopes every accepted row to the requested implementation, Asset (when supplied), and validation window. Missing or rejected evidence produces `Insufficient Evidence`, never `Pass`.

## Runtime and remediation boundaries

- `Data360` remains manual-only in `TelemetryEvidenceProviderFactory`; selecting it returns `DATA360_PROVIDER_MANUAL_ONLY`.
- Load only deterministic synthetic fixtures. Do not use production or customer telemetry.
- Run the deterministic validator with an explicit start/end window and persist the result before any remediation review.
- The readiness panel reads only the implementation's authoritative `Latest_Validation_Run__c`; it does not invoke a provider or expose a write action.
- A server-created recommendation snapshot, nonce, version, latest run, evidence hash, custom permission, queue, record type, and USER_MODE business-object checks are required before approved remediation can create work.

## Required org setup after approval

1. Deploy this source and validate the provider config record is active.
2. Assign the least-privilege permission sets; do not grant users create/edit rights to recommendation audit fields.
3. Configure the `TrackingOps_Blockers` queue and confirm the `Implementation_Blocker` Case record type.
4. Seed the synthetic fixtures using the exact hash algorithm above, run validation, and capture the resulting run IDs as evidence.
