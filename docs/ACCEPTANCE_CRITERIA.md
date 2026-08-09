# TrackingOps CV-submit acceptance criteria

This is the final recruiter-facing gate. Claims require source, recorded command output, or redacted runtime evidence. Status vocabulary is **DEPLOYED AND VERIFIED**, **AUTOMATED TEST VERIFIED**, **MANUALLY VERIFIED**, **FALLBACK**, **MANUAL-ONLY**, **PLANNED**, or **UNAVAILABLE**.

## P0 complete for CV submit

| Criterion | Status | Evidence |
|---|---|---|
| Salesforce DX project and 194-component deployment | DEPLOYED AND VERIFIED | Full validation `0Affj00000MUuuYCAT`: 194/194; exact quick deploy `0Affj00000MVQSzCAP`: 194/194 |
| Closed Won Flow, standard-object handoff, Assets, Tasks, Case/Queue | DEPLOYED AND VERIFIED | Runtime replay produced one Implementation, three Assets, six onboarding Tasks, and the routed `TrackingOps_Remediation` blocker Case |
| Deterministic validation and provider isolation | DEPLOYED AND VERIFIED | Core Fallback authoritative Fail and corrected Pass; `Evidence_At__c` is the freshness authority |
| Scope and timestamp authority | DEPLOYED AND VERIFIED | Immutable v1 scope fingerprints match across both runs; current scope is recomputed at validator persistence, go-live, remediation, and readiness reads; changed scope requires revalidation; five-minute future skew and stale/missing evidence controls are tested |
| Hard go-live gate | DEPLOYED AND VERIFIED | Forged/non-authoritative Live attempt rejected; Live succeeded only after Pass, resolved findings, required Tasks, review, and signoff |
| Human-approved idempotent remediation | DEPLOYED AND VERIFIED | Explicit server-owned approval created/reused exactly one recommendation, Case, and remediation Task; Task completion alone did not launch |
| Security and audit | DEPLOYED AND VERIFIED | Permission/FLS/server-ownership controls, future evidence/window, scope mutation, Asset mutation, immutable fingerprint, and 200-request bulk paths covered by the final 39-test run; recommendation, decision, and execution are separate |
| Apex verification | AUTOMATED TEST VERIFIED | Post-deploy `707fj00000rR2c0AAC`: 39/39 methods, zero failures; Tooling `05mfj000000eSGvAAM` |
| LWC verification | AUTOMATED TEST VERIFIED | 1 suite/12 Jest tests; 87.62% statements, 73.21% branches, 96% functions, 91.25% lines |
| Static analysis | AUTOMATED TEST VERIFIED | Focused Code Analyzer: 0 Critical, 0 High; 334 total, 311 Moderate, 23 Low |
| Reproducible setup and synthetic runtime | DEPLOYED AND VERIFIED | `SETUP.md`, `SYNTHETIC_RUNTIME_SEED.md`, and `CORE_FALLBACK_RUNBOOK.md` provide exact commands and verification pointers |
| Recruiter documentation and limitations | MANUALLY VERIFIED | README, architecture, demo, evidence, and limitation pages explicitly separate runtime from extensions |
| Source integrity checks | AUTOMATED TEST VERIFIED | Final source conversion and `git diff --check` passed; current source secret-pattern scan found no matches |

## P1 and stretch, not CV blockers

| Capability | Status | Boundary |
|---|---|---|
| Agentforce copilot and Agent Script source | UNAVAILABLE | `FUNCTIONALITY_NOT_ENABLED: [AgentforceAiAssist]`; design-only, no agent or tests |
| Prompt Builder | MANUAL-ONLY | No verified template, activation, or action |
| Salesforce Knowledge grounding | UNAVAILABLE | Knowledge endpoint/configuration unavailable; no grounding claim |
| Native Data 360 | MANUAL-ONLY | Native stream/DLO/DMO/insight path is designed, not configured or runtime-verified |
| Entitlements/Milestones | MANUAL-ONLY | Standard capability is unconfigured |
| Interactive Flow interview and screenshots | MANUAL-ONLY | Screen Flow metadata/server guard deployed and tested through services; LWC launches it and Jest verifies inputs/outcomes, but interactive screens were not manually captured |
| Rendered reports/dashboard | MANUAL-ONLY | Metadata is deployed; rendered populated evidence is not captured |
| Custom Lightning Type, Omni-Channel, Experience Cloud, Slack/MCP | PLANNED | Stretch only |

## Release gate

Controllable P0 items are evidenced. External P1 capabilities are prominently labeled and do not block the CV-submit target.

**READY FOR CV SUBMIT**

Remaining actions are optional P1/stretch evidence capture: manually exercise the Screen Flow, capture redacted screenshots, and enable/configure the unavailable external capabilities if desired.
