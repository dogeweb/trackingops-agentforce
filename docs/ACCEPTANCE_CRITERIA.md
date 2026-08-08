# TrackingOps acceptance criteria

Use this file as the release gate. A criterion is complete only when evidence exists in source, test output, org output, or a clearly referenced screenshot. Never mark an item complete from intention alone.

## P0: repository and reproducibility

- [ ] Repository is a valid Salesforce DX project at the root.
- [ ] `README.md` lets a recruiter understand the problem, solution, Salesforce products, and demo in under 60 seconds.
- [ ] `docs/SETUP.md` or equivalent gives reproducible prerequisites, org authorization, deployment, manual setup, seed, and test steps.
- [ ] No credentials, tokens, proprietary customer data, or unredacted org identifiers are committed.
- [ ] Synthetic data generation is deterministic and documented.
- [ ] `docs/ORG_CAPABILITY_MATRIX.md` distinguishes verified, unavailable, fallback, and manual-only features.
- [ ] `docs/EXECUTION_LOG.md` contains commands and honest results.

## P0: familiar Salesforce operating model

- [ ] Closed Won Opportunity handoff uses a record-triggered Flow.
- [ ] The Flow is idempotent and handles bulk updates.
- [ ] Opportunity Products determine the analytics scope.
- [ ] Account and Contacts provide commercial and stakeholder context.
- [ ] Assets represent deployed web/iOS/Android analytics instances.
- [ ] Cases represent implementation blockers using a dedicated record type.
- [ ] Queue/owner routing exists.
- [ ] Entitlement and Milestone behavior is implemented or precisely documented as a verified manual setup boundary.
- [ ] Salesforce Knowledge grounds implementation guidance.
- [ ] Tasks/Activities represent the onboarding work plan.
- [ ] Permission sets implement least privilege.
- [ ] TrackingOps Console, record pages, list views, reports, and dashboard exist.

## P0: domain logic

- [ ] `Implementation__c`, `Tracking_Requirement__c`, `Validation_Run__c`, `Validation_Finding__c`, and `Agent_Recommendation__c` have coherent relationships and field descriptions.
- [ ] Thresholds are externalized through Custom Metadata where practical.
- [ ] Apex validator is deterministic, bulk-safe, sharing-aware, and free of SOQL/DML in loops.
- [ ] No validation returns Pass when telemetry is absent or insufficient.
- [ ] Go-live cannot be set when hard prerequisites fail.
- [ ] The LumenCasa demo produces the two intended defects and then a passing revalidation after corrected data.

## P0: Data 360 / Data Cloud

Complete either A or B, with A strongly preferred.

### A. Verified Data 360 implementation

- [ ] Synthetic telemetry enters a verified Data Stream.
- [ ] A DLO is created.
- [ ] DLO fields are mapped to a DMO.
- [ ] The telemetry can be related to the correct Asset/implementation key.
- [ ] A Calculated Insight, Data Graph, or currently supported equivalent supplies at least count, freshness, duplicate rate, and property-validity evidence.
- [ ] Agentforce or Apex consumes verified Data 360-derived evidence.
- [ ] README and screenshots accurately show the implemented path.

### B. Explicit fallback

- [ ] Org limitation is documented with evidence.
- [ ] `CoreTelemetryProvider` and fallback object make the demo functional.
- [ ] All UI, docs, and tests label this as `Core Fallback`.
- [ ] Primary Data 360 architecture and exact manual implementation steps remain documented.
- [ ] No statement implies that fallback data came from Data 360.

## P0: Agentforce

