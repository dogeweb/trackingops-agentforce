# Synthetic data specification

All names and values are fictional.

## Determinism rules

This is an input specification only: it creates no org records. A later seed utility must use these stable logical keys, calculate dates from the documented anchor, and resolve all Salesforce IDs at runtime.

- Fixture anchor: `2027-01-15T12:00:00Z`.
- Opportunity closes on `2027-01-15`; target go-live is `2027-02-14` (30 calendar days later).
- All generated execution IDs and idempotency keys use stable logical keys, never Salesforce record IDs.

## CRM

- Account: `LumenCasa Italia S.p.A. (Synthetic)`
- Contacts: `Giulia Bianchi` (executive sponsor), `Marco Conti` (technical owner), and `Elena Russo` (analytics owner)
- Opportunity: `LumenCasa Digital Analytics Rollout FY27`
- Products: Web Analytics, Mobile Analytics
- Assets:
  - `lumencasa.example - Production Web`
  - `LumenCasa iOS - Production`
  - `LumenCasa Android - Production`

## Tracking plan

Events: `page_view`, `product_viewed`, `add_to_cart`, `checkout_started`, `purchase_completed`.

Required purchase properties: `order_id` String, `order_value` Decimal, `currency` String, `consent_state` String.

| Logical key | Deterministic value |
|---|---|
| Implementation source key | `LCI-FY27-IMPLEMENTATION` |
| Web asset key | `LCI-FY27-WEB-PROD` |
| iOS asset key | `LCI-FY27-IOS-PROD` |
| Android asset key | `LCI-FY27-ANDROID-PROD` |
| Initial validation execution ID | `LCI-FY27-VALIDATION-INITIAL` |
| Corrected validation execution ID | `LCI-FY27-VALIDATION-CORRECTED` |

The later Flow/Apex implementation derives Task, Case remediation, and recommendation execution keys from the appropriate logical key plus a fixed work type/finding key. It must not concatenate org IDs or user IDs into those keys.

## Initial deliberate defects

1. Android `purchase_completed` is missing `order_value`.
2. Web `checkout_started` has an abnormal duplicate rate.

Expected result: Not Ready, one approved blocker Case, one remediation Task, evidence-linked recommendation audit.

## Corrected batch

The corrected synthetic batch includes valid Android `order_value` and a normal Web duplicate rate. Revalidation passes only when freshness, sign-off, required Tasks, and critical-finding gates also pass.
