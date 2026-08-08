---
description: Produce the decision-complete architecture, MVP backlog, dependency order, capability fallbacks, and evidence plan.
agent: delivery
model: openai/gpt-5.6-terra
---

Read all instructions and current evidence. Invoke `architect`. Save the accepted result to `docs/IMPLEMENTATION_PLAN.md`, update `docs/DECISIONS.md`, `docs/ORG_CAPABILITY_MATRIX.md`, and `docs/FEATURE_STATUS.md`, and create the Salesforce DX scaffold only when absent using verified CLI behavior.

Define the first thin vertical slice: Closed Won -> Implementation/Assets/Tasks -> synthetic validation -> deterministic Not Ready -> confirmed blocker Case -> visible report/dashboard evidence.

Do not deploy, retrieve-overwrite, publish, install, or mutate org data without approval.
