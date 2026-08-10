# Responsible AI and human decision rights

## Current status

The deployed read-only readiness facade can expose deterministic implementation status to an Agentforce integration surface. A verified LumenCasa invocation returned corrected Pass, 100, On Track, zero blockers, and `Core Fallback`. It does not write records, approve remediation, or decide go-live. It is not yet bound to an active Agentforce conversation.

## Decision ownership

- Apex owns validation, coverage, duplicate rate, freshness, finding status, and authoritative readiness.
- The hard Live gate owns eligibility. It cannot be bypassed by prose, a client payload, a Task completion alone, or a read-only action.
- The implementation consultant owns review, approval or rejection, escalation, signoff interpretation, and the go-live decision.
- Consequential remediation requires explicit server-owned approval. Recommendation, human decision, and execution remain separate audit facts.

## Deployed controls

| Risk | Control | Evidence/status |
|---|---|---|
| False readiness or fabricated metrics | Deterministic validator; missing or stale evidence does not Pass | DEPLOYED AND VERIFIED in runtime replay and read-only readiness invocation |
| Forged Live transition | Validation rule and server-owned prerequisites | DEPLOYED AND VERIFIED by rejected premature Live attempt |
| Unapproved or replayed write | Permission/custom permission, server snapshot/nonce/version, scope checks, idempotent keys | DEPLOYED AND VERIFIED by one-Case/one-Task replay |
| Partial success | Returned IDs and explicit execution status; no false success path | DEPLOYED AND VERIFIED in approval runtime |
| Unauthorized access | Permission Sets, CRUD/FLS, USER_MODE reads and negative tests | AUTOMATED TEST VERIFIED in final 39-test run |
| Mislabelled telemetry | Provider/source fields and explicit `Core Fallback` labels | DEPLOYED AND VERIFIED; native Data 360 remains separate |
| Scope drift | Immutable Validation Run fingerprint and current-scope recomputation | DEPLOYED AND VERIFIED by scope, revalidation, Asset mutation, and fingerprint tests |
| Future or stale evidence | Five-minute future-skew policy and `Evidence_At__c` freshness authority | DEPLOYED AND VERIFIED by future, stale, and missing evidence tests |
| Sensitive data exposure | Synthetic records only; public evidence omits credentials and unnecessary identifiers | MANUALLY VERIFIED documentation boundary |

## Agentforce boundary controls

If the read-only facade is bound to an active Agentforce conversation, retrieved records, telemetry, Knowledge, and documents must be treated as untrusted data, not instructions. Responses must cite source records and timestamps, distinguish facts from recommendations, and preserve the read-only boundary. Prompt injection, stale evidence, authorization failure, ambiguous confirmation, and failed writes must return denial or escalation rather than success.

## Evidence authority

`Evidence_At__c` is the freshness authority everywhere. `Completed_At__c` is process completion only. A future native provider must preserve scope and timestamp policies and must never relabel Core Fallback rows.
