# Manual Salesforce org steps

Do not fill this from memory. Record only navigation and behavior observed in the target org or current official documentation.

For each step capture purpose, prerequisites, exact Setup navigation, values, screenshots/IDs, retrieval/export method, verification, rollback, and status.

## Current verified manual boundaries

These are deliberately **not** navigation instructions yet: Phase 0 established only API/tooling visibility and no Setup action was performed. Record exact navigation only after it is observed in the target org or verified against current official documentation.

| Boundary | Status | Required evidence before marking complete |
|---|---|---|
| TrackingOps Blockers queue | manual-only | Supported create/retrieve workflow, queue developer name, supported Case membership, rollback, and redacted verification query/screenshot |
| Case Implementation Blocker record type | source implemented, org-unverified | Approved deploy validation of the `Support` business-process dependency and redacted record type evidence |
| Deterministic validator / Live gate | source implemented, org-unverified | Approved deployment, Apex compilation/test result, validation-rule formula result, and redacted blocked-Live scenario |
| Closed Won and approved remediation Flows | source implemented, org-unverified | Approved deploy validation; observed Flow Builder action bindings/fault paths; Queue setup; redacted bulk/replay/reject/stale/resolved/missing-queue/committed-success evidence |
| Tracking Readiness Panel placement | source implemented, org-unverified | Approved deployment, observed target-org record-page editor placement/activation, FLS/sharing evidence, accessible UI screenshot, and no-write approval-control verification |
| TrackingOps reports and dashboard | manual-only | Deploy/verify reportability and custom report types; follow the seven-report and dashboard manifest in `docs/REPORTING_BUILD_NOTES.md`; retrieve/review known-good definitions, validate with governed runtime data, and capture redacted populated evidence |
| Knowledge | manual-only | Enablement/channel/author permission evidence and article retrieval path |
| Entitlement/Milestones | manual-only | Entitlement process, milestone configuration, Case linkage, and rollback evidence |
| Data 360 | manual-only | Follow the proposed keys/mapping/reconciliation contract in `docs/DATA360_NATIVE_DESIGN.md`; capture observed/current-official navigation, workspace access, source → Data Stream → DLO → DMO → aggregate → consuming-provider evidence, latency, rollback, and redacted output |
| Agentforce / Prompt Builder | manual-only | Follow `docs/AGENTFORCE_BUILD_NOTES.md`, `docs/AGENTFORCE_MANUAL_BUILD_SPEC.md`, and `docs/PROMPT_BUILDER_DESIGN.md`; capture approved supported generation/Builder, permission, retrieval/review, validation, test, and publication evidence |

Likely boundaries:

1. Enable/prepare Data 360 and Einstein/Agentforce.
2. Configure and publish the Agentforce agent through the supported workflow.
3. Create/activate Prompt Builder templates.
4. Enable/configure Knowledge.
5. Configure Data Stream, DLO/DMO mapping, calculated insight/data graph, and segment.
6. Configure Path, Lightning pages, Reports/Dashboards, Entitlement/Milestones, custom Lightning Type, and the TrackingOps Blockers queue when metadata automation is unreliable.
7. Assign permission sets and agent user.

Manual work never hides an incomplete feature. Mirror status in the capability matrix and feature ledger.
