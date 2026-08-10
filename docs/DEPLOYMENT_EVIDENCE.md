# Deployment and runtime evidence

All records are synthetic and non-production. Org identifiers, usernames, URLs, credentials, and unnecessary record IDs are omitted.

## Deployment and quality

- Full validation `0Affj00000MUuuYCAT`: 194/194 components, 39/39 tests, zero errors and zero coverage warnings.
- Exact quick deploy `0Affj00000MVQSzCAP`: 194/194 succeeded.
- Post-deploy Apex run `707fj00000rR2c0AAC`: 39/39 methods, zero failures; Tooling result `05mfj000000eSGvAAM`.
- LWC Jest: 1 suite/12 tests; 87.62% statements, 73.21% branches, 96% functions, 91.25% lines.
- Focused Code Analyzer: 0 Critical, 0 High; 334 total findings, 311 Moderate and 23 Low.
- Final source conversion and `git diff --check` passed; the current source secret-pattern scan found no matches.

## Verified runtime replay

Reset and seed produced one Closed Won synthetic Opportunity, Web Analytics and Mobile Analytics scope, exactly one Implementation, three Assets, five approved requirements, and six onboarding Tasks.

The authoritative **Core Fallback** run failed at 71.43% with two findings: Critical Android `purchase_completed` missing `order_value`, and High Web `checkout_started` with a 3% duplicate spike. A forged Live attempt was rejected. Explicit server-owned approval created or reused exactly one recommendation, one `Implementation_Blocker` Case routed to `TrackingOps_Remediation`, and one remediation Task. Replay was idempotent.

Corrected Core Fallback evidence produced Pass at 100%, zero duplicate rate, Resolved findings, and Health On Track. After required tasks, review/signoff, and a fresh authoritative Pass, Live succeeded.

## Verified read-only readiness evidence

The read-only readiness facade deployment `0Affj00000MVoAMCA1` passed 49/49 post-deploy tests and exposed a discoverable custom action schema. A read-only LumenCasa invocation returned authoritative corrected Pass, 100, On Track, zero blockers, and `Core Fallback`.

This is evidence for the deployed facade and invocation, not for an active Agentforce conversation. The facade is not yet bound to Agentforce, and no Agentforce write action is claimed.

## Evidence authority and boundaries

`Evidence_At__c` is the freshness authority. `Completed_At__c` records process completion only. Scope fingerprints match across both v1 runs; current scope is recomputed at validator persistence, go-live, remediation, and readiness reads. A shared five-minute future-skew policy rejects future, stale, or missing evidence.

- Core Fallback: **DEPLOYED AND VERIFIED**.
- Read-only readiness facade: **DEPLOYED AND VERIFIED**.
- Native Data 360: **MANUAL-ONLY**, unverified at runtime.
- Active Agentforce binding and conversation: **PLANNED**, not evidenced.
- Prompt Builder: **MANUAL-ONLY**. Knowledge grounding: **UNAVAILABLE**.
- Entitlements/Milestones: **MANUAL-ONLY**.
- Interactive Flow screens and populated dashboard screenshots: **MANUAL-ONLY**.

See [`docs/EXECUTION_LOG.md`](EXECUTION_LOG.md) for historical command results and limitations.
