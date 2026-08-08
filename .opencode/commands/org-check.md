---
description: Non-destructively inspect tooling, the default Salesforce org, MCP connectivity, and required product capabilities.
agent: delivery
model: openai/gpt-5.6-terra
---

Perform Phase 0 from `AGENTS.md` without installing, deploying, retrieving, publishing, or mutating data.

Verify local tools, Git/repository state, Salesforce DX project state, default org, MCP, API version, and actual availability of Agentforce, Agent Script/DX, Prompt Builder, Knowledge, Data 360, Asset, Case/Queue, Entitlement/Milestones, Flow, Apex, LWC, Reports/Dashboards, and agent testing.

Update `docs/ENVIRONMENT.md`, `docs/ORG_CAPABILITY_MATRIX.md`, `docs/FEATURE_STATUS.md`, and `docs/EXECUTION_LOG.md`. Use verified, unavailable, manual-only, fallback, or unknown. Do not infer implementation capability from marketing access alone.

End with the safest next command and exact approval dependencies.
