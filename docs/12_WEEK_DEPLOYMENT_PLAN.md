# Twelve-week deployment engagement

This is a credible customer deployment model, not a claim that the portfolio prototype required twelve weeks. The verified release is the Salesforce core plus synthetic Core Fallback. Agentforce and native Data 360 are gated extensions.

## Plan

| Weeks | Phase | Activities | Exit evidence |
|---|---|---|---|
| 1-2 | Identify | Align sponsor, users, business outcome, baseline, tracking journey, source systems, data readiness, risks, and decision rights | Approved problem statement, KPI definitions, synthetic pilot scope |
| 3-4 | Commit | Agree standard-object-first architecture, tracking contract, safety metrics, governance, approval boundaries, evaluation set, pilot cohort, and backlog | Signed scope, RACI, release criteria, data/access decision |
| 5-8 | Deploy | Configure CRM/Service foundation, permissions, Flow, deterministic validation, Core Fallback pilot, Lightning UX, tests, and operational runbook. Configure native Data 360 or Agentforce only if external gates pass | Validation/deployment evidence, runtime replay, security and failure tests |
| 9-10 | Pilot | Run a small cohort, conduct user acceptance, test stale/no-data/authorization failures, train users, fix defects, and rehearse fallback/rollback | Pilot signoff, unresolved-risk register, adoption baseline |
| 11-12 | Consume | Launch the approved path, monitor usage and action completion, review time-to-value and tracking quality, improve process, and decide expansion | Value review, operating owner, expansion decision |

## Decision rights and RACI

| Decision | Responsible | Accountable | Consulted | Informed |
|---|---|---|---|---|
| Sold scope and stakeholder context | Account Executive | Implementation sponsor | Consultant, technical owner | Delivery team |
| Tracking contract and readiness policy | Implementation consultant | Customer technical owner | Analytics owner, engineering | Sponsor |
| Remediation approval | Implementation consultant | Implementation sponsor | Technical owner | Support/engineering queue |
| Go-live signoff | Implementation consultant | Customer sponsor | Technical and analytics owners | Account Executive |
| Platform/security boundary | Salesforce/platform owner | Customer technology owner | Consultant, security | Sponsor |

## Rollout gate

Do not move from pilot to live operation until deterministic validation is authoritative and fresh, findings are resolved, required onboarding work is complete, review and customer signoff are recorded, and the server-owned Live gate passes. A remediation Task alone is insufficient.

## Risks and mitigations

- **No native data capability:** use the explicitly labeled Core Fallback and keep native Data 360 manual steps separate.
- **No Agentforce entitlement/configuration:** run the deterministic Salesforce demo and do not present design artifacts as an agent.
- **Stale or incomplete telemetry:** return `Insufficient Evidence`, preserve `Evidence_At__c`, and block approval or Live.
- **Unapproved writes:** require server-side permission, scope, snapshot, nonce/version, and idempotency checks.
- **Low adoption:** train consultants on the evidence panel, approval decision, exception path, and dashboard review.

## Adoption and outcome review

Track time from Closed Won to first valid event, tracking-plan coverage, blocker age, first-pass validation, approval decisions, and remediation cycle time. Baselines and targets remain synthetic assumptions until measured with customer-approved production data. Review weekly during pilot and at weeks 12, then decide whether to enable the external Agentforce/Data 360 extensions.
