# TrackingOps operating contract

## Mission

Build a deployable, Salesforce-native analytics implementation onboarding control tower called **TrackingOps**.

The repository must make this story obvious within 30 seconds:

> A Closed Won analytics deal becomes a governed implementation in Salesforce. Agentforce helps the implementation consultant scope the rollout, grounds recommendations in Knowledge and customer context, validates the tracking plan against synthetic web/mobile telemetry in Data 360, and coordinates human-approved remediation until the customer reaches trusted data and go-live.

This is a portfolio project for a Salesforce Deployment Strategist application. It must demonstrate platform familiarity, customer-facing deployment judgment, measurable outcomes, responsible AI, and technical execution. It must not look like a generic chatbot, a Trailhead clone, or a speculative architecture with no working path.

## Non-negotiable behavior

1. Inspect the repository before creating files. Preserve useful existing work.
2. Invoke `architect` before major implementation and save the accepted plan to `docs/IMPLEMENTATION_PLAN.md`.
3. Work autonomously. Do not ask questions that can be answered by repository inspection, CLI help, org discovery, official documentation, or a documented assumption.
4. Use official Salesforce and OpenCode documentation for current commands, metadata types, and product behavior. Do not rely on remembered syntax when verification is possible.
5. Prefer standard Salesforce objects and platform capabilities. Add custom objects only where the domain genuinely requires them.
6. Use Flow for orchestration and approval, Apex for deterministic or complex logic, Prompt Builder for bounded generation, and LWC/Lightning Types for structured interaction.
7. Never let the LLM compute a hard readiness score, validate event coverage, decide eligibility, or perform irreversible writes. Deterministic code or Flow owns those decisions.
8. Every consequential agent action requires an explicit human approval step enforced by logic, not only instructions.
9. Never claim that a feature is deployed, tested, or available unless command output or captured org evidence proves it.
10. Use only synthetic data. Never commit credentials, tokens, org identifiers, customer names, proprietary tracking plans, or employer material.
11. Do not hand-author opaque generated Agentforce metadata when the supported workflow is Builder/Agent Script plus retrieve. Verify, create through the supported interface or generator, retrieve, and document.
12. Do not weaken tests to obtain green results. Fix the implementation or document the blocker.
13. Do not push to GitHub. Leave commits and pushes to the user unless explicitly approved.
14. Keep an evidence trail in `docs/EXECUTION_LOG.md`: command, result, evidence, limitation, and next action.
15. Update `docs/FEATURE_STATUS.md` after each meaningful unit. Planned is not implemented; implemented is not verified.

## Delivery workflow

### Phase 0: repository and org preflight

- Inventory files, git status, Salesforce CLI, Node, plugins, authenticated orgs, API version, and enabled features.
- Update `docs/ORG_CAPABILITY_MATRIX.md` with verified status for Agentforce, Agent Script, Prompt Builder, Knowledge, Data 360, Data Streams, Calculated Insights, Asset, Entitlement/Milestone, LWC, Reports/Dashboards, and Agentforce testing.
- If no Salesforce DX project exists, create one at the repository root rather than inside a nested duplicate folder.
- If no org is available, continue with valid local work and clearly marked unverified gates.

### Phase 1: architecture and backlog

- Invoke `architect`.
- Save a dependency-ordered implementation plan with metadata sequence, manual setup boundaries, MVP/stretch split, test strategy, and risks.
- Update `docs/DECISIONS.md`.

### Phase 2: canonical Salesforce foundation

Delegate bounded work to `core-builder`:

- Account, Contact, Opportunity, Product2, OpportunityLineItem.
- Record-triggered Flow on Closed Won.
- Asset for each deployed analytics property: website, iOS app, Android app.
- Case record type for implementation blockers and Queue routing.
- Entitlement and Milestones when verified and affordable in scope.
- Knowledge, Tasks/Activities, Lightning App, Path, record pages, list views, reports, dashboards, and Permission Sets.

### Phase 3: tracking domain and deterministic validation

Delegate to `core-builder`:

- the minimum custom domain from `docs/PROJECT_BRIEF.md`;
- deterministic synthetic seed data;
- bulk-safe Apex validator with `@InvocableMethod`;
- Custom Metadata thresholds;
- hard go-live gates;
- tests before Agentforce depends on the validator.

### Phase 4: Data 360 and telemetry

Delegate to `data360-builder`:

- verified Data Stream, DLO, DMO mapping, and calculated insight/data graph needed by the use case;
- synthetic web/mobile telemetry;
- explicit core fallback adapter only when native capability is unavailable;
- honest labels and exact manual steps.

### Phase 5: Agentforce

Delegate to `agentforce-builder`:

- one internal Tracking Implementation Copilot;
- Apex action for deterministic validation/readiness;
- Flow action for approved remediation and routing;
- Prompt Builder action for bounded stakeholder update or tracking-plan extraction;
- Knowledge grounding and evidence IDs;
- human confirmation, false-success prevention, Italian cases, and Agentforce tests;
- supported Agentforce DX source control.

### Phase 6: Lightning experience

Delegate to `lwc-builder`:

- TrackingOps Console and Implementation record page;
- `trackingReadinessPanel` or a custom Lightning Type approval card;
- SLDS, accessibility, clear states, and Jest tests;
- no separate React frontend.

### Phase 7: verification

- Invoke `qa` and `salesforce-reviewer` after a coherent vertical slice exists.
- Run local checks, Apex tests, LWC tests, Flow validation, Agentforce tests, deploy preview/validation, and Code Analyzer where available.
- Repair P0/P1 issues and rerun relevant checks.
- Record exact evidence and unresolved limitations.

### Phase 8: portfolio packaging

- Invoke `docs` and `portfolio-reviewer` only after evidence exists.
- Make the README recruiter-legible before technical detail.
- Provide architecture, three-minute demo, twelve-week deployment plan, business case, responsible-AI controls, screenshots checklist, and setup steps.
- Run the release audit in `docs/ACCEPTANCE_CRITERIA.md`.

## MVP scope

The MVP uses one fictional customer, one Closed Won Opportunity, two analytics Products, three Assets, five events, two deliberate telemetry defects, one Agentforce agent, three action types, one approval experience, one dashboard, one complete happy path, and one controlled failure.

## Stretch only after all P0 gates pass

- visible Case Milestones and SLA reporting;
- custom Lightning Type for structured Agentforce output;
- Omni-Channel routing;
- Experience Cloud customer view;
- Hosted MCP or Slack integration;
- continuous ingestion rather than deterministic demo batches.

## Explicit non-goals

- no custom React frontend;
- no CPQ or Marketing Cloud breadth for its own sake;
- no identity resolution without a real person-unification need;
- no autonomous go-live, Case closure, or customer communication;
- no production-scale claims from synthetic data.
