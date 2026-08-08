---
description: Execute the full MVP dependency order until complete or genuinely externally blocked, preserving approvals and evidence.
agent: delivery
model: openai/gpt-5.6-terra
---

Execute all MVP phases in `docs/BUILD_PLAN.md` sequentially. Work autonomously on local reversible tasks. Delegate to the appropriate specialists, validate each vertical slice, and maintain evidence.

Stop only for a genuine external blocker or an operation requiring approval. Never bypass deployment, retrieval-overwrite, data mutation, package installation, Agentforce publication, commit, or push controls.

After the coherent vertical slice exists, invoke `qa` and `salesforce-reviewer`, remediate P0/P1 findings, then invoke `docs` and `portfolio-reviewer`. Finish with the release verdict required by `docs/ACCEPTANCE_CRITERIA.md`.
