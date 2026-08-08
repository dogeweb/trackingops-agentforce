# TrackingOps dependency-ordered build plan

Status vocabulary: not-started, in-progress, implemented-unverified, verified, manual-verified, fallback-only, blocked, deferred.

## 0. Environment and capability discovery

Verify the local toolchain, repository, default org, Salesforce DX MCP, API version, and each required Salesforce capability. Update the capability matrix and execution log.

Gate: every product dependency is classified from evidence, not assumption.

## 1. Salesforce foundation

Build the Salesforce DX scaffold, standard object lifecycle, custom domain, fields, relationships, descriptions/help text, tabs, TrackingOps Console, Path, permission sets, Custom Metadata, and deterministic synthetic seed design.

Include Account, Contacts, Opportunity, Products/Opportunity Products, three Assets, Tasks, Case record type, Queue, Knowledge, and optional Entitlement/Milestone boundary.

Gate: standard-object-first architecture and metadata validation pass.

## 2. Closed Won automation and governance

Build the idempotent bulk-safe record-triggered Flow, Asset creation, Tasks, deterministic ownership, support coverage when available, fault handling, and a Screen/Autolaunched Flow for explicit remediation approval.

Gate: one Closed Won transition creates exactly one coherent implementation; repeats do not duplicate it.

## 3. Deterministic validation and go-live gate

Build telemetry provider abstraction, TrackingPlanValidator, immutable run/finding persistence, Custom Metadata thresholds, recommendation audit, hard go-live gate, and tests for pass/fail/stale/no-data/bulk/security/idempotency.

Gate: no LLM arithmetic, no false Pass, no unconfirmed write, meaningful tests and coverage.

## 4. Data 360

Implement synthetic source -> Data Stream -> DLO -> DMO -> relationship key -> Calculated Insight/supported equivalent -> consumption. If blocked externally, implement and label Core Fallback while preserving exact native steps.

Gate: results reconcile with fixtures; native and fallback claims are unambiguous.

## 5. Agentforce

Build the internal copilot, topics, Knowledge grounding, Apex action, Flow approval action, Prompt Builder action, evidence contract, Italian cases, safety tests, and Agentforce DX source.

Gate: grounded explanation works; confirmation and authorization cannot be bypassed; failed action never reports success.

## 6. Lightning UX

Build Console/record page and `trackingReadinessPanel`; add structured Lightning Type approval output after MVP when supported. Cover accessibility and all primary states with Jest.

Gate: first minute of demo is unmistakably Salesforce without an external frontend.

## 7. Reporting, consumption, and value

Build Reports/Dashboard for time to first valid data, coverage, status/health, blocker severity/age, SLA where available, validation trend, recommendation acceptance, and remediation cycle time.

Gate: dashboard identifies where a deployment lead should intervene and what business outcome moved.

## 8. Verification and release

Run QA, Salesforce review, deployment validation, Apex/LWC/Agentforce tests, Code Analyzer, security review, secret scan, docs evidence reconciliation, recruiter/demo audit, and release verdict.

Gate: all controllable P0 criteria evidenced; external gaps prominent and honest.
