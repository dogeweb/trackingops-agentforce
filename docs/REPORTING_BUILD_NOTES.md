# Local reporting build notes

> Historical build note. Current verified status is maintained in docs/FEATURE_STATUS.md and docs/DEPLOYMENT_EVIDENCE.md.

## Scope and evidence boundary

This is a **local-only reporting design increment**. `force-app/main/default/reports/TrackingOps.reportFolder-meta.xml` is the only report metadata authored. It creates the intended standard report folder; it contains no report results, report definitions, dashboard, dashboard components, runtime values, or production claims.

No local report definition was authored because the current source has never been deployed or retrieved from an org and does not contain known-good report or custom-report-type metadata. In particular, the custom objects do not currently declare `enableReports`; report-type availability and relationship field tokens must be confirmed in the target org after schema deployment. Hand-authoring report or dashboard XML now would risk an invalid report type, relationship token, filter syntax, or dashboard component schema.

No Data 360 (formerly Data Cloud) metric is represented. Native Data 360 consumption is still manual-only, and no Data Stream/DLO/DMO/Calculated Insight output exists. The deployed and verified synthetic runtime path is explicitly labeled `Core Fallback`.

## Report assembly manifest (manual after approved schema deployment)

Create the following reports in the **TrackingOps** folder only after the objects, fields, Case record type, and reportability settings are deployed and verified in the report builder. These are templates for an empty future org; they do not imply the reports are populated or that any KPI has a measured value.

| P0/P1 KPI report label | Intended base/report type | Grouping, filters, and source fields | Current boundary |
|---|---|---|---|
| **P0 — Implementations by Status and Health** | `Implementation__c` | Group by `Status__c`, then `Health__c`; display `Name`, `Target_Go_Live__c`, `Readiness_Score__c`, `Critical_Findings__c`, `Last_Validation_At__c`, `Telemetry_Mode__c`. | All selected fields exist locally, but reportability and the generated report type are unverified. `Telemetry_Mode__c` identifies the configured source mode; it is not evidence that native telemetry exists. |
| **P0 — Implementations at Risk of Target Go-Live** | `Implementation__c` | Filter to non-`Live` implementations whose `Target_Go_Live__c` is within the agreed reporting horizon or overdue; group by `Health__c`; display the status, target date, readiness, critical findings, and consultant. | The reporting horizon and an at-risk formula are not defined in source. Configure the relative-date filter/formula manually and document it. No runtime date assessment exists yet. |
| **P0 — Validation Pass/Fail Trend** | `Validation_Run__c` | Group `Completed_At__c` by reporting period and `Overall_Status__c`; display `Coverage_Percent__c`, `Duplicate_Rate__c`, `Freshness_Minutes__c`, `Telemetry_Source__c`, and `Execution_Id__c`. | Runs are immutable only when the validator is deployed and called. No native Data 360 output or validation run exists. Treat `Telemetry_Source__c` as a stored run label, not proof of Data 360. |
| **P0 — Open Blockers by Severity, Platform, and Age** | `Case` with `Validation_Finding__c` and affected `Asset__c` through a verified custom report type | Filter to the Implementation Blocker record type and open Cases; group by finding `Severity__c` and Asset `Platform__c`; calculate age from Case `CreatedDate`; include Case number, status, owner, finding, and implementation. | Requires the manual Case record-type confirmation plus a verified relationship report type. Platform is only on `Asset.Platform__c`; it is not a direct Case or finding field. Entitlement/Milestone/SLA fields remain manual-only. |
| **P0 — Tracking Coverage and Readiness** | `Validation_Run__c` with `Implementation__c`, or a verified implementation-to-run custom report type | Display/group by implementation and validation status; show run `Coverage_Percent__c` with implementation `Readiness_Score__c`, `Critical_Findings__c`, and `Last_Validation_At__c`. | There is no persisted “latest validation coverage” field on `Implementation__c` and no current latest-run marker. The report builder must verify relationship availability and ensure the dashboard does not aggregate historical runs as though each were current. |
| **P0 — Time to First Valid Event** | `Implementation__c` | Display/group `Time_to_First_Valid_Event_Hours__c` by status, health, and target-go-live period. | The field exists, but no Flow/Apex currently calculates or populates it. Any median/average requires runtime values and a report summary configuration. |
| **P1 — Recommendation Decision and Approval Rate** | `Agent_Recommendation__c` | Group by `Decision__c`; display `Requires_Approval__c`, `Decided_At__c`, `Execution_Status__c`, and implementation/finding. Calculate approval rate only from decided recommendations using a verified summary formula or dashboard metric. | The approval Flow and atomic execution guard do not exist. There are no recommendation records; do not treat Pending as a decision or claim an approval rate. |
| **P1 — Remediation Cycle Time** | `Case` with related finding/recommendation relationships only if verified | Calculate elapsed time from blocker Case `CreatedDate` to `ClosedDate`; optionally segment by finding severity/platform and Case owner. | Case creation/routing and remediation Task creation are not built. There is no direct Case-to-recommendation link and no persisted finding-to-validated-remediation timestamp, so an end-to-end finding-to-revalidation KPI is not currently reportable without later schema/automation. |

