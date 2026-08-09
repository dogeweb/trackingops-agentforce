# Core Fallback runbook

> **Status: FALLBACK and DEPLOYED AND VERIFIED.** The active provider is `CoreFallback`; runtime records use `Telemetry_Source__c = Core Fallback`. This is not Data 360. Native Data 360 is **MANUAL-ONLY / UNVERIFIED**.

## Contract

`Observed_Telemetry__c` rows are synthetic and scoped to the matching Implementation and Asset. They carry event/property, count, last-seen timestamp, duplicate rate, valid-property rate, provider/provenance, stable evidence ID, and integrity hash. The validator rejects mismatched or untrusted rows and returns `Insufficient Evidence`, never Pass.

`Evidence_At__c` comes from observed evidence and controls freshness. `Completed_At__c` records process completion and is not a freshness substitute.

## Runtime boundaries

- The provider is selected through configuration and is Core Fallback in the verified runtime.
- The readiness panel reads the authoritative latest validation and is read-only.
- Approved remediation requires the server-created snapshot, current evidence, scope, permission, queue/record type, and idempotency checks.
- A remediation Task completion alone does not validate or launch.

## Native extension boundary

No native stream, DLO, DMO, calculated insight, relationship, or native provider query is verified. Follow `docs/DATA360_NATIVE_DESIGN.md` only as a manual future design. Never relabel fallback UI, tests, or runs as Data 360.
