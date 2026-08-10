# Limitations and external dependencies

| Capability | Status | Truthful impact |
|---|---|---|
| Salesforce core deployment and runtime | DEPLOYED AND VERIFIED | Verified in a synthetic non-production org, not at production scale |
| Core telemetry provider | FALLBACK | Runtime uses `Observed_Telemetry__c`; it is not Data 360 |
| Scope and timestamp authority | DEPLOYED AND VERIFIED | Current scope is recomputed at persistence, go-live, remediation, and readiness reads; future, stale, and missing evidence is controlled |
| Read-only readiness facade | DEPLOYED AND VERIFIED | Deployment `0Affj00000MVoAMCA1`, 49/49 post-deploy tests, and one corrected LumenCasa invocation are evidenced; it is not bound to an active Agentforce conversation |
| Active Agentforce conversation and action binding | PLANNED | No active conversation or bound action is claimed |
| Native Data 360 | MANUAL-ONLY | Stream, DLO, DMO, calculated evidence, and native consumption are designed but unverified |
| Prompt Builder | MANUAL-ONLY | No verified template or action |
| Knowledge | UNAVAILABLE | No verified article grounding |
| Entitlement/Milestones | MANUAL-ONLY | No configured SLA process or visible milestone |
| Interactive UI | MANUAL-ONLY | Screen Flow/server guard are deployed and service-tested; interactive screens and screenshots were not captured |
| Reports/dashboard | DEPLOYED AND VERIFIED | Metadata is deployed; populated rendered KPI evidence remains uncaptured |
| Production outcomes | PLANNED | KPI baselines and targets are synthetic assumptions, not measured customer results |

The release verdict applies to the verified Salesforce core and read-only readiness facade. It does not extend to active Agentforce publication, native Data 360 runtime consumption, or other manual-only capabilities. See [`docs/DEPLOYMENT_EVIDENCE.md`](DEPLOYMENT_EVIDENCE.md).
