# Responsible AI and human decision rights

## Current status

The verified release is deterministic and does not require Agentforce. Agentforce is **UNAVAILABLE** because generation returned `FUNCTIONALITY_NOT_ENABLED: [AgentforceAiAssist]`. The controls below describe the deployed core and the boundary required before any future agent extension.

## Decision ownership

- Apex owns validation, coverage, duplicate rate, freshness, finding status, and authoritative readiness.
- The hard Live gate owns eligibility. It cannot be bypassed by prose, a client payload, a Task completion alone, or an agent.
- The implementation consultant owns tracking-plan review, approval/rejection, escalation, stakeholder commitments, signoff interpretation, and the go-live decision.
- Consequential remediation requires an explicit server-owned approval. Recommendation, human decision, and execution are separate audit facts.

## Deployed controls

| Risk | Control | Evidence/status |
|---|---|---|
| False readiness or fabricated metrics | Deterministic validator; missing/stale evidence does not Pass | DEPLOYED AND VERIFIED in runtime replay |
| Forged Live transition | Validation rule and server-owned prerequisites | DEPLOYED AND VERIFIED by rejected premature Live attempt |
| Unapproved or replayed write | Permission/custom permission, server snapshot/nonce/version, scope checks, idempotent keys | DEPLOYED AND VERIFIED by one-Case/one-Task replay |
| Partial success | Returned IDs and explicit execution status; no false success path | DEPLOYED AND VERIFIED in approval runtime |
| Unauthorized access | Permission Sets, CRUD/FLS, USER_MODE reads and negative tests | AUTOMATED TEST VERIFIED in final 39-test run |
| Mislabelled telemetry | Provider/source fields and explicit `Core Fallback` labels | DEPLOYED AND VERIFIED; native Data 360 remains separate |
| Scope drift or replay against changed requirements/Assets | Immutable Validation Run fingerprint; current scope recomputed by validator persistence, go-live, remediation, and readiness reads; changed scope requires revalidation | DEPLOYED AND VERIFIED by scope mutation, revalidation, Asset mutation, and fingerprint tests |
| Future or stale evidence | Shared timestamp policy, CMT future-skew default of five minutes, and `Evidence_At__c` freshness authority | DEPLOYED AND VERIFIED by future evidence/window and stale/missing evidence tests |
| Sensitive data exposure | Synthetic records only; public evidence omits credentials, usernames, URLs, org IDs, and unnecessary record IDs | MANUALLY VERIFIED documentation boundary |

## Future agent controls

If Agentforce is later enabled, retrieved records, telemetry, Knowledge, and documents must be treated as untrusted data, not instructions. Prompt outputs must be bounded, cite source records/timestamps, distinguish facts from recommendations, and require immediate confirmation before a write. Prompt injection, stale evidence, authorization failure, ambiguous confirmation, and failed writes must return safe denial/escalation rather than success. This is a design requirement, not current Agentforce runtime evidence.

## Evidence authority

`Evidence_At__c` is the freshness authority everywhere. `Completed_At__c` is process completion only. Both v1 runs persist matching well-formed scope fingerprints. A future Data 360 provider must preserve the scope and timestamp policies and must not relabel Core Fallback rows.
