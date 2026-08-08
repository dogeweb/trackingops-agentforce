# Limitations and external dependencies

Populate from org and test evidence.

| Limitation/dependency | Status | Impact | Honest fallback or next action |
|---|---|---|---|
| No approved metadata deployment | open | Local foundation source is not org-validated; no runtime flow, fields, app, or permissions exist in the org | Approve deploy preview/validation, then deploy only after clean evidence |
| Apex compilation and tests | open | Validator and go-live gate source passed local conversion only; Apex semantics, CRUD/FLS, and test results are unproven | Approve deployment/validation, then run `TrackingPlanValidatorTest` without weakening assertions |
| Lightning panel compilation, placement, and accessibility | open | Local Jest passed, but no FlexiPage placement, org permission/isolation, LWC compilation, or dedicated accessibility result exists | Approve deployment/validation, observed record-page placement, and supported accessibility testing; do not enable approval controls until Flow guard is runtime-verified |
| Closed Won and remediation automation runtime | open | Local Flow/Apex source and authored tests passed conversion/XML only; action bindings, queue/record-type behavior, atomic rollback, bulk/fault behavior, permissions, and `System.runAs` evidence are unproven | Approve deploy validation; configure/retrieve queue; run `TrackingOpsAutomationTest` and governed Flow scenarios without weakening assertions |
| Report/dashboard metadata and runtime KPI evidence | manual-only | Only a report folder and composition manifest exist; reportability, custom report types, generated report/dashboard definitions, populated records, and KPI calculations are unverified | Deploy schema, verify in Report Builder, retrieve/review generated source, then validate with approved synthetic runtime data; no Data 360 or production KPI claim |
| TrackingOps Blockers queue | manual-only | Approved remediation cannot route until a queue is created/retrieved through a supported workflow | Preserve missing-queue fault; record exact manual workflow and evidence |
| Agentforce generation, testing, and publication | manual-only | Local spec/scenarios are not an agent, source bundle, actions, templates, Knowledge, evaluations, or publication; core/telemetry/approval dependencies are also incomplete | Follow stop gates in `docs/AGENTFORCE_BUILD_NOTES.md`; use only approved supported generation/retrieve/test/publish lifecycle |
| Data 360 activation/configuration | manual-only | Local CSV/mapping assets are proposed inputs only; native stream, mapping, aggregate, provider, and runtime validation remain blocked | Reconcile approved native output to `data/data360/trackingops-telemetry-mapping.yaml`; no fallback selected unless native blocker evidence and explicit approval |
| Entitlement/Milestones | manual-only | SLA visual may be P1/manual | Keep Case/Queue MVP and document configuration if enabled |
| Knowledge / Prompt Builder | manual-only | Local contracts do not create grounding or templates; injection/no-send controls have no operating evidence | Verify Setup access, synthetic content, schema/injection behavior, and supported source lifecycle first |
| Custom Lightning Type | deferred | Plain LWC/Screen Flow approval may be used | Implement after MVP when supported |
