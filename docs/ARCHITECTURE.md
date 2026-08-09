# TrackingOps architecture

## Verified runtime

```mermaid
flowchart LR
  A[Sales Cloud<br/>Closed Won Opportunity] --> B[Closed Won record-triggered Flow]
  B --> C[TrackingOps domain<br/>Implementation, Assets, requirements, Tasks]
  C --> D[CoreTelemetryProvider<br/>Observed_Telemetry__c]
  D --> E[Deterministic validator<br/>scope fingerprint + timestamp policy]
  E --> F[Human approval<br/>Screen Flow + server guard]
  F --> G[Service lifecycle<br/>Implementation Blocker Case + Queue + Task]
  G --> H[Corrected Core Fallback evidence]
  H --> E
  E --> I[Live only after evidence, tasks, review, and signoff]
  J[Native Data 360<br/>manual-only / unverified] -. optional future provider .-> D
  K[Agentforce<br/>unavailable / design-only] -. optional explanation/action surface .-> E
```

Solid lines are deployed and runtime-verified. The Core Fallback is synthetic-only and is persisted with explicit source/provenance. Validation Runs persist an immutable current-scope fingerprint. The validator persistence service, go-live gate, remediation guard, and readiness panel recompute the current scope and reject changed scope until revalidation. `Evidence_At__c` is the freshness authority. `Completed_At__c` is only process completion.

## Design choices

- Standard Salesforce objects carry commercial and service context. Custom objects exist only for implementation tracking, requirements, validation evidence, findings, and recommendation audit.
- Apex owns event/property comparison, coverage, duplicate rate, freshness, provider checks, immutable scope fingerprints, persistence, and readiness authority. No language model computes a hard score or eligibility decision.
- A shared CMT timestamp policy rejects future evidence/windows beyond the five-minute default and stale or missing `Evidence_At__c`. Flow owns the Closed Won orchestration and explicit approval experience. The server guard rechecks permission, scope, evidence time, finding state, nonce/version, and idempotency before creating work.
- Case and Task writes are auditable and converge on replay. A remediation Task alone cannot validate or launch.
- The LWC is read-only and launches the Flow. Interactive UI evidence remains uncaptured.

## Optional boundaries

Native Data 360 design is documented in `docs/DATA360_NATIVE_DESIGN.md`, but no stream, DLO, DMO, calculated insight, or native provider is verified. Agentforce generation failed with `FUNCTIONALITY_NOT_ENABLED: [AgentforceAiAssist]`; no agent, Knowledge grounding, Prompt Builder action, or Agentforce test is claimed.

The final authority hardening is covered by future evidence/window, scope mutation and revalidation, Asset mutation Live rejection, immutable fingerprint, and 200-request bulk tests in the final 39-test run.
