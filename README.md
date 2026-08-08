# TrackingOps Agentforce

> From Closed Won to trusted analytics.

TrackingOps is a Salesforce-native analytics onboarding control tower. A Closed-Won Opportunity creates a governed implementation, registers the customer's web/iOS/Android deployments as Assets, generates onboarding work, validates an approved tracking plan against synthetic telemetry, and uses Agentforce to explain readiness and coordinate human-approved remediation.

**Current evidence boundary:** local Salesforce DX source exists for the foundation, deterministic validation, Closed Won/remediation automation, and read-only Lightning panel, but it is not deployed or org-validated. Agentforce, Knowledge, Prompt Builder, and native Data 360 consumption remain manual-only; no Core Fallback is selected. See `docs/FEATURE_STATUS.md`.

## Recognizable Salesforce journey

1. Sales Cloud: Account, Contacts, Opportunity, Products, Opportunity Products, Closed Won.
2. Platform: record-triggered Flow, custom Implementation domain, Path, Custom Metadata, Permission Sets, Apex, LWC.
3. Service: Assets, Tasks, Knowledge, Case record type, Queue, and optional Entitlement/Milestones.
4. Data 360: synthetic telemetry through Data Stream, DLO, DMO, and calculated evidence, with an explicit fallback when unavailable.
5. Agentforce: Apex action, Flow action, Prompt Builder action, Knowledge grounding, evidence, confirmation, and tests.
6. Consumption: Reports, Dashboard, adoption, remediation cycle time, and time to first valid data.

## Model allocation

- Terra: primary delivery, core Salesforce, Data 360, LWC, and QA execution.
- Sol: architecture, Agentforce design, Salesforce review, and portfolio review.
- Luna: evidence-based documentation and low-risk editing.

The default config uses the direct `openai/` provider. Run `/models` after `/connect`; replace the prefix with `opencode/` when using OpenCode Zen.

## Start

Read `SETUP.md`, authorize a default Salesforce org, then:

```bash
./scripts/preflight.sh
opencode
```

Inside OpenCode:

```text
/org-check
/kickoff
/build-phase salesforce-foundation
/build-phase deterministic-validation
/build-phase data360
/build-phase agentforce
/build-phase lightning
/build-phase reporting
/qa
/sf-review
/demo-audit
/docs
/release-audit
```

`/build-all` is available for one long pass, but the phased sequence makes org-only approvals and evidence easier to control.

## Evidence rule

A feature is not complete until `docs/FEATURE_STATUS.md` links the claim to deployed metadata, a passing test, reproducible manual evidence, or an explicitly labelled fallback.
