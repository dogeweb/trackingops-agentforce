---
description: Build one named TrackingOps phase with the correct specialist, tests, evidence, and honest org/manual boundaries.
agent: delivery
model: openai/gpt-5.6-terra
---

Build phase `$ARGUMENTS` from `docs/BUILD_PLAN.md`.

Inspect prerequisites and feature status. Delegate a bounded task to `core-builder`, `data360-builder`, `agentforce-builder`, or `lwc-builder`. Integrate the result, run the cheapest relevant validation, update the feature ledger, decisions, execution log, manual steps, and limitations.

Never replace a failed native feature silently with a mock. Label fallbacks. Honor approval gates for installs, deploy/retrieve, data writes, Agentforce publication, and commits.

End with completed criteria, failed/blocked criteria, exact evidence, and the next unblocked phase.
