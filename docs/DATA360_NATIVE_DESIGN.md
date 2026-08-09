# Data 360 native telemetry design

> **Native Data 360 status: MANUAL-ONLY / UNVERIFIED.** This is a local design, not generated
> Data 360 metadata or proof that any data was configured, ingested, mapped,
> aggregated, queried, or consumed. Data 360 was formerly called Data Cloud.
>
> **Current runtime status: Core Fallback — DEPLOYED AND VERIFIED.** The
> deterministic `CoreTelemetryProvider` consumes synthetic
> `Observed_Telemetry__c` evidence. It is not Data 360 and does not validate this
> proposed native extension.

## Actual capability evidence and boundary

The **only** capability evidence is the Phase 0 non-mutating visibility of the
Data Cloud PSL and the `DataStream`, `DataStreamDefinition`, `MktDataLakeObject`,
`MktDataLakeMapping`, and `MktCalculatedInsight*` Tooling entities. It shows that
endpoints/entities are visible to the authorized user; it does not prove Data 360
provisioning, workspace access, permissions, supported source type, configuration,
runtime output, Apex/API consumption, or deployment support. No org contact or
mutation occurred for this phase.

Every configuration below is **proposed and unexecuted/manual-only**. Record exact
Setup navigation only when it is observed in the approved org or verified against
current official Salesforce documentation immediately before execution; this design
intentionally does not invent navigation.

## Proposed native chain

`data/data360/*.csv` local fixture → proposed synthetic Data Stream → proposed
`TrackingOpsTelemetryInput` DLO → proposed custom `TrackingOpsTelemetryEvent` DMO
→ logical-key relationship to Asset and Implementation → proposed
`TrackingOpsTelemetryEvidence` Calculated Insight (or observed supported
equivalent) → a future approved `Data360TelemetryProvider`.

The CSV fixture is only a proposed source input. It is prominently marked **NOT
INGESTED** and must never be described as Data 360 data until ingestion evidence
exists. No identity resolution is designed: telemetry is related only to an
implementation and customer Asset.

## Canonical keys and relationships

| Logical key | Fixture value(s) | Proposed relationship target | Provider rule |
|---|---|---|---|
| `implementation_key` | `LCI-FY27-IMPLEMENTATION` | `Implementation__c.Telemetry_Key__c` | Resolve to an `Implementation__c` ID at runtime; never store Salesforce IDs in fixture/DLO input. |
| `asset_key` | `LCI-FY27-WEB-PROD`, `LCI-FY27-IOS-PROD`, `LCI-FY27-ANDROID-PROD` | `Asset.Telemetry_Key__c` | Resolve to an Asset ID and verify that it belongs to the resolved implementation. |

An unmapped, duplicated, or cross-implementation key is not eligible evidence.
The future provider must return an explicit structured failure rather than bind it
to an arbitrary record or return a false Pass.

## Field-level proposed mapping

| Fixture field | Proposed DLO field | Proposed custom DMO field | Purpose |
|---|---|---|---|
| `implementation_key` | `implementation_key` (Text) | `implementation_key` (Text) | Implementation correlation |
| `asset_key` | `asset_key` (Text) | `asset_key` (Text) | Asset correlation |
| `platform` | `platform` (Text) | `platform` (Text) | Web/iOS/Android evidence |
| `event_name` | `event_name` (Text) | `event_name` (Text) | Tracking-plan event match |
| `event_id` | `event_id` (Text) | `event_id` (Text) | Duplicate calculation |
| `event_occurred_at` | `event_occurred_at` (DateTime) | `occurred_at` (DateTime) | Last-seen / validation window |
| `source_received_at` | `source_received_at` (DateTime) | `received_at` (DateTime) | Source freshness/latency observation |
| `order_id` | `order_id` (Text) | `order_id` (Text) | Required purchase property |
| `order_value` | `order_value` (Decimal) | `order_value` (Decimal) | Required purchase property; blank is missing, not zero |
| `currency` | `currency` (Text) | `currency` (Text) | Required purchase property |
| `consent_state` | `consent_state` (Text) | `consent_state` (Text) | Required purchase property |

The DMO grain is one accepted raw telemetry row. Field names and object names are
design names only and must be reconciled to the names/options actually offered by
the approved Data 360 workspace.

## Proposed evidence aggregate

Use a Calculated Insight if the approved org supports a consumable result; otherwise
use only an observed, supported equivalent and record why. Group by implementation
key, Asset key, platform, event, and property name. Emit event rows (`property_name`
null) plus four property rows for every `purchase_completed` group.

| Output | Calculation / meaning |
|---|---|
| `observed_count` | Raw-row count in the group/window |
| `last_seen_at` | Maximum `occurred_at` |
| `source_last_received_at` | Maximum `received_at`; preserves source freshness boundary |
| `evidence_at` | `last_seen_at` persisted to `Validation_Run__c.Evidence_At__c`; never substitute validation completion time or source receipt time |
| `duplicate_rate_percent` | `(raw rows - distinct event_id) / raw rows × 100` |
| `valid_property_rate_percent` | Valid values / raw rows × 100; `order_value` requires nonblank parseable decimal |
| `data_type` | `String` or `Decimal` for property rows; null for event rows |
| `external_evidence_id` | Stable aggregate identity containing batch/window/group dimensions |

