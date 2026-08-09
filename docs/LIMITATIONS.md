# Limitations and external dependencies

| Capability | Status | Truthful impact |
|---|---|---|
| Salesforce core deployment and runtime | DEPLOYED AND VERIFIED | Verified only in a synthetic non-production org, not production scale |
| Core telemetry provider | FALLBACK | Functional runtime uses `Observed_Telemetry__c`; it must not be described as Data 360 |
| Scope and timestamp authority | DEPLOYED AND VERIFIED | v1 scope fingerprints are immutable and matching; current scope is recomputed at persistence, go-live, remediation, and readiness reads; five-minute future skew and stale/missing `Evidence_At__c` controls are enforced |
| Native Data 360 | MANUAL-ONLY | Data Stream, DLO, DMO, calculated evidence, and native consumption are designed but unverified |
| Agentforce | UNAVAILABLE | No executable copilot, generated source, publication, or Agentforce tests |
| Prompt Builder | MANUAL-ONLY | No verified template or action |
| Knowledge | UNAVAILABLE | No verified article grounding |
| Entitlement/Milestones | MANUAL-ONLY | No configured SLA process or visible milestone |
| Interactive UI | MANUAL-ONLY | Screen Flow/server guard are deployed and service-tested; LWC launches the Flow and Jest verifies the contract, but interactive screens/screenshots were not captured |
| Reports/dashboard | DEPLOYED AND VERIFIED | Metadata is deployed; populated rendered KPI evidence remains uncaptured |
| Production outcomes | PLANNED | Business KPI baselines/targets are synthetic assumptions, not measured customer results |

None of these boundaries blocks the CV-submit P0 release because the deterministic Salesforce core and Core Fallback runtime are verified. See [`docs/DEPLOYMENT_EVIDENCE.md`](DEPLOYMENT_EVIDENCE.md).
