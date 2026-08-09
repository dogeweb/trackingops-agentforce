# Salesforce org capability matrix

| Capability | Status | Verified boundary |
|---|---|---|
| Salesforce DX project/deployment | DEPLOYED AND VERIFIED | Full validation 194/194; exact quick deploy 194/194 |
| Closed Won Flow | DEPLOYED AND VERIFIED | Runtime created one Implementation, three Assets, and six onboarding Tasks; replay idempotent |
| Apex deterministic validation | DEPLOYED AND VERIFIED | Core Fallback Fail and corrected Pass replay; immutable scope fingerprint, shared timestamp policy, and hard gate enforced |
| Case/Queue/Task remediation | DEPLOYED AND VERIFIED | One approved, idempotent `Implementation_Blocker` Case routed to `TrackingOps_Remediation` and one remediation Task |
| Permission Sets, CRUD/FLS, server ownership | DEPLOYED AND VERIFIED | Final 39-test run covers forged writes, future evidence/window, scope mutation/revalidation, Asset mutation, immutable fingerprint, and 200-request bulk behavior |
| LWC readiness panel | DEPLOYED AND VERIFIED | Deployed read-only panel recomputes current scope; Jest passed 1 suite/12 tests |
| Reports/Dashboards metadata | DEPLOYED AND VERIFIED | Metadata deployed; populated rendered output not manually captured |
| CoreTelemetryProvider / Observed_Telemetry__c | FALLBACK | Synthetic Core Fallback runtime is deployed and verified |
| Native Data 360 | MANUAL-ONLY | Design exists; native stream, DLO, DMO, insight, and provider consumption unverified |
| Agentforce Builder / Agent Script | UNAVAILABLE | Supported generation returned `FUNCTIONALITY_NOT_ENABLED: [AgentforceAiAssist]`; no agent source exists |
| Agentforce testing | UNAVAILABLE | No agent and no supported test definitions |
| Prompt Builder | MANUAL-ONLY | No verified template, activation, or action |
| Salesforce Knowledge | UNAVAILABLE | Knowledge configuration/grounding unavailable |
| Entitlement/Milestones | MANUAL-ONLY | Standard capability unconfigured |
| Interactive Screen Flow/screenshots | MANUAL-ONLY | Metadata and server guard deployed/tested through services; interactive interview not manually captured |
| Custom Lightning Type, Omni-Channel, Experience Cloud, Slack/MCP | PLANNED | Stretch only |

Visible licenses or metadata entities are not treated as configured feature evidence. The Core Fallback and native Data 360 paths remain explicitly separate.
