---
description: Run the final evidence-backed release gate and return READY TO SHOW, CONDITIONALLY READY, or NOT READY.
agent: delivery
model: openai/gpt-5.6-sol
---

Reconcile source, test results, org evidence, manual steps, README claims, and every P0 criterion in `docs/ACCEPTANCE_CRITERIA.md`. Invoke `qa`, `salesforce-reviewer`, and `portfolio-reviewer` as needed. Repair controllable P0/P1 findings through specialists, rerun checks, and return exactly one required release verdict with blockers and next actions. Do not commit, push, publish, or deploy without approval.
