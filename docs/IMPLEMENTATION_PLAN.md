# Accepted implementation plan

**Architecture accepted on 2026-08-07.** Local foundation, deterministic-validation, governed automation, read-only Lightning readiness-panel, and Reporting folder source are implemented but not deployed, compiled, or org-validated. Local LWC Jest passed; Apex/Flow runtime tests remain blocked. Native Data 360 and Agentforce design/evaluation contracts exist locally, but runtime telemetry and Agentforce implementation are blocked pending approved org verification; no Core Fallback has been selected.

## First thin vertical slice

**Closed Won → Implementation / Assets / Tasks → synthetic validation → deterministic Not Ready → confirmed blocker Case → report/dashboard evidence.**

1. A synthetic LumenCasa Opportunity has Web Analytics and Mobile Analytics Opportunity Products.
2. An idempotent, after-save Opportunity Flow reacts only to a transition to `Closed Won`.
3. It creates one `Implementation__c`, three Assets, and six onboarding Tasks, with database-backed idempotency keys.
4. Deterministic Apex validates approved tracking requirements through a normalized telemetry-provider interface.
5. The initial test fixture returns exactly two findings: Android `purchase_completed.order_value` missing (**Critical**) and Web `checkout_started` duplicate rate over threshold (**High**). It returns `Fail` / **Not Ready**; an open Critical finding wins over any numeric score.
6. A Screen Flow displays the current run and requires explicit Approve or Reject.
7. Approval calls an atomic Apex guard that rechecks freshness, finding state, permissions, and duplicate execution before creating one audit recommendation, one routed Implementation Blocker Case, one remediation Task, and setting Implementation health to `Blocked`.
8. Reports/dashboard evidence shows implementation health, failed validation, findings by severity/platform, open blocker Case, and remediation work.

This is architecture-complete but **not** P0 release-complete. It intentionally excludes Agentforce, Knowledge, Prompt Builder, Entitlements/Milestones, an LWC, the passing revalidation path, and an operational Data 360 provider.

## Dependency order

| Order | Unit | Source/build boundary | Gate |
|---|---|---|---|
| 0 | Local DX scaffold | Local files only | Root project at API 67.0 exists; no org mutation |
| 1 | Foundation model | Custom objects/fields, standard-object extensions, tabs, permission sets, queue/Case record type, config metadata | Standard-object-first source validates locally/at deploy preview |
| 2 | Deterministic contracts | Provider interface, test fake, validator, persistence service, approval execution guard, test factory | No SOQL/DML in loops; no `SeeAllData=true`; no false Pass |
| 3 | Closed Won Flow | After-save Opportunity Flow and fault paths | Bulk/idempotency tests prove one coherent handoff per Opportunity |
| 4 | Approval Flow | Screen Flow calling atomic Apex guard | Reject/stale/duplicate/unauthorized paths create no partial writes |
| 5 | Synthetic data and tests | Deterministic CRM, requirements, and two-defect telemetry fixture | Required initial Not Ready result is reproducible |
| 6 | Deploy validation and approved deployment | Org mutation requires explicit approval | Preview/validate succeeds before any deployment |
| 7 | Runtime evidence | Approved seed, Opportunity transition, validation, confirmation | Record/query evidence and screenshots redact org/user identifiers |
| 8 | Reports/dashboard | Deploy after schema; verify populated components | Shows blocked implementation and open work |
| 9 | Data 360 native gate | Manual-only Setup and supported access verification | Source → Data Stream → DLO → DMO → relationship → calculated evidence is proven |
| 10 | UX and AI layers | LWC, Agentforce, Knowledge, Prompt Builder | Proceed only after prior evidence and supported workflows exist |

## Model and deterministic boundary

Use Account, Contact, Opportunity, Product2, OpportunityLineItem, Asset, Task, Case, Queue, User, Report, and Dashboard. The minimum custom model remains:

