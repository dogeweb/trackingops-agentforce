# Deployment and runtime evidence

All records are synthetic and non-production. Org identifiers, usernames, URLs, credentials, and unnecessary record IDs are omitted.

## Final deployment and quality evidence

- Full validation `0Affj00000MUuuYCAT`: 194/194 components, 39/39 tests, zero errors and zero coverage warnings; completed 2026-08-09 14:37:09Z.
- Exact quick deploy `0Affj00000MVQSzCAP`: 194/194 succeeded.
- Final post-deploy Apex run `707fj00000rR2c0AAC`: 39/39 methods, zero failures; Tooling result `05mfj000000eSGvAAM`.
- LWC Jest: 1 suite/12 tests; 87.62% statements, 73.21% branches, 96% functions, 91.25% lines.
- Focused Code Analyzer: 0 Critical, 0 High; 334 total findings, 311 Moderate and 23 Low.
- Final source conversion and `git diff --check` passed. The current source secret-pattern scan found no matches.

## Verified runtime replay

The reset and seed sequence produced one Closed Won synthetic Opportunity with Web Analytics and Mobile Analytics, exactly one Implementation, three Assets with stable telemetry keys, five approved requirements, and six onboarding Tasks.

The initial authoritative **Core Fallback** run failed at 71.43% with exactly two findings: Critical Android `purchase_completed` missing `order_value`, and High Web `checkout_started` with a 3% duplicate spike. A forged/non-authoritative Live attempt was rejected. Explicit server-owned approval created or reused exactly one audited recommendation, one `Implementation_Blocker` Case routed to `TrackingOps_Remediation`, and one remediation Task. Replay was idempotent. Completing the remediation Task did not validate or launch.

Corrected Core Fallback evidence produced Pass at 100%, zero duplicate rate, Resolved findings, and Health On Track. After six onboarding Tasks plus one remediation Task were completed, review/signoff and a fresh authoritative Pass allowed Live.

`Evidence_At__c` is the evidence freshness authority everywhere. `Completed_At__c` records process completion only.

Both persisted validation runs contain matching well-formed v1 scope fingerprints. The current scope is recomputed during validator persistence, the go-live gate, the remediation guard, and readiness-panel reads. A scope change requires revalidation. The shared timestamp policy uses the CMT future-skew default of five minutes and rejects future evidence/windows plus stale or missing evidence.

## Boundaries

- Core Fallback is **DEPLOYED AND VERIFIED**. It is not Data 360.
- Native Data 360 is **MANUAL-ONLY** and unverified.
- Agentforce is **UNAVAILABLE** and design-only because of `FUNCTIONALITY_NOT_ENABLED: [AgentforceAiAssist]`.
- Prompt Builder is **MANUAL-ONLY**; Knowledge is **UNAVAILABLE**; Entitlement/Milestones are **MANUAL-ONLY**.
- Screen Flow metadata and the server guard are deployed and tested through services. The LWC launches the Flow and Jest verifies inputs/outcomes, but the interactive UI/Flow screens were not manually captured.

See [`docs/EXECUTION_LOG.md`](EXECUTION_LOG.md) for historical failures and final reconciliation.
