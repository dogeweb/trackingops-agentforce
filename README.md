# TrackingOps

**Salesforce-native analytics onboarding and remediation control tower.**

TrackingOps turns a Closed Won analytics sale into a governed implementation, validates synthetic telemetry with deterministic Salesforce logic, routes approved remediation, and prevents go-live until the evidence and work gates pass.

`Closed Won → Implementation → Assets → Tracking Validation → Human-approved Remediation → Go-live`

## 30-second demo

1. Change the synthetic **LumenCasa Italia S.p.A.** Opportunity to Closed Won.
2. Show the Flow-created Implementation, three web/iOS/Android Assets, five approved requirements, and six onboarding Tasks.
3. Run the Core Fallback validator. It returns 71.43% and two findings: Android `purchase_completed` is missing `order_value`, and Web `checkout_started` has a 3% duplicate spike.
4. Attempt Live and show the hard gate reject it.
5. Explicitly approve remediation. Salesforce creates or reuses one queue-routed Implementation Blocker Case and one remediation Task.
6. Complete the remediation work, load corrected synthetic evidence, revalidate to 100%, complete the six required onboarding Tasks, record review/signoff, and show Live.

The executable demo uses **Core Fallback**, not Data 360 and not Agentforce. See [`docs/DEMO_SCRIPT.md`](docs/DEMO_SCRIPT.md).

## Verified evidence

| Check | Result |
|---|---|
| Full validation | `0Affj00000MUuuYCAT`: 194/194 components, 39/39 tests, zero errors and zero coverage warnings, completed 2026-08-09 14:37:09Z |
| Quick deploy | `0Affj00000MVQSzCAP`: 194/194 succeeded |
| Post-deploy Apex | `707fj00000rR2c0AAC`: 39/39 methods, zero failures; Tooling result `05mfj000000eSGvAAM` |
| LWC Jest | 1 suite/12 tests; 87.62% statements, 73.21% branches, 96% functions, 91.25% lines |
| Code Analyzer | 0 Critical, 0 High; 334 total findings: 311 Moderate, 23 Low |
| Runtime | Reset/seed/replay, deterministic failure, controlled Live rejection, approved idempotent remediation, corrected Pass, and successful Live are verified with synthetic Core Fallback data |

Evidence details are in [`docs/DEPLOYMENT_EVIDENCE.md`](docs/DEPLOYMENT_EVIDENCE.md) and [`docs/EXECUTION_LOG.md`](docs/EXECUTION_LOG.md).

## Salesforce journey and architecture

Sales Cloud supplies Account, Contacts, Opportunity, Products, and Opportunity Products. A Closed Won record-triggered Flow creates the onboarding context. Standard Assets represent the deployed properties, Tasks represent delivery work, and Case plus Queue represent an implementation blocker. The narrow custom domain stores the Implementation, tracking requirements, validation runs/findings, and recommendation audit.

The deployed runtime reads synthetic `Observed_Telemetry__c` through `CoreTelemetryProvider`. Deterministic Apex owns coverage, duplicate, freshness, property validity, findings, scope fingerprints, and authoritative readiness. The validator, go-live gate, remediation guard, and readiness panel recompute the current scope fingerprint; changed scope requires revalidation. A shared CMT timestamp policy rejects future evidence/windows beyond the five-minute default and stale or missing evidence using `Evidence_At__c`. A Screen Flow launches the server-guarded human approval path. The readiness panel is read-only and launches that Flow; the interactive interview and screenshots have not been manually captured.

```mermaid
flowchart LR
  A[Sales Cloud: Closed Won Opportunity] --> B[Closed Won record-triggered Flow]
  B --> C[Implementation + Assets + Tasks]
  C --> D[CoreTelemetryProvider / Observed_Telemetry__c]
  D --> E[Deterministic validation and hard Live gate]
  E --> F[Screen Flow + server-owned human approval]
  F --> G[Case / Queue / remediation Task]
  G --> H[Corrected evidence and revalidation]
  H --> I[Live only when all gates pass]
  J[Native Data 360<br/>manual-only / unverified] -. optional extension .-> D
  K[Agentforce<br/>unavailable / design-only] -. optional extension .-> E
```

