# Three-minute Core Fallback demo

This is the executable demo. It uses synthetic LumenCasa data, deployed Salesforce automation, deterministic Apex, `CoreTelemetryProvider`, and a Screen Flow/server guard. Agentforce is not available in the verified org and is not part of this script.

## 0:00-0:30: commercial handoff

Show the synthetic LumenCasa Account, stakeholders, Opportunity, and Web Analytics/Mobile Analytics Opportunity Products. Change Stage to Closed Won. Say: “The sold scope is now the input to an implementation, not a second manual intake.”

## 0:30-0:55: Flow-created work

Show exactly one Implementation, three Assets with stable telemetry keys, five approved requirements, and six onboarding Tasks. Repeat the handoff or show the replay result to demonstrate idempotency.

## 0:55-1:25: deterministic failure

Show the authoritative Core Fallback validation: Fail, 71.43% coverage, matching v1 scope fingerprint, and `Evidence_At__c` as the evidence timestamp. Show exactly two findings: Critical Android `purchase_completed` missing `order_value`, and High Web `checkout_started` with a 3% duplicate spike. Attempt Live. The forged/non-authoritative attempt is rejected by the hard gate.

## 1:25-2:05: human-approved remediation

Launch the readiness panel action and Screen Flow. The LWC supplies the Implementation/finding inputs and Jest covers the input/outcome contract. The interactive Flow interview and screenshots were not manually captured, so narrate verified server behavior rather than claiming a captured screen.

Approve the recommendation, then replay approval. Show exactly one audited recommendation, one `Implementation_Blocker` Case owned by `TrackingOps_Remediation`, and one remediation Task. Completing only the remediation Task does not validate or launch.

## 2:05-2:40: corrected evidence and go-live

Load the corrected synthetic batch and rerun validation. Show Pass at 100%, zero duplicate rate, and Resolved findings. Complete six onboarding Tasks plus the remediation Task, record review/signoff, and run the go-live script. The gate then permits Live and Health is On Track.

## 2:40-3:00: evidence close

Show Apex/Jest/Analyzer evidence and explain the boundary: 194/194 deployment validation, 39/39 post-deploy Apex, 12 Jest tests, and 0 Critical/High analyzer findings. Core Fallback is deployed and verified; native Data 360 is manual-only/unverified; Agentforce, Knowledge, and Prompt Builder are unavailable or manual-only extensions. Mention immutable scope fingerprints, five-minute future-time protection, and the 200-request bulk/security coverage.

## Controlled failure

Use the premature Live attempt, which is already verified. The expected result is a validation exception and no launch. Do not present the Agentforce Italian prompt, Knowledge grounding, or Data 360 stream as executable features.

## Future extension, not executable today

After the external `AgentforceAiAssist` dependency is enabled, Builder could add a grounded internal copilot with Apex validation, Prompt Builder drafting, Knowledge retrieval, and a Flow action. That work is design-only in this release.