- `Implementation__c` → Account and Opportunity
- `Tracking_Requirement__c` → Implementation and Asset
- `Validation_Run__c` → Implementation with unique `Execution_Id__c`
- `Validation_Finding__c` → Run, Implementation, Requirement, and Asset
- `Agent_Recommendation__c` → Implementation and Finding

Add Implementation/Finding lookups to Case and Task. Add Implementation lookup and Platform to Asset. Resolve queues and record types by developer name, never IDs.

Idempotency/concurrency keys: `Implementation.Source_Opportunity_Key__c`, `Asset.TrackingOps_Key__c`, `Task.TrackingOps_Task_Key__c`, `Case.TrackingOps_Remediation_Key__c`, and a recommendation execution key. Flow checks existing work; uniqueness is the concurrency backstop.

`TrackingPlanValidator` is a bulk-safe invocable facade. `ValidationService` compares normalized evidence; `ValidationPersistenceService` writes immutable runs/findings; `TelemetryEvidenceProviderFactory` selects an authorized provider. A test-only fake provider makes the fixture deterministic. `Data360TelemetryProvider` is withheld until a supported, consuming Data 360 access mechanism is verified. Do not create `Observed_Telemetry__c` or a Core provider unless native capability is proven blocked and that fallback is explicitly approved.

Thresholds are `TrackingOps_Config__mdt`: readiness 90, freshness 24 hours, duplicate warning/critical 2%/5%, minimum observed count 1, and human approval required. Missing telemetry is `Insufficient Evidence`, never Pass.

## Security and approval design

Flow owns orchestration, confirmation, rejection, and user-facing faults. Apex owns readiness arithmetic, persistence, stale-evidence checks, concurrency, and the approved remediation transaction. The Screen Flow passes a finding, displayed execution ID, explicit decision, action, and owner. The Apex guard re-evaluates all prerequisites immediately before DML; Case, Task, recommendation audit, and Implementation update commit atomically or roll back together.

Use deliberate `with sharing`/`inherited sharing`, CRUD/FLS enforcement and `Security.stripInaccessible` where applicable, least-privilege permission sets, synthetic data only, and no hard-coded IDs or secrets. A later validation rule/before-save guard owns the hard Live gate; Flow and LLMs never calculate or bypass readiness.

## Manual-only boundaries and deferred scope

| Capability | Decision |
|---|---|
| Data 360, Data Stream, DLO/DMO, Calculated Insight | Manual-only. Native path preferred; no fallback decision. |
| Agentforce / Agent Script | Manual-only. Do not hand-author generated metadata. |
| Prompt Builder and Knowledge | Manual-only. No template/article/grounding claim. |
| Entitlement/Milestones | Manual-only. Excluded from the thin slice. |
| Passing corrected telemetry, go-live gate, LWC | Follow the first Not Ready/remediation evidence. |
| Agentforce, Knowledge, Prompt Builder | Follow Data 360/provider and core controls; one internal copilot only. |

## Test and evidence gates

- Test complete pass, both intended defects, missing evidence, stale evidence, bulk inputs, idempotent persistence, rejected approval, duplicate approval, failed/unauthorized approval, and rollback without `SeeAllData=true`.
- Prove the Flow creates one Implementation, three Assets, and six Tasks; replay creates none.
- Prove the initial run creates one Critical and one High finding and is Not Ready.
- Prove Reject creates no Case/Task; Approve creates exactly one of each and an audit record.
- Do not call a report/dashboard implemented until it is populated in an approved org and captured by query/screenshot evidence.
- Do not claim Data 360, Agentforce, Knowledge, Prompt Builder, tests, or deployment success before exact evidence exists.

## Stop conditions

Stop and document rather than substitute when approval for local/org mutation is absent; Data 360 cannot provide consumable evidence and a fallback is unapproved; generated Agentforce source is unavailable; queue/record type dependencies are absent; confirmation is stale; a test needs `SeeAllData=true`; or any path would weaken an assertion, hard-code an identifier, expose a secret, or report partial DML as success.
