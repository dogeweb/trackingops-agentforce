# Manual Salesforce org steps

Do not fill this from memory. Record only navigation and behavior observed in the target org or current official documentation.

For each step capture purpose, prerequisites, exact Setup navigation, values, screenshots/IDs, retrieval/export method, verification, rollback, and status.

## Current verified manual boundaries

These are deliberately **not** navigation instructions yet: Phase 0 established only API/tooling visibility and no Setup action was performed. Record exact navigation only after it is observed in the target org or verified against current official documentation.

| Boundary | Status | Required evidence before marking complete |
|---|---|---|
| TrackingOps Remediation queue | verified core; UI capture pending | Deployed `TrackingOps_Remediation` routed the verified blocker Case; capture redacted Setup/UI evidence |
| Case Implementation Blocker record type | verified core; UI capture pending | Governed runtime created the expected record type; capture redacted UI evidence |
| Deterministic validator / Live gate | verified core | Preserve Apex test and blocked-Live runtime evidence; Agentforce wiring remains separate |
| Closed Won and approved remediation Flows | core runtime verified; Screen UI unverified | Closed Won runtime and guarded Apex approval path are verified. Exercise the Screen Flow UI; create no Agentforce Flow action until a supported autolaunched facade preserves the same guard. |
| Tracking Readiness Panel placement | source implemented, org-unverified | Approved deployment, observed target-org record-page editor placement/activation, FLS/sharing evidence, accessible UI screenshot, and no-write approval-control verification |
| TrackingOps reports and dashboard | manual-only | Deploy/verify reportability and custom report types; follow the seven-report and dashboard manifest in `docs/REPORTING_BUILD_NOTES.md`; retrieve/review known-good definitions, validate with governed runtime data, and capture redacted populated evidence |
| Knowledge | unavailable | Resolve the observed REST `NOT_FOUND` boundary; capture enablement/channel/author/agent-reader evidence and article retrieval path |
| Entitlement/Milestones | manual-only | Entitlement process, milestone configuration, Case linkage, and rollback evidence |
| Data 360 | manual-only | Follow the proposed keys/mapping/reconciliation contract in `docs/DATA360_NATIVE_DESIGN.md`; capture observed/current-official navigation, workspace access, source → Data Stream → DLO → DMO → aggregate → consuming-provider evidence, latency, rollback, and redacted output |
| Agentforce / Prompt Builder | Agentforce generation unavailable; Prompt Builder manual-only | Enable the exact missing `AgentforceAiAssist` feature, verify Builder, create the bounded Prompt template, then follow `docs/AGENTFORCE_BUILD_NOTES.md`; capture generated/retrieved source, validation, mocked/live preview distinction, separate publication approval, and test evidence |

Observed next boundaries:

1. Enable `AgentforceAiAssist` for the org/user; PSL assignment alone did not resolve generation.
2. Create/activate the bounded Prompt Builder template and retrieve its supported metadata.
3. Enable/configure Knowledge and create reviewed synthetic internal articles; article publication requires approval.
4. Generate and validate exactly one Agent Script authoring bundle; preview first, then request separate publication/activation approval.
5. Configure Data Stream, DLO/DMO mapping, calculated insight/data graph, and segment.
6. Configure Path, Lightning pages, Reports/Dashboards, Entitlement/Milestones, and a custom Lightning Type when supported.
7. Assign permission sets and agent user.

Manual work never hides an incomplete feature. Mirror status in the capability matrix and feature ledger.
