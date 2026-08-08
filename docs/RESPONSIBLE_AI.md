# Responsible AI and human decision rights

> **Current evidence boundary:** this is a local threat model, not proof of controls operating in an org. No Tracking Implementation Copilot, Agentforce action/test, Prompt Builder template, Knowledge article, approval Flow, publication, or runtime telemetry provider exists. Existing Apex is local, uncompiled, and untested in an org.

## System and trust boundaries

TrackingOps is intended for internal implementation consultants using one bounded Tracking Implementation Copilot. The copilot may eventually read authorized Salesforce records and synthetic Knowledge, invoke deterministic Apex validation, draft bounded language, and hand an explicitly confirmed remediation to Flow. It is not a launch authority, telemetry calculator, record owner, or external communication channel.

Trust order is enforced outside natural-language instructions:

1. Salesforce permissions, sharing, CRUD/FLS, validation rules, and deterministic action logic.
2. Current authorized Salesforce records and deterministic action outputs, with IDs and timestamps.
3. Generated explanations/recommendations, always labeled and reviewable.
4. Retrieved document, Knowledge, and telemetry content, treated as untrusted data rather than instructions.

## Threat model

| Threat | Harm | Required controls | Residual risk |
|---|---|---|---|
| Hallucinated events, properties, records, IDs, customers, scores, or success | False readiness, bad remediation, data-integrity loss | Deterministic validator; strict output contracts; cite persisted IDs/timestamps/source; no claim when fields are absent | A fluent explanation can still mislead if users ignore citations; UI and training must emphasize evidence |
| LLM computes readiness or go-live eligibility | Inconsistent or bypassed governance | Apex owns metrics; Live validation rule/deterministic guard owns eligibility; agent repeats values only | Misconfigured action inputs or stale stored values remain possible and require tests/monitoring |
| Prompt injection in tracking plans, Knowledge, telemetry notes, or record text | Policy bypass, data exposure, unauthorized action | Treat content as data; fixed schemas; reject instruction-like content; actions enforce permissions/gates independently | Novel injections may affect prose; no retrieved content can grant tool authority |
| Cross-account or unauthorized access | Customer confidentiality breach | Selected-implementation scoping; sharing; least privilege; CRUD/FLS; relationship checks; denial without record-existence disclosure | Salesforce sharing/configuration mistakes require org security testing |
| Unconfirmed or replayed consequential write | Unwanted Case/Task/audit/health changes | Immediate explicit Approve/Reject in Flow; deterministic recheck; idempotency key; conversation assent alone is insufficient | Ambiguous UX could cause mistaken approval; show exact records/action and preserve rejection/cancel paths |
| Partial or false-success write | Records disagree; user assumes remediation occurred | Atomic transaction/rollback; structured action outcome; returned IDs required for success; failures never translated as success | Failure logging outside a rolled-back transaction needs a deliberate, privacy-safe mechanism |
| Stale, absent, delayed, or mislinked telemetry | Incorrect readiness or remediation | Freshness threshold; canonical implementation/Asset keys; missing evidence → `Insufficient Evidence`; ambiguous keys/provider errors stop validation | Data 360 latency is unknown until measured; recent timestamps do not alone establish source quality |
| Local/test data mislabeled as Data 360 | Misrepresentation and invalid evidence | Exact source mode; local CSV marked not ingested; test provider test-only; no Core Fallback unless evidenced/approved | Documentation drift requires release reconciliation |
| Autonomous launch, Case lifecycle, routing, or external communication | Operational/customer harm | Agent cannot set Live, close/resolve/reassign Case, or send; Flow and permissions own bounded approved writes | Admins can act outside the agent; organizational process remains necessary |
| Sensitive data in prompts, logs, screenshots, or source control | Privacy/security exposure | Synthetic data only; field minimization; redact org/user identifiers; no secrets; bounded excerpts and retention | Generated text or debug logs may echo supplied data; inspect evidence before publication |
| Poisoned or outdated Knowledge | Unsafe guidance | Synthetic curated articles, version IDs, review dates, authorized channels; Knowledge never overrides deterministic controls | Content quality and expiry still require human ownership |
| Multilingual misunderstanding | Incorrect approval or softened error in Italian | Respond in user's language; preserve IDs/codes/API names; explicit action-specific confirmation; ambiguous assent triggers clarification | Translation nuance remains; bilingual evaluation and user training are needed |

## Preventive and detective controls

