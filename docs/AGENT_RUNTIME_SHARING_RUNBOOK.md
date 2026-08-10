# Agent runtime controlled-sharing runbook

## Design

`Implementation__c` remains Private. The setup script creates or reuses one public group, `TrackingOps_Agent_Runtime`, adds exactly one active `Einstein Agent User`-profile identity, and grants that group **Read** access to exactly one Implementation selected by stable `Telemetry_Key__c = LCI-FY27-IMPLEMENTATION`.

The runtime permission set grants only `Implementation__c` read access, `Telemetry_Key__c` read access, and the read-only readiness action. It grants no child-object access, direct telemetry access, remediation permission, Case/Task access, or write access.

`AgentforceTrackingReadinessAction` performs the root lookup with `WITH USER_MODE`; a missing or private root returns the same safe `IMPLEMENTATION_NOT_FOUND` response. Only an already-visible root ID is used to broker the bounded readiness graph in system context. The action remains DML-free.

## Approved execution only

Do not run this during local development. After separate approval for org mutation, run:

```bash
sf apex run --target-org <approved-org-alias> --file scripts/apex/configure_agent_runtime_sharing.apex
```

The script fails closed unless there is exactly one active Einstein Agent User, exactly one matching Implementation, and no forbidden TrackingOps Admin or Consultant permission set on the runtime identity. It is idempotent for the public group, group membership, and Manual root share.

## Post-run verification

Verify `UserRecordAccess` for the runtime user and LumenCasa implementation reports read-only access, then run the read-only custom action with the exact Implementation ID and with `LCI-FY27-IMPLEMENTATION`. Confirm an unrelated private Implementation returns `IMPLEMENTATION_NOT_FOUND`. Do not bind, activate, preview, or publish an agent as part of this setup.
