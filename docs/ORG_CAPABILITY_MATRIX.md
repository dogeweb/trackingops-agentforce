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
| Native Data 360 | MANUAL-ONLY | Data Cloud license assignments and standard Account/Contact stream definitions are visible; no TrackingOps stream, DLO, DMO, insight, or provider consumption is runtime-verified |
| Agentforce Builder / Agent Script generation | MANUALLY VERIFIED | On 2026-08-09 the supported CLI generated an internal one-topic agent spec and an `AiAuthoringBundle` probe. Setup confirms the assigned Agent Platform Builder permission set includes `Manage AI Agents`; idempotent assignment responses confirm Builder, Prompt Template User, and Data Cloud User are already assigned. The new Builder persisted and committed an isolated actionless smoke-test version as Inactive using the dedicated Agent User. No TrackingOps agent is published or active |
| Agentforce Apex readiness action | DEPLOYED AND VERIFIED | Deployed custom action is discoverable and returned the current corrected synthetic LumenCasa state as authoritative Pass/100/On Track/zero blockers/`Core Fallback`; it is not yet agent-bound |
| Agentforce publication / activation | PLANNED | CLI publication and activation commands are available. They have not been run; publication remains a separate explicit approval gate |
| Agentforce testing | MANUALLY VERIFIED | `sf agent test list` reached the org successfully and returned an empty list. The Agentforce Studio runner is available, but no TrackingOps evaluation exists or has passed |
| Prompt Builder | MANUAL-ONLY | Einstein Prompt Templates licensing is active and assigned, but no `GenAiPromptTemplate` metadata, activation, action, or runtime execution is verified |
| Salesforce Knowledge | UNAVAILABLE | Both `Knowledge__kav` and `KnowledgeArticleVersion` runtime queries are unsupported; no article or grounding claim |
| Entitlement/Milestones | MANUAL-ONLY | Standard capability unconfigured |
| Interactive Screen Flow/screenshots | MANUAL-ONLY | Metadata and server guard deployed/tested through services; interactive interview not manually captured |
| Custom Lightning Type, Omni-Channel, Experience Cloud, Slack/MCP | PLANNED | Stretch only |

The previous `FUNCTIONALITY_NOT_ENABLED: [AgentforceAiAssist]` blocker is resolved for generation. Visible licenses or metadata entities are still not treated as configured runtime evidence. The generated capability probe is disposable and must not be published. The Core Fallback and native Data 360 paths remain explicitly separate.