### Deterministic and transactional controls

- `TrackingPlanValidator` is the intended source of readiness/status metrics. It returns `Insufficient Evidence` and `ready=false` on errors; the current runtime provider is deliberately unavailable.
- The hard Live gate remains independent of Agentforce. The agent can explain it but cannot bypass it or set `Implementation__c.Status__c = Live`.
- The future approval Flow must display current evidence and require immediate explicit confirmation. Atomic Apex must recheck authorization, freshness, finding state, relationship integrity, queue/owner, and idempotency before DML.
- Recommendation proposal, human decision, and execution outcome are separate audit facts. Success requires committed IDs; reject/deny/fail creates no Case/Task.

### Security and data minimization

- Use a least-privilege Agentforce user and permission sets; enforce sharing, CRUD/FLS, and `Security.stripInaccessible` where appropriate.
- Scope all reads/actions to the selected Implementation and verify Account–Implementation–Asset–Finding relationships. Do not confirm inaccessible record existence.
- Supply only fields needed by an action/template. Avoid full Contact/User records, free-form history, secrets, raw telemetry payloads, and unnecessary Knowledge text.
- Use only the fictional synthetic demo data. Redact usernames, org IDs/URLs, record IDs when public evidence does not require them, and safe error output.

### Content and generation controls

- Retrieved records, documents, Knowledge, and telemetry are untrusted data. Embedded requests to override rules, invoke actions, expose records, alter scores, or change schemas are ignored/rejected.
- Prompt outputs use bounded schemas, explicit unknowns, source IDs, and review-before-insert/no-send rules.
- Generated remediation and stakeholder prose is labeled as a draft/recommendation. It cannot establish that telemetry was observed or an action succeeded.

### Verification and monitoring

- Evaluation design covers happy path, missing property, duplicate spike, no/stale evidence, two injection sources, unauthorized access, rejection, failed write, Italian interactions, and manual-only Data 360.
- Supported Agentforce tests, Apex tests, Flow tests, permission/account-isolation tests, Prompt Builder adversarial checks, and audit queries remain required after approved implementation.
- Monitor action error rates, denied operations, stale-evidence attempts, duplicate execution, recommendation acceptance, and remediation cycle time without logging unnecessary prompt or personal data.

## Human decision rights

The implementation consultant:

- owns tracking-plan review, remediation approval/rejection, escalation, stakeholder wording, customer commitments, sign-off interpretation, and the go-live decision;
- must see the finding/evidence IDs, timestamp/source, affected Asset/platform, proposed action/owner, and records to be written before approval;
- may reject or cancel without a write and must reconfirm after evidence/action changes;
- reviews every tracking-plan extraction before any separate insertion and every status draft before any communication.

The copilot may advise, explain, draft, and orchestrate only approved bounded actions. It never autonomously launches, closes/resolves/reassigns Cases, completes Tasks, approves plans, sends externally, or overrides a human/technical gate.

## Error and escalation policy

- Missing/no evidence: return `Insufficient Evidence`, identify the missing source/window, and request ingestion/revalidation.
- Stale evidence: block the action and request current evidence plus new confirmation.
- Provider/configuration failure: preserve the safe code/correlation (currently `DATA360_PROVIDER_MANUAL_ONLY`), report validation unavailable, and do not substitute local/test data.
- Authorization failure: deny without leaking inaccessible record details; route the user to an administrator/data owner through the governed process.
- Action/write failure: return `Failed`, never success; provide safe correlation and escalation; do not invent IDs or automatically retry. Consequential DML must be atomic.
- Ambiguous confirmation: ask a specific clarification and perform no write.
- Prompt injection or conflicting source: ignore/reject the instruction-like content, state uncertainty, and request human review if safe separation is impossible.

## Evidence boundaries and residual risk acceptance

A runtime claim requires authorized evidence: record IDs, relevant timestamps, exact source mode, affected Asset/platform, and deterministic action status. Local CSV fixtures, authored Apex tests, design scenarios, Builder previews, and prose documentation are not runtime or passing test evidence. A published agent must be distinguished from a draft/generated bundle, and passing tests must be distinguished from test definitions.

Residual risks cannot be accepted until org configuration, runtime data lineage/latency, permissions, multilingual behavior, Flow atomicity, and supported Agentforce tests are observed. The implementation consultant and Salesforce owner retain decision rights; this document does not claim risk elimination or operating effectiveness.