The provider persists `last_seen_at` as `Validation_Run__c.Evidence_At__c`, the
authoritative observed-evidence timestamp used by the validation and go-live
freshness controls. Source freshness remains separately exposed in evidence/audit
output as `source_last_received_at`; if it cannot be retrieved, the native provider
must fail as insufficient/unavailable evidence, not silently treat event time as
ingestion freshness.

## Existing validator consumption contract

The existing `TelemetryEvidenceProvider` accepts implementation Salesforce IDs and
window bounds and returns `TelemetryEvidence`. A future native provider may be
implemented **only after** native aggregate access is verified and implementation is
approved. It must:

1. Resolve requested IDs to the canonical keys above, query the approved aggregate
   for those keys and the requested window, then resolve returned keys back to IDs.
2. Map aggregate fields to DTO fields: `observed_count` → `observedCount`,
   `last_seen_at` → `lastSeenAt`, `duplicate_rate_percent` → `duplicateRate`,
   `valid_property_rate_percent` → `validPropertyRate`, and `data_type` →
   `dataType`; set `sourceType` exactly to `Data 360` and pass `external_evidence_id`.
3. Return an empty list only for a successful query with no matching evidence. The
   current validator then produces `Insufficient Evidence`; it must not return Pass.
4. Persist `evidenceAt` from the aggregate's `last_seen_at` to
   `Validation_Run__c.Evidence_At__c`; never use action completion time as evidence
   freshness. Preserve `source_last_received_at` separately for source freshness.
5. Throw a named, actionable provider error for unavailable aggregate access,
   authorization failure, unknown/ambiguous keys, missing required aggregate fields,
   query failure, or unsupported consumption path. Do not add a fake runtime
   provider as part of this native extension design.

The deployed `TelemetryEvidenceProviderFactory` currently selects the verified
synthetic `CoreTelemetryProvider`. Its native `Data360` branch remains manual-only
and returns `DATA360_PROVIDER_MANUAL_ONLY` until this gate is completed.

## Freshness, latency, reload, and failure behavior

The synthetic rows have the fixed repository anchor `2027-01-15T12:00:00Z`; they
are not live evidence. The validator freshness threshold is evaluated against
`lastSeenAt` at execution time. Therefore an approved demonstration must either
validate with an approved window at that anchor or create a new governed synthetic
batch with documented expected aggregates. It must not silently alter fixture times.

End-to-end latency (source upload/receipt → stream processing → DLO/DMO mapping →
aggregate availability → provider query) is **unknown until measured**. Record each
timestamp and measured duration during approved execution. A reload/replay must use
a distinct, documented batch identity or an explicitly documented replacement
policy; otherwise raw-row counts and duplicate rates can change. Do not merge a
corrected file into the initial window and call it corrected validation.

If stream processing, mapping, aggregate refresh, relationship resolution, or
provider access fails, stop validation with explicit unavailable/insufficient
evidence, preserve the error/correlation evidence, and require human remediation.
No LLM or consumer may infer a metric from local fixture contents.

## Fixture reconciliation rules

The contract in `data/data360/trackingops-telemetry-mapping.yaml` is the source of
truth for local reconciliation. Before native consumption is accepted, compare the
aggregate output to the fixture expectation by key/window:

- Initial: 16 raw rows; Web `checkout_started` count 2, distinct event IDs 1,
  duplicate rate 50%; Android `purchase_completed.order_value` count 1, valid rate
  0%, type `Decimal`.
- Corrected: 15 raw rows; Web `checkout_started` count 1, duplicate rate 0%; Android
  `purchase_completed.order_value` count 1, valid rate 100%, type `Decimal`.
- Both: all five event names appear on every Asset. Only the two stated defects may
  cause the initial validation findings when requirements/configuration match the
  project specification.

Record the actual aggregate query/output (redacted), validation execution IDs, and
any precision/rounding differences. A mismatch blocks provider implementation.

## Evidence checklist for a later approved native build

- [ ] Approved authorization and observed/current-official setup path recorded.
- [ ] Data 360 provisioning, workspace access, and intended-user permissions shown.
- [ ] Synthetic Data Stream configuration and source schema recorded; no non-synthetic data.
- [ ] Created DLO and DMO shown with field mapping and accepted-row/error evidence.
- [ ] Logical-key relationships proven for all three Assets and the implementation; no identity resolution.
- [ ] Calculated Insight/supported aggregate configuration and output shown.
- [ ] Source receipt, mapping, aggregate-refresh, and provider-query latency measured.
- [ ] Initial/corrected aggregate outputs reconcile exactly to the local contract.
- [ ] Supported, authorized provider access mechanism is observed before code is written.
- [ ] Provider tests cover no result, unavailable access, ambiguous key, stale evidence, and both fixture states.
- [ ] Provider output is consumed by deterministic validator; failures do not claim readiness.
