# TrackingOps architecture

## Verified runtime and read-only Agentforce surface

```mermaid
flowchart LR
  A[Sales Cloud Closed Won Opportunity] --> B[Closed Won record-triggered Flow]
  B --> C[Implementation, Assets, requirements, Tasks]
  C --> D[CoreTelemetryProvider / Observed_Telemetry__c]
  D --> E[Deterministic validator]
  E --> F[Read-only readiness facade]
  F -. discoverable custom action schema .-> G[Agentforce surface]
  E --> H[Hard Live gate]
  E --> I[Screen Flow and server-owned approval]
  I --> J[Blocker Case, Queue, remediation Task]
  J --> D
  K[Native Data 360<br/>manual-only / unverified] -. future provider .-> D
```

The solid path is deployed and runtime-verified. Core Fallback is synthetic-only and is explicitly persisted as the telemetry source. The read-only readiness facade deployment is `0Affj00000MVoAMCA1`; its post-deploy result was 49/49. A read-only LumenCasa invocation returned authoritative corrected Pass, 100, On Track, zero blockers, and `Core Fallback`. The facade is discoverable but not bound to an active Agentforce conversation.

## Design choices

- Standard Salesforce objects carry commercial and service context. Custom objects cover implementation tracking, requirements, validation evidence, findings, and recommendation audit.
- Apex owns event/property comparison, coverage, duplicate rate, freshness, provider checks, scope fingerprints, persistence, and readiness authority. Generated text does not compute a hard score or eligibility decision.
- Flow owns Closed Won orchestration and the explicit approval experience. The server guard rechecks permissions, scope, evidence time, finding state, nonce/version, and idempotency before creating work.
- Case and Task writes are auditable and converge on replay. A remediation Task alone cannot validate or launch.
- The readiness facade is read-only. The approved write path is the Screen Flow and server guard, not the Agentforce read action.

## Evidence boundaries

Native Data 360 design is documented in `docs/DATA360_NATIVE_DESIGN.md`, but no native stream, DLO, DMO, calculated insight, or provider is runtime-verified. Prompt Builder and Knowledge grounding are not verified. The interactive Flow interview and rendered dashboard evidence were not manually captured.

`Evidence_At__c` is the freshness authority. `Completed_At__c` records process completion only. Both v1 runs persist matching scope fingerprints; current scope is recomputed at validator persistence, go-live, remediation, and readiness reads. Changed scope requires revalidation.