## Executive dashboard composition manifest (manual-only)

Do **not** deploy or hand-author a dashboard in this increment. After the seven report templates above are saved and verified in the target org, assemble **TrackingOps Executive Readiness** in the TrackingOps dashboard folder with only these components:

1. **Implementation health and status** — stacked bar from *P0 — Implementations by Status and Health*; intervention is any `At Risk` or `Blocked` segment.
2. **Latest validation status** — status trend/table from *P0 — Validation Pass/Fail Trend*; label it **validation-run history**, not latest-per-implementation, until a latest-run-safe report is verified.
3. **Open blockers** — grouped table/bar from *P0 — Open Blockers by Severity, Platform, and Age*; intervention is open Critical/High work or aged blockers.
4. **Readiness and coverage** — table from *P0 — Tracking Coverage and Readiness*; do not average historical run coverage as a current implementation score.
5. **Time to value** — metric/table from *P0 — Time to First Valid Event*; render no value when the automation-owned field is blank.

Add recommendation decision/approval and remediation cycle-time components only after the P1 reports have valid runtime records. Add entitlement/milestone SLA components only if the manual Service Cloud configuration is enabled and its report fields are verified.

## Missing fields, later automation, and data dependencies

| KPI/input | What exists locally | What is missing or deferred |
|---|---|---|
| Status, health, target-go-live, readiness, critical finding count | `Implementation__c` fields | Closed Won Flow and validation persistence must create/update records; no records exist. |
| Validation status, coverage, duplicate rate, freshness, telemetry source | `Validation_Run__c` fields | The synthetic **Core Fallback** provider and validator execution are deployed and verified. Native Data 360 remains manual-only/unverified; `Telemetry_Source__c` and `Evidence_At__c` must retain the actual evidence source and observed-time semantics. |
| Blocker severity/platform/age | Finding severity, Asset platform, standard Case created/closed dates | Approval Flow/Apex guard, routed Case, verified cross-object report type, and populated records. |
| Time to first valid event | `Implementation__c.Time_to_First_Valid_Event_Hours__c` | Deterministic calculation/population owner is not implemented. |
| Recommendation approval rate | Recommendation decision, decision time, execution status fields | Approval Flow/guard, recommendation runtime records, and a verified denominator/summary formula. |
| Remediation cycle time | Standard Case created/closed dates; Case-to-finding lookup | Case/Task automation, a direct recommendation link or validated timestamp model for end-to-end remediation, and populated data. |
| SLA compliance | None in this source increment | Entitlement/Milestone process and fields are manual-only. |

The fixture anchor and LumenCasa values in `docs/SYNTHETIC_DATA_SPEC.md` are synthetic input assumptions only. They are not report data and must not be presented as measured performance.

## Required next verification

1. With explicit approval, deploy/validate the foundation schema and confirm reportability for each custom object.
2. Create or retrieve the required custom report types through the supported report builder workflow; retrieve and review their source before versioning any generated report definitions.
3. Build and test the Closed Won, validation, and approval automations so the reports have governed source records.
4. Save reports in the TrackingOps folder, retrieve the known-good report/dashboard metadata, then add it to source and validate it before claiming dashboard evidence.
