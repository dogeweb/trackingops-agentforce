# TrackingOps

![Agentforce readiness](https://img.shields.io/badge/Agentforce%20readiness-runtime%20verified-0B5CAB)
![Salesforce DX](https://img.shields.io/badge/Salesforce%20DX-deployed-0B5CAB)
![Apex tests](https://img.shields.io/badge/Apex%20tests-39%2F39%20passing-brightgreen)
![LWC Jest](https://img.shields.io/badge/LWC%20Jest-12%2F12%20passing-brightgreen)
![Code Analyzer](https://img.shields.io/badge/Code%20Analyzer-0%20Critical%20%7C%200%20High-brightgreen)

**Salesforce-native analytics onboarding control tower with deterministic validation, Agentforce readiness, and governed remediation.**

TrackingOps turns a Closed Won analytics sale into a governed Salesforce implementation, validates synthetic telemetry with deterministic logic, and exposes authoritative readiness through a read-only Agentforce path before human-approved remediation.

## 30-second demo flow

1. Change the synthetic **LumenCasa Italia S.p.A.** Opportunity to Closed Won.
2. Show the Flow-created Implementation, three Assets, five approved requirements, and six onboarding Tasks.
3. Ask the read-only TrackingOps readiness action for the current state. The verified LumenCasa invocation returned Pass, 100, On Track, zero blockers, and `Core Fallback` as the telemetry source.
4. For the controlled failure path, reset to the failing synthetic batch. Validation returns 71.43% with the missing Android `order_value` and Web duplicate-rate findings, and the hard Live gate rejects the transition.
5. Use the existing human approval path to create or reuse the audited blocker Case and remediation Task, then load corrected evidence and revalidate.

Read-only Agentforce readiness was runtime-verified through live-action Preview of the validated authoring bundle. Published Version 3 remains inactive, and remediation remains unbound. The executable write path remains the server-guarded Screen Flow.

## Architecture

```mermaid
flowchart LR
  A[Closed Won Opportunity] --> B[Record-triggered Flow]
  B --> C[Implementation, Assets, Tasks]
  C --> D[Core Fallback telemetry]
  D --> E[Deterministic validator and hard Live gate]
  E --> F[Read-only readiness facade]
  F -. discoverable, not bound .-> G[Agentforce action surface]
  E --> H[Human-approved Screen Flow]
  H --> I[Case, Queue, remediation Task]
  I --> D
  J[Data 360 native path<br/>manual-only] -. future provider .-> D
```

Solid runtime paths are deployed and verified. The Core Fallback reads synthetic `Observed_Telemetry__c`, not Data 360.

## Salesforce capabilities used in the customer journey

- **Sales Cloud:** Account, Contacts, Opportunity, Products, and Opportunity Products provide the sold scope and stakeholder context.
- **Flow:** the Closed Won handoff creates implementation work idempotently, while the Screen Flow requires explicit approval before remediation writes.
- **Apex:** deterministic validation, provider isolation, scope fingerprints, timestamp checks, readiness authority, and the hard Live gate keep decisions out of generated text.
- **Service Cloud:** Assets represent the customer properties; Tasks track onboarding; the implementation-blocker Case and `TrackingOps_Remediation` Queue route approved work.
- **Agentforce readiness surface:** the deployed read-only facade exposes authoritative readiness for a verified LumenCasa invocation. It does not write records or decide go-live.
- **Lightning and security:** the TrackingOps Console, record page, read-only SLDS panel, permission sets, CRUD/FLS controls, and USER_MODE checks expose and protect the workflow.
- **Reports and dashboards:** metadata is deployed, but populated rendered KPI evidence has not been captured.
- **Data 360 (formerly Data Cloud):** a native stream, DLO/DMO mapping, and insight path are designed, but native runtime consumption is not verified.

## Outcomes and synthetic KPI assumptions

The intended operating outcomes are faster time to first valid event, fewer unresolved blockers, higher tracking-plan coverage, and a defensible go-live decision. Values in [`docs/BUSINESS_CASE.md`](docs/BUSINESS_CASE.md) are explicitly synthetic assumptions, not customer or production measurements.

## Screenshots and demo link

Screenshots and an external demo link are not yet captured. See [`docs/SCREENSHOT_CHECKLIST.md`](docs/SCREENSHOT_CHECKLIST.md). All demo records are synthetic.

## Responsible-AI controls

Hard metrics and eligibility are deterministic. The readiness facade is read-only. Consequential remediation requires explicit human approval, server-side authorization, freshness and scope checks, idempotency, and separate recommendation, decision, and execution audit. Missing, stale, future, or changed-scope evidence cannot produce a Pass. See [`docs/RESPONSIBLE_AI.md`](docs/RESPONSIBLE_AI.md).

## Technical implementation

The Salesforce DX project is rooted at `sfdx-project.json`. Source includes standard and custom objects, Custom Metadata thresholds, record-triggered and Screen Flows, Apex services and tests, permission sets, Lightning metadata, reports/dashboard metadata, synthetic seed and replay scripts, and the Core Fallback provider. `Evidence_At__c` is the freshness authority; `Completed_At__c` records process completion only.

## Reproducible setup and tests

Follow [`SETUP.md`](SETUP.md) for authorization, deployment validation, quick deploy, permissions, synthetic reset/seed/replay, SOQL checks, Jest, and post-deploy tests. The verified path is Core Fallback. Native Data 360 and active Agentforce conversation setup are not substitutes for that path.

## Release verdict and limitations

**READY FOR RELEASE OF THE VERIFIED CORE AND READ-ONLY READINESS SURFACE.** Deployment, runtime replay, Apex, Jest, static analysis, hard gating, security controls, human-approved remediation, and the read-only readiness invocation are evidenced. Active Agentforce binding, Knowledge grounding, Prompt Builder actions, native Data 360 consumption, Entitlements/Milestones, and rendered screenshots remain bounded or unverified. See [`docs/LIMITATIONS.md`](docs/LIMITATIONS.md) and [`docs/RELEASE_CRITERIA.md`](docs/RELEASE_CRITERIA.md).
