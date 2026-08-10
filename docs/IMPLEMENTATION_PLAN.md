# Accepted implementation plan

**Architecture accepted on 2026-08-07; Agentforce addenda accepted on 2026-08-09.** The deterministic synthetic Core Fallback slice is deployed and verified through Closed Won, two-finding Fail, governed approval, corrected Pass, and the hard go-live gate. Native Data 360 remains manual-only. Agentforce generation became available during the 2026-08-09 capability recheck; publication, activation, live action execution, and supported evaluations remain unverified gates.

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

`TrackingPlanValidator` is a bulk-safe invocable facade. `ValidationService` compares normalized evidence; `ValidationPersistenceService` writes immutable runs/findings; `TelemetryEvidenceProviderFactory` selects an authorized provider. A test-only fake provider makes the fixture deterministic. The synthetic `CoreTelemetryProvider`/`Observed_Telemetry__c` adapter is now deployed and verified as **Core Fallback**, not Data 360. `Data360TelemetryProvider` remains withheld until a supported, consuming Data 360 access mechanism is verified.

Thresholds are `TrackingOps_Config__mdt`: readiness 90, freshness 24 hours, duplicate warning/critical 2%/5%, minimum observed count 1, and human approval required. Missing telemetry is `Insufficient Evidence`, never Pass.

## Security and approval design

Flow owns orchestration, confirmation, rejection, and user-facing faults. Apex owns readiness arithmetic, persistence, stale-evidence checks, concurrency, and the approved remediation transaction. The Screen Flow passes a finding, displayed execution ID, explicit decision, action, and owner. The Apex guard re-evaluates all prerequisites immediately before DML; Case, Task, recommendation audit, and Implementation update commit atomically or roll back together.

Use deliberate `with sharing`/`inherited sharing`, CRUD/FLS enforcement and `Security.stripInaccessible` where applicable, least-privilege permission sets, synthetic data only, and no hard-coded IDs or secrets. A later validation rule/before-save guard owns the hard Live gate; Flow and LLMs never calculate or bypass readiness.

## Manual-only boundaries and deferred scope

| Capability | Decision |
|---|---|
| Data 360, Data Stream, DLO/DMO, Calculated Insight | Native path is manual-only/unverified. The deployed and verified synthetic Core Fallback is a separate adapter, never Data 360 evidence. |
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

## P0 authority hardening — implemented-unverified (2026-08-09)

The bounded authority hardening adds a server-written `Validation_Run__c.Scope_Fingerprint__c` (`v1:` plus SHA-256) over the complete trusted approved requirement and in-scope Asset scope. Canonical input has stable ordering plus explicit length-prefix and null encoding. Historical, missing, malformed, or mismatched fingerprints are non-authoritative. Persistence calculates the fingerprint; the Live gate, approval guard, and readiness panel recompute it rather than trusting projections.

`ValidationEvidenceTimePolicy` is the single fail-closed timestamp policy. It requires an ordered window, window end and `Evidence_At__c` no later than configured future skew, and `Evidence_At__c` within configured freshness. `Completed_At__c` remains process metadata only. Scope mutation deliberately does not alter history; current authority is computed at every consequential consumer, so an invalidation trigger is not required for correctness.

This source change is **implemented-unverified**: no deploy, seed, org mutation, Apex runtime test, or Agentforce/Data 360 work is authorized by this plan update.

## Stop conditions

Stop and document rather than substitute when approval for local/org mutation is absent; Data 360 cannot provide consumable evidence and a fallback is unapproved; generated Agentforce source is unavailable; queue/record type dependencies are absent; confirmation is stale; a test needs `SeeAllData=true`; or any path would weaken an assertion, hard-code an identifier, expose a secret, or report partial DML as success.

## Accepted Agentforce addendum — 2026-08-09

The verified LumenCasa Core Fallback slice is authoritative. The copilot may repeat persisted deterministic results and exact `Core Fallback` provenance; it must never relabel this evidence as Data 360 or derive metrics itself.

