# Local foundation build notes

> Historical build note. Current verified status is maintained in docs/FEATURE_STATUS.md and docs/DEPLOYMENT_EVIDENCE.md.

Current runtime status supersedes the historical queue reference below: the verified queue is `TrackingOps_Remediation`.

## Scope and evidence boundary

This note records only local source decisions from the foundation build. No metadata has been deployed or validated against an org.

## Deliberately omitted or deferred metadata

- **TrackingOps Blockers queue:** no Queue/QueueSobject source was authored. Queue routing must be created or retrieved through a supported org workflow, then resolved by developer name (never a hard-coded queue ID). The later approval service/Flow must handle a missing queue as an actionable fault.
- **Entitlement, Milestone, Knowledge, Data 360, Agentforce, Flow, LWC, reports, dashboards, layouts, record pages, and Path:** excluded by the bounded local-only foundation task. Deterministic Apex is documented separately in `docs/VALIDATION_BUILD_NOTES.md`.
- **Observed_Telemetry__c and a Core Fallback provider:** added after the foundation phase as a synthetic-only, CMT-selected runtime fallback. Native Data 360 remains manual-only; see `docs/CORE_FALLBACK_RUNBOOK.md`.
- **TrackingOps Blockers queue:** remains a manual boundary. The approval guard resolves only the `TrackingOps_Blockers` developer name, verifies Case support, and returns `QUEUE_MANUAL_SETUP_REQUIRED`; no uncertain Queue metadata was authored.

## Source assumptions needing an org validation later

- `Case.Implementation_Blocker` references the standard `Support` Case business process. Confirm that process exists and retrieve the resulting record type source after approved deployment/configuration.
- Permission sets now separate Admin, Implementation Consultant, Read Only Stakeholder, and Agent User. They do not grant Modify All. Consultant/Admin receive the remediation custom permission, Flow/Apex access, record type visibility, console/tabs, and the field permissions required by the approval transaction. The Agent User is evidence-only and has no remediation permission, Flow access, or Case/Task create access. Validate every standard-object/field permission in the target org because profile grants and managed features can change effective access.
- Custom objects use private or parent-controlled sharing. Handoff ownership is the Opportunity owner; remediation Task ownership defaults deterministically to `Implementation_Consultant__c` (then current user only when the record is incomplete), while blocker Cases route to the manually configured queue. Future sharing rules must grant consultant/team access without broadening stakeholder or agent visibility.
- The console app contains only source-supported standard and custom navigation items in this foundation slice; Knowledge, Reports, and Dashboards are deferred until those components are built and verified.
