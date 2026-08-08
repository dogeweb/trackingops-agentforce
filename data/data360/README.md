# Proposed Data 360 ingestion fixtures

> **PROPOSED DATA 360 INPUT — NOT INGESTED**

> **Synthetic data only.** These files are local design inputs, not Data 360
> metadata, a Data Stream, a Data Lake Object (DLO), a Data Model Object (DMO),
> or evidence of an ingestion.

## Files

| File | Intended demo state | Rows | Expected result after the proposed aggregate |
|---|---:|---:|---|
| `lumencasa-initial-defects.csv` | Initial failing batch | 16 | Android purchase `order_value` valid-property rate = 0%; Web `checkout_started` duplicate rate = 50% |
| `lumencasa-corrected.csv` | Corrected batch | 15 | Android purchase `order_value` valid-property rate = 100%; Web `checkout_started` duplicate rate = 0% |
| `trackingops-telemetry-mapping.yaml` | Design crosswalk | n/a | Defines the proposed source → DLO → DMO → normalized evidence contract |

## Data dictionary

| Column | Meaning | Rules |
|---|---|---|
| `implementation_key` | Stable logical implementation key | `LCI-FY27-IMPLEMENTATION`; not a Salesforce ID |
| `asset_key` | Stable logical Asset key | One of the three keys in `docs/SYNTHETIC_DATA_SPEC.md`; not a Salesforce ID |
| `platform` | Telemetry platform | `Web`, `iOS`, or `Android` |
| `event_name` | Tracking-plan event | One of the five approved demo events |
| `event_id` | Source event identity | Duplicate detection groups by implementation, asset, event name, and event ID within the validation window |
| `event_occurred_at` | Event time in UTC | ISO-8601 UTC timestamp |
| `source_received_at` | Source receipt time in UTC | ISO-8601 UTC timestamp; proposed source-freshness measure |
| `order_id` | Purchase identifier | Populated only for `purchase_completed` in this compact fixture |
| `order_value` | Purchase value | Decimal text when valid; blank is invalid/missing, not zero |
| `currency` | Purchase currency | String when applicable |
| `consent_state` | Consent state | String when applicable |

All values are CSV-safe: no embedded commas, JSON, formulas, person identifiers,
Salesforce IDs, tokens, or URLs. Blank non-applicable fields are intentional.

## Deterministic reconciliation

The proposed aggregate counts raw rows. It emits one event-level summary for every
`implementation_key`/`asset_key`/`event_name` group and property-level summaries
for each required purchase property. Duplicate rate is:

`(raw_row_count - distinct_event_id_count) / raw_row_count * 100`

The initial Web checkout group has two rows with the same `event_id`: `(2 - 1) / 2
* 100 = 50%`. The initial Android purchase group has one blank `order_value`: `0 /
1 * 100 = 0%` valid. The corrected groups produce 0% and 100%, respectively.

The timestamps use the repository's fixed `2027-01-15T12:00:00Z` fixture anchor.
They are not current runtime evidence. Before an approved native validation, an
operator must use an approved validation window matching this fixture anchor or
generate a newly approved synthetic batch and record its expected aggregates; do
not silently rewrite these source rows.