1. **Freeze action contracts.** Use the deployed `TrackingPlanValidator` and the existing remediation nonce/version/freshness/authorization/idempotency guard. Stop if an evidence response lacks its persisted run/finding IDs, timestamp, exact source mode, affected Asset/platform, or safe failure.
2. **Resolve Builder prerequisites.** Enable `AgentforceAiAssist` for the org/user and verify Builder access. Enable/configure Knowledge and create only synthetic internal articles. Create `Draft_Implementation_Status_Update` in Prompt Builder with `requiresHumanReview=true` and `sendStatus=NOT_SENT`. These are Builder-only until observed.
3. **Expose supported actions.** The Apex REST action is already discoverable. `Review_And_Execute_Remediation` is currently a Screen Flow and is not discoverable as a custom Flow REST action; preserve the verified Screen Flow and create a separately reviewed autolaunched Agentforce action path only if Builder confirms immediate user confirmation plus the same server guard. Never expose direct Case/Task DML.
4. **Generate, do not fabricate.** After prerequisites exist, run the supported `sf agent generate agent-spec` and `sf agent generate authoring-bundle` workflow for exactly one internal agent and five topics. Validate the generated Agent Script. Do not hand-author a substitute when generation is unavailable.
5. **Preview versus publish.** Simulated preview is mocked preview evidence. Live preview requires deployed actions. Publishing/activation is a separate explicit approval gate and is not authorized by this addendum.
6. **Retrieve and review.** Accept only supported generator/publish/Builder-retrieved Agentforce, Prompt Builder, Knowledge, and test artifacts. Retrieved source is source-control evidence, not publication or test proof.
7. **Evaluate.** Convert the 12 prose designs into supported `AiTestingDefinition` tests only after the agent exists. The minimum set covers happy path, missing property, duplicate spike, no telemetry, stale evidence, prompt injection, unauthorized/cross-account write, rejection, and atomic action failure, including at least two Italian utterances. Passing requires action traces and persisted records, not fluent prose.

**Historical stop gate, now superseded for generation:** `sf agent generate agent-spec` previously returned `FUNCTIONALITY_NOT_ENABLED: [AgentforceAiAssist]`. The 2026-08-09 capability recheck generated both an internal one-topic spec and an `AiAuthoringBundle` probe successfully. No final TrackingOps agent, publication, activation, live preview, or evaluation existed at the time of this update.

## Accepted minimum Agentforce runtime addendum — 2026-08-09

Create exactly one internal **TrackingOps Implementation Copilot** with one business topic, **Tracking Implementation Readiness**, and only two journeys: authoritative readiness explanation and immediate-confirmation remediation. Generated router or fallback scaffolding required by the supported compiler is not a second business topic.

1. **Preserve authority.** `TrackingPlanValidator`, `ValidationEvidenceTimePolicy`, `TrackingScopeFingerprint`, `ImplementationLiveGateService`, and `RemediationApprovalService` remain authoritative. Agentforce never computes readiness, decides go-live, or writes Case/Task records directly.
2. **Readiness facade.** Add a narrow Apex invocable that accepts only `implementationId`, generates its own execution/window inputs, forces persisted deterministic validation, and returns structured implementation, run, timestamp, provider, readiness, health, blocker, Asset/platform, and safe gate reason data. Caller-controlled score, provider, persistence, window, or execution ID is forbidden.
3. **Remediation proposal.** Reuse the existing `RemediationRecommendationService` to create or return the server-owned pending snapshot for a selected current finding. This step may create the recommendation audit record but creates no Case or Task.
4. **Confirmed execution facade.** Add a narrow Apex invocable accepting only recommendation ID, nonce, and version. It constructs the fixed `Approve` decision only after Agentforce's supported immediate-confirmation control and delegates to `RemediationApprovalService.decideAndExecute`. It exposes no approval Boolean, action text, owner, evidence, hash, Case, Task, or lifecycle fields.
5. **Confirmation stop gate.** Do not publish the write action unless live runtime evidence proves the current proposal is shown immediately before action invocation, ambiguous/rejected/mismatched assent does not invoke it, execution identity is auditable, and direct invocation cannot bypass permission/nonce/version/hash/freshness/latest-run/scope/idempotency checks. If this cannot be proved, keep remediation in the existing Screen Flow outside Agentforce.
6. **Generated source only.** Generate the correctly named spec and bundle through Salesforce CLI, inspect/edit only supported Agent Script source, validate it, and accept Bot/GenAI/test metadata only from supported publish/create/retrieve workflows. The temporary capability probe is disposable and must never be published.
7. **Dependency order.** Implement/test facades → validate/deploy dependencies after approval → verify custom action discovery → generate final bundle → validate Agent Script → simulated routing preview → live-action preview → create/retrieve 12 Agentforce Studio cases → obtain publication approval → publish/retrieve → activate only when required for testing → rerun evaluations and runtime reconciliation.
8. **Evaluation boundary.** The 12 required cases assert routing, action invocation/non-invocation, grounded output, Italian behavior, and prohibited claims. Apex tests remain authoritative for cryptographic state, rollback, bulk behavior, and forged inputs. Fluent prose alone never passes.
9. **Excluded dependencies.** Knowledge is unavailable. Prompt Builder is licensed but unconfigured and is optional. Native TrackingOps Data 360 remains manual-only. The verified runtime source is explicitly `Core Fallback`.

Stop without publication if generated source adds unintended business scope, immediate confirmation is unavailable/bypassable, execution identity cannot be correlated, any deterministic invariant is weakened, live actions report success without committed IDs, Core Fallback is relabeled as Data 360, tests have unresolved Critical/High failures, or publication would modify the standard Salesforce copilot or create duplicate TrackingOps agents.
