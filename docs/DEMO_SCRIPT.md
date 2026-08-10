# Three-minute TrackingOps demo

This demo uses synthetic LumenCasa data, deployed Salesforce automation, deterministic Apex, Core Fallback telemetry, the read-only readiness facade, and the Screen Flow/server guard.

## 0:00-0:30: commercial handoff

Show the synthetic Account, stakeholders, Opportunity, and Web Analytics/Mobile Analytics Opportunity Products. Change Stage to Closed Won. Explain that sold scope becomes the input to implementation work.

## 0:30-0:55: Flow-created work

Show exactly one Implementation, three Assets with stable telemetry keys, five approved requirements, and six onboarding Tasks. Replay the handoff to show idempotency.

## 0:55-1:20: readiness surface

Invoke the deployed read-only readiness action for LumenCasa. Show the authoritative corrected result: Pass, 100, On Track, zero blockers, and `Core Fallback`. State that the action is discoverable but not bound to an active Agentforce conversation.

## 1:20-1:50: deterministic failure

Use the failing synthetic batch. Show Fail at 71.43%, the matching v1 scope fingerprint, and `Evidence_At__c`. Show Critical Android `purchase_completed` missing `order_value` and High Web `checkout_started` with a 3% duplicate spike. Attempt Live and show rejection.

## 1:50-2:25: human-approved remediation

Launch the readiness panel action and Screen Flow. The interactive interview was not manually captured, so narrate verified server behavior rather than claiming a captured screen. Approve and replay approval. Show one audited recommendation, one routed blocker Case, and one remediation Task. Completing only the Task does not launch.

## 2:25-3:00: corrected evidence and boundary

Load corrected synthetic evidence, rerun validation, complete required work and signoff, and show the permitted Live transition. Close with 194/194 deployment validation, 39/39 Apex, 12 Jest tests, and zero Critical/High analyzer findings. Distinguish Core Fallback from unverified native Data 360 and distinguish the deployed read-only facade from an active Agentforce conversation.

## Controlled failure

Use the premature Live attempt. Expected result: validation rejection and no launch. Do not present Agentforce write actions, Knowledge grounding, Prompt Builder, or native Data 360 ingestion as executable features.
