# Three-minute demo script

Update only from verified behavior.

## 0:00-0:30: conventional Salesforce handoff

Show LumenCasa Account, stakeholder Contacts, Opportunity, and Web/Mobile Opportunity Products. Change the Opportunity to Closed Won.

Message: the sold scope and customer context become the implementation source of truth.

## 0:30-0:55: Flow-created onboarding

Show the idempotently created Implementation, three Assets for web/iOS/Android, onboarding Tasks, Path, owner, and support coverage when available.

## 0:55-1:20: deterministic evidence

Show the readiness panel and latest validation. The initial batch contains Android `purchase_completed` missing `order_value` and an abnormal Web `checkout_started` duplicate rate. The gate is Not Ready.

Message: the score and gate are deterministic and configurable, not LLM arithmetic.

## 1:20-2:05: Agentforce diagnosis and approval

Ask in Italian:

`L'implementazione LumenCasa è pronta per il go-live? Mostrami le prove e i blocker.`

The copilot must cite implementation/Asset/finding/evidence timestamps and Knowledge, state uncertainty, and refuse to mark the implementation ready.

Ask it to remediate. It proposes a structured Case/Task action and requires explicit confirmation. Approve, then show the recommendation audit, routed blocker Case, Task, and optional Milestone.

## 2:05-2:30: corrected telemetry and value

Load/activate the corrected synthetic batch through the verified native path or clearly labelled fallback. Rerun validation, show the passing gate, and open the Dashboard.

## 2:30-3:00: technical credibility

Show Salesforce DX source, Apex/Flow/LWC/Agentforce tests, Code Analyzer, capability/evidence ledger, Data 360 native/fallback status, and twelve-week deployment plan.

## Controlled failure

Demonstrate no telemetry, stale evidence, prompt injection, unauthorized write, or action failure. The system must return Insufficient Evidence/denial/escalation, never false success.
