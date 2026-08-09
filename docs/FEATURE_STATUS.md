# Feature status and evidence ledger

Current status uses only: **DEPLOYED AND VERIFIED**, **AUTOMATED TEST VERIFIED**, **MANUALLY VERIFIED**, **FALLBACK**, **MANUAL-ONLY**, **PLANNED**, and **UNAVAILABLE**.

| Area | Capability | Status | Evidence / boundary |
|---|---|---|---|
| Foundation | DX project, objects, metadata, permission sets | DEPLOYED AND VERIFIED | Full validation 194/194 and quick deploy 194/194 |
| Sales/Flow | Closed Won handoff | DEPLOYED AND VERIFIED | Runtime creates exactly one Implementation, three Assets, and six onboarding Tasks; replay is idempotent |
| Service | Case record type and queue routing | DEPLOYED AND VERIFIED | Exactly one `Implementation_Blocker` Case routed to `TrackingOps_Remediation` |
| Domain | Requirements, validation runs/findings, recommendation audit | DEPLOYED AND VERIFIED | Five requirements; failing and corrected authoritative runs; separate approval/execution audit |
| Validation | Apex validator, hard gate, lifecycle | DEPLOYED AND VERIFIED | Runtime Fail, controlled Live rejection, corrected Pass, and successful Live |
| Validation | Scope fingerprint and unified timestamp authority hardening | DEPLOYED AND VERIFIED | Both v1 runs persist matching well-formed fingerprints; current scope is recomputed in validator persistence, go-live, remediation, and readiness reads; changed scope requires revalidation; five-minute future skew policy is enforced |
| Telemetry | CoreTelemetryProvider / Observed_Telemetry__c | FALLBACK | Core Fallback is deployed and verified; synthetic-only, never Data 360 |
| Telemetry | Native Data 360 stream/DLO/DMO/insight/provider | MANUAL-ONLY | Design and mapping exist; native workspace and runtime consumption are unverified |
| Security | Permission/FLS/server authority/idempotency | DEPLOYED AND VERIFIED | Final 39-test run, forged-write negative path, future evidence/window, scope mutation, Asset mutation, immutable fingerprint, and 200-request bulk tests |
| Automation | Human approval Screen Flow and server guard | DEPLOYED AND VERIFIED | Services deployed/tested; LWC launches Flow; interactive screens not manually captured |
| UX | TrackingOps Console, record page, readiness panel | DEPLOYED AND VERIFIED | Metadata deployed; panel is read-only and Jest-tested |
| Quality | Apex post-deploy tests | AUTOMATED TEST VERIFIED | 39/39, zero failures, Tooling result `05mfj000000eSGvAAM` |
| Quality | LWC Jest | AUTOMATED TEST VERIFIED | 1 suite/12 tests and final coverage listed in deployment evidence |
| Quality | Code Analyzer | AUTOMATED TEST VERIFIED | 0 Critical, 0 High; 311 Moderate, 23 Low; 334 total |
| Agentforce | Copilot, Agent Script, Agentforce tests | UNAVAILABLE | Generator blocked by `FUNCTIONALITY_NOT_ENABLED: [AgentforceAiAssist]`; no agent/source/tests |
| Prompt Builder | Template/action | MANUAL-ONLY | No verified template or activation |
| Knowledge | Grounding articles | UNAVAILABLE | Knowledge configuration/endpoint unavailable |
| Service | Entitlements/Milestones | MANUAL-ONLY | Unconfigured standard capability |
| Reporting | Reports/dashboard metadata | DEPLOYED AND VERIFIED | Metadata deployed; rendered populated results not manually captured |
| Portfolio | README/setup/demo/evidence | MANUALLY VERIFIED | Reconciled to CV-submit boundary |
| Stretch | Custom Lightning Type, Omni-Channel, Experience Cloud, Slack/MCP | PLANNED | Not required for CV submit |

## Release verdict

**READY FOR CV SUBMIT.** See [`docs/ACCEPTANCE_CRITERIA.md`](ACCEPTANCE_CRITERIA.md).