- [ ] One internal Tracking Implementation Copilot exists.
- [ ] Agent instructions explicitly define scope, evidence requirements, approval rules, and failure behavior.
- [ ] At least one custom action is backed by Apex.
- [ ] At least one custom action is backed by Flow.
- [ ] At least one action uses Prompt Builder.
- [ ] Salesforce Knowledge is used for grounding.
- [ ] The agent names evidence sources/record IDs.
- [ ] The agent never invents a readiness score or observed event.
- [ ] Consequential writes require explicit user confirmation.
- [ ] A failed write returns an error/escalation, not a success message.
- [ ] Supported Agentforce source is stored in version control through Agentforce DX.
- [ ] At least eight evaluation cases exist, including two in Italian.

## P0: UX

- [ ] `trackingReadinessPanel` or equivalent uses SLDS.
- [ ] Loading, empty, stale, error, blocked, and success states exist.
- [ ] Evidence, affected platform, severity, and next action are visible.
- [ ] Approval and rejection are explicit and auditable.
- [ ] Keyboard and label accessibility are addressed.
- [ ] Jest tests cover primary rendering and interaction paths.

## P0: security and responsible AI

- [ ] Apex uses `with sharing` or `inherited sharing` deliberately.
- [ ] CRUD/FLS handling is present where required.
- [ ] No hard-coded IDs or secrets exist.
- [ ] Prompt injection in tracking-plan/Knowledge content is tested.
- [ ] Unauthorized write behavior is tested or documented with org evidence.
- [ ] Human approval is enforced in logic, not only stated in instructions.
- [ ] Recommendation, decision, and execution are separately auditable.
- [ ] `docs/RESPONSIBLE_AI.md` explains risks, controls, residual risk, and human decision rights.

## P0: verification

- [ ] Local format/lint checks pass.
- [ ] Apex tests pass in an authorized org when available.
- [ ] LWC Jest tests pass.
- [ ] Flow metadata validates/deploys.
- [ ] Agentforce tests pass where supported.
- [ ] Deploy preview or validation shows no unresolved component errors.
- [ ] Code Analyzer has no unresolved Critical/High issue, or every exception is justified.
- [ ] No test assertion was weakened merely to obtain green output.

## P0: recruiter and interview package

- [ ] README opening contains the one-sentence problem and solution.
- [ ] README lists recognizable Salesforce capabilities without becoming a keyword dump.
- [ ] Architecture diagram shows Sales Cloud → Platform/Service Cloud → Data 360 → Agentforce → human-approved action → metrics.
- [ ] Three-minute demo script is executable.
- [ ] One happy path and one controlled failure are captured.
- [ ] `docs/BUSINESS_CASE.md` labels baseline/targets as synthetic assumptions.
- [ ] `docs/12_WEEK_DEPLOYMENT_PLAN.md` covers Identify → Commit → Deploy → Consume.
- [ ] `docs/DEMO_SCRIPT.md`, `docs/SCREENSHOT_CHECKLIST.md`, and `docs/INTERVIEW_TALK_TRACK.md` exist.
- [ ] The project clearly connects to enterprise implementation experience without naming confidential customers or claiming employer sponsorship.

## P1: strong additions

- [ ] Case Milestones visibly track blocker SLA.
- [ ] Agent output uses a custom Lightning Type rather than plain text only.
- [ ] Dashboard includes recommendation acceptance and remediation cycle time.
- [ ] CI validates metadata and tests when repository secrets are available.
- [ ] Italian Knowledge content and utterances are included.
- [ ] Failure telemetry is observable and documented.

## P2: stretch only

- [ ] Omni-Channel routes blocker work.
- [ ] Experience Cloud exposes a controlled customer view.
- [ ] Hosted MCP or Slack integration exists.
- [ ] Continuous ingestion replaces demo batch loading.

## Release verdict format

The final audit must end with exactly one verdict:

- **READY TO SHOW**: all P0 criteria are evidenced; remaining issues are P1/P2 only.
- **CONDITIONALLY READY**: the local/repository story works but one clearly named org-only P0 dependency remains unavailable; the limitation is prominent and no false claim is made.
- **NOT READY**: one or more controllable P0 criteria remain incomplete.

List blockers by severity and give exact next actions.
