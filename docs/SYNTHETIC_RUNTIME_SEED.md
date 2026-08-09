# Synthetic LumenCasa runtime seed/reset

**Status: DEPLOYED AND VERIFIED.** These scripts create only fictional LumenCasa data in an approved non-production org. The telemetry path is **Core Fallback**, never Data 360.

## Prerequisites

1. Deploy the current source to an approved non-production org.
2. Assign the executing user `TrackingOps_Admin` and confirm the active provider is `CoreFallback`.
3. Confirm the Closed Won after-save Flow is active.

## Exact sequence

```bash
export TARGET_ORG='your-approved-org-alias'
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/reset.apex
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/seed.apex
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/verify_initial_gate.apex
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/approve_remediation.apex
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/approve_remediation.apex
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/complete_remediation_task.apex
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/load_corrected_telemetry.apex
sf apex run --target-org "$TARGET_ORG" --file scripts/apex/complete_go_live.apex
```

The verified replay produced one Implementation, three stable-key Assets, five approved requirements, six onboarding Tasks, two intended initial findings, one approved/reused remediation graph, a corrected Pass, and Live only after the hard gate. The controlled gate script proves caller-supplied projections cannot replace the authoritative initial Fail. Completing only the remediation Task proves that work completion does not fabricate validation or launch. `reset.apex` preflights fixture ownership before DML and aborts on ambiguity.

`Evidence_At__c` is the freshness authority. `Completed_At__c` is process completion only. Full verification pointers are in `docs/DEPLOYMENT_EVIDENCE.md`.
