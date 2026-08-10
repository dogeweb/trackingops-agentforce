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
| Agentforce | DX generation capability | MANUALLY VERIFIED | Supported internal agent-spec and `AiAuthoringBundle` generation succeeded on 2026-08-09; the prior `AgentforceAiAssist` blocker no longer applies |
| Agentforce | Read-only latest-readiness facade | DEPLOYED AND VERIFIED | Exact deployment `0Affj00000MVoAMCA1`; post-deploy 49/49; custom action schema is discoverable. A read-only LumenCasa invocation returned authoritative corrected Pass/100/On Track/zero blockers/`Core Fallback`. It is not yet bound to an active Agentforce conversation. |
| Agentforce | Confirmed-remediation execute facade | AUTOMATED TEST VERIFIED | Class is deployed and its authorization, tamper, stale, success, committed-ID, and idempotency paths passed post-deploy tests. It remains unbound; class access is absent from Admin/Consultant, and the existing Screen Flow/service remains the only approved write interface |
| Agentforce | TrackingOps Implementation Copilot DX source | MANUALLY VERIFIED | Supported CLI generated the correctly named one-topic `AiAuthoringBundle`. Agent Script compilation passed after one YAML-block formatting failure and repair, and the final read-only instruction revision passed a second supported validation. No custom actions are bound |
| Agentforce | Dedicated runtime identity | MANUALLY VERIFIED | After approved deactivation of the non-owning break-glass admin, the supported CLI created exactly one active `Einstein Agent User`-profile runtime identity with only Salesforce-required baseline permission sets. It is not System Administrator, has no TrackingOps remediation permission, and owns no Bot/version/channel/integration. |
| Agentforce | Builder provisioning smoke test | MANUALLY VERIFIED | The initial new-user attempt was rejected at the org user limit. After the dedicated runtime identity was created, Builder created and committed exactly one separate no-action/no-channel smoke-test version as Inactive. It includes only generated fallback scaffolding; it is not the TrackingOps copilot. |
| Agentforce | Inactive technical publication for test generation | MANUALLY VERIFIED | Builder persisted and committed an inactive Version 1 of `TrackingOps Implementation Copilot` with no custom action, channel, data, connection, or Knowledge binding. Supported retrieve succeeded; no activation or test exists. |
| Agentforce | Read-only readiness binding | PLANNED | The facade is deployed and discoverable, but no active Agentforce binding or conversation is evidenced. Remediation remains unbound. |
| Agentforce | Activation, live preview, runtime confirmation, release | PLANNED | Not run. Activation/release remains blocked by deployed/discoverable read action, action binding, evaluations, and confirmation/execution-identity proof; generated source is not an implemented agent |
| Agentforce | Agentforce Studio 12-case specification/tests | PLANNED | Three-Italian/12-case prose design is updated. Supported NGT generation returned `NoAgentsFoundError` because no published agent definition exists; no YAML metadata was fabricated and no test exists or passed |
| Prompt Builder | Template/action | MANUAL-ONLY | Prompt Template licensing is active/assigned, but no verified template, activation, or action exists |
| Knowledge | Grounding articles | UNAVAILABLE | Knowledge configuration/endpoint unavailable |
| Service | Entitlements/Milestones | MANUAL-ONLY | Unconfigured standard capability |
| Reporting | Reports/dashboard metadata | DEPLOYED AND VERIFIED | Metadata deployed; rendered populated results not manually captured |
| Documentation | README/setup/demo/evidence | MANUALLY VERIFIED | Reconciled to the verified-core and read-only-readiness release boundary |
| Stretch | Custom Lightning Type, Omni-Channel, Experience Cloud, Slack/MCP | PLANNED | Outside the current release boundary |

## Release verdict

**READY FOR RELEASE OF THE VERIFIED CORE AND READ-ONLY READINESS SURFACE.** Active Agentforce binding, write actions, runtime conversation, and supported evaluations remain outside the verified release. See [`docs/RELEASE_CRITERIA.md`](RELEASE_CRITERIA.md).