See [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) for the evidence-boundary diagram.

## Capabilities used in the customer journey

- **Sales Cloud:** sold scope and stakeholders come from Account, Contacts, Opportunity, Products, and Opportunity Products.
- **Flow:** the Closed Won handoff is idempotent, and the approval flow presents the evidence before a consequential write.
- **Apex:** deterministic validation, provider isolation, server-owned audit, idempotent remediation, and the hard go-live gate.
- **Service Cloud:** Assets identify customer properties; Tasks track onboarding; a dedicated Case record type and `TrackingOps_Remediation` Queue receive approved blockers.
- **Lightning:** TrackingOps Console, Implementation record page, and a read-only SLDS readiness panel expose current authoritative evidence.
- **Permission Sets and security controls:** least-privilege access, read-only derived evidence fields, CRUD/FLS checks, custom permission gating, and USER_MODE business-object checks protect state transitions.
- **Reports and dashboards:** metadata is deployed, while rendered dashboard evidence is a remaining capture boundary.
- **Data 360 (formerly Data Cloud):** the native design is documented for a future stream, DLO/DMO mapping, and calculated evidence path. It is not the runtime path in this release.

## Business outcomes

The target operating outcome is faster time to first valid event, fewer unresolved onboarding blockers, higher tracking-plan coverage, and a defensible go-live decision. KPI baselines and targets in [`docs/BUSINESS_CASE.md`](docs/BUSINESS_CASE.md) are **synthetic assumptions**, not production measurements.

## Demo assets

Screenshots and an external demo link are not yet captured. Use [`docs/SCREENSHOT_CHECKLIST.md`](docs/SCREENSHOT_CHECKLIST.md) to capture redacted evidence later. No customer or employer data is used.

## Responsible AI and governance

The verified release does not depend on an agent. Hard metrics and eligibility remain deterministic. Consequential remediation requires an explicit human approval, server-side authorization, immutable scope fingerprint checks, future-time and stale-evidence controls, idempotency, and separate recommendation, decision, and execution audit. Missing, stale, future, or changed-scope evidence cannot produce a Pass. See [`docs/RESPONSIBLE_AI.md`](docs/RESPONSIBLE_AI.md).

## Technical implementation

The Salesforce DX project is rooted at `sfdx-project.json`. Source includes custom objects, Custom Metadata thresholds, record-triggered and Screen Flows, Apex services/tests, permission sets, Lightning metadata, reports/dashboard metadata, synthetic anonymous-Apex demo scripts, and the Core Fallback provider. `Evidence_At__c` is the evidence freshness authority everywhere; `Completed_At__c` records process completion only.

## Reproducible setup and tests

Follow [`SETUP.md`](SETUP.md). It contains authorization, validation, quick deploy, normal deploy, permission assignment, deterministic reset/seed/replay, SOQL checks, Jest, and post-deploy test commands. Do not substitute a native Data 360 or Agentforce claim for the verified Core Fallback path.

## Release verdict and limitations

**READY FOR CV SUBMIT.** The deployed Salesforce core, Apex/Jest/analyzer evidence, deterministic runtime, hard gate, security controls, and human-approved idempotent remediation are verified. Agentforce, Knowledge, Prompt Builder, native Data 360, Entitlement/Milestones, and interactive UI screenshots are external/manual-only extensions and do not block the CV-submit target. See [`docs/LIMITATIONS.md`](docs/LIMITATIONS.md) and [`docs/ACCEPTANCE_CRITERIA.md`](docs/ACCEPTANCE_CRITERIA.md).

Contributor automation details are intentionally kept out of the recruiter-facing opening. The repository may include contributor tooling for local checks only.
