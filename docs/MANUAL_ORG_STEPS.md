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
| Agentforce / Prompt Builder | Agentforce generation available; runtime unavailable; Prompt Builder manual-only | Current one-topic source exists and had a compilation checkpoint before later instruction edits. Validate/deploy the read-only facade only after approval, bind no write action, and separate inactive test-only publication from later activation/release. Capture generated/retrieved source and test evidence without claiming runtime |

Observed next boundaries:

1. Check-only validate the repaired read facade and Agent User FLS; deployment requires separate approval.
2. Verify the read action is discoverable, bind only that action through supported tooling, and validate the current Agent Script revision.
3. If required for test generation, request an inactive/test-only technical publication and retrieve/review its generated metadata. Do not activate it.
4. Generate supported Agentforce Studio tests, then keep activation/release as a later approval gate.
5. Create/activate the bounded Prompt Builder template only as optional later scope and retrieve its supported metadata.
6. Enable/configure Knowledge only as optional later scope and create reviewed synthetic internal articles; article publication requires approval.
7. Configure Data Stream, DLO/DMO mapping, calculated insight/data graph, and segment.
8. Configure Path, Lightning pages, Reports/Dashboards, Entitlement/Milestones, and a custom Lightning Type when supported.
9. Assign permission sets and agent user only after effective-access review.

Manual work never hides an incomplete feature. Mirror status in the capability matrix and feature ledger.
