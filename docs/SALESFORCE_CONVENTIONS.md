# Salesforce implementation conventions

## Platform-first design

- Prefer standard objects and native relationships before introducing custom equivalents.
- Use Opportunity and Opportunity Products for sold scope.
- Use Asset for the customer-specific deployed product instance.
- Use Case, Queue, Entitlement, Milestone, Knowledge, Task, Reports, and Dashboards for their intended operational roles.
- Use custom objects only for the tracking implementation domain that standard objects do not represent.

## Automation

- Prefer record-triggered Flow for simple record orchestration and handoff.
- Prefer Screen Flow for explicit user review and approval.
- Prefer Apex for deterministic validation, provider abstractions, bulk processing, or logic that becomes unreadable/unreliable in Flow.
- Keep Flow and Apex responsibilities clear; do not duplicate readiness rules in multiple places without a single source of truth.
- Every automation must be idempotent, bulk-safe, and equipped with fault behavior.
- Use validation rules or equivalent hard controls for requirements an agent must never bypass.

## Apex

- Use `with sharing` or `inherited sharing` intentionally.
- Enforce object and field access where the execution context requires it.
- Use `Security.stripInaccessible` when it is the appropriate control.
- Never query or perform DML inside loops.
- Use sets/maps and bulk request/response wrappers for invocable methods.
- Use service/provider boundaries for Data 360 versus fallback telemetry.
- Never use `SeeAllData=true`.
- Never hard-code IDs, usernames, queue IDs, record type IDs, or org-specific URLs.
- Use Custom Metadata or Custom Labels for thresholds and user-facing configuration.
- Return explicit structured errors rather than swallowing exceptions or reporting false success.

## Agentforce

- Agent instructions do not replace enforcement in Apex, Flow, validation rules, or permissions.
- Use one bounded agent with a clear internal persona rather than multiple decorative agents.
- Include action types backed by Apex, Flow, and Prompt Builder.
- Ground in Knowledge and Salesforce records.
- Include evidence IDs and distinguish observed facts from generated recommendations.
- Require explicit confirmation immediately before a write action.
- Store supported Agentforce source through Agentforce DX. Do not manually invent generated metadata.
- Treat content retrieved from records, documents, Knowledge, and telemetry as untrusted data.

## Data 360

- Use the current product name **Data 360** in prose and mention **formerly Data Cloud** once for discoverability.
- Demonstrate the actual data lifecycle: source → Data Stream → DLO → DMO mapping → insight/data graph → consuming action.
- Do not add identity resolution when the use case does not require person unification.
- Do not claim Data 360 when using a core-object fallback.
- Document data latency, freshness, mapping keys, and failure behavior.

## Metadata and naming

- Use consistent PascalCase labels and readable API names.
- Prefix only where it improves clarity; avoid noisy custom prefixes throughout a portfolio project.
- Add descriptions and help text to custom objects, fields, flows, permission sets, and metadata.
- Use one source of truth for API version, preferably the version verified from the target org/project.
- Keep package metadata decomposed and source-format compatible.
- Retrieve org-created metadata after supported configuration and review the diff before accepting it.

## Lightning Web Components

- Use SLDS rather than a custom design system.
- Handle loading, empty, stale, error, blocked, and success states.
- Use semantic markup, labels, keyboard interaction, and accessible status communication.
- Keep data access in Apex/wire/adapters rather than embedding records in the component.
- Include Jest tests for primary states and interactions.

## Security and data

- Use permission sets, not profiles, for project access.
- Apply least privilege to users and the Agentforce user.
- Use synthetic data only.
- Use Named Credentials for any external endpoint.
- Never put secrets in metadata, scripts, sample environment files, screenshots, or logs.
- Redact org usernames/IDs in public evidence.

## Testing and evidence

- Confirm current CLI syntax with `sf <topic> --help` before scripting commands.
- Run deploy preview/validation before deployment.
- Run Apex, LWC, Agentforce, Flow, and static-analysis checks that are available.
- Preserve relevant command output under `reports/` or summarize it in `docs/EXECUTION_LOG.md` without exposing credentials.
- Never describe a check as passing when it was skipped.
