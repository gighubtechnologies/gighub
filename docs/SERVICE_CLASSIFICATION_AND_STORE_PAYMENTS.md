# Gighub service classification and mobile payment policy

Status: implementation requirements; not a claim of store approval or payment-provider certification.

## Product scope

Gighub supports:
- Physical/offline services performed outside the app.
- Digital freelance deliverables such as designs, documents, software and websites.
- Live one-to-one online sessions.
- Other online services, including recorded, reusable or multi-recipient digital services.

Every listing and order must carry a server-validated service classification. Do not infer the classification solely from free-form listing text or let the buyer switch it at checkout.

## Required listing fields

- `service_delivery_type`: `physical_offline`, `digital_deliverable`, `live_one_to_one`, or `other_digital_service`.
- `delivery_location`: required for physical/offline services; optional/forbidden as appropriate for online services.
- `is_live`, `is_one_to_one`, `is_recorded_or_replayable`: explicit structured flags for live sessions.
- `deliverable_format`: structured file/service description for digital deliverables.
- A clear buyer-facing description of what is supplied, when, and where it is consumed.

The server must validate combinations and store an immutable classification snapshot on each order so a later listing edit cannot change the payment rules for an existing order.

## Checkout routing — conservative default

1. Physical/offline services: use an approved external payment provider such as Eversend, subject to its written approval for Gighub's marketplace/escrow model and Uganda payment rails. Google Play Billing is not used for physical services. Apple's rules permit non-IAP payment methods for services consumed outside the app.
2. Live, real-time, one-to-one services between two individuals that are not recorded or replayable: may qualify for non-IAP payment treatment under Apple's person-to-person services rule and Google Play's one-to-one online paid service exception. Enforce all conditions; otherwise classify as digital.
3. Digital deliverables and other online/digital services: treat as potentially in-app digital services. Do not route these to Eversend inside the native app until the current Apple/Google rules, market availability and any applicable program/exception have been confirmed. Implement platform-specific billing adapters or a compliant consumption-only experience as legally/policy reviewed.
4. One-to-few or one-to-many live services, recorded/replayable sessions, subscriptions, app features and digital content consumed in-app: default to store billing where required.
5. Never disguise a digital service as physical, use a fake SKU, or direct users to prohibited external checkout links.

## Financial invariants

- BlindPay remains the authoritative escrow and ledger system; Gighub does not maintain a second spendable wallet.
- A store billing purchase and an Eversend payment must both be verified server-side before any order can be marked funded.
- Store purchase receipts/tokens must be validated server-side with the relevant store API and linked to an immutable order/payment record.
- Eversend acceptance or a browser redirect is not settlement. Require verified webhook and/or authenticated transaction lookup, idempotency and reconciliation.
- Provider payout/release requires completed work, authorised buyer approval or an explicitly governed dispute outcome, verified beneficiary, sufficient settled escrow and idempotent payout execution.
- Never use simulated funding as production settlement. Do not enable real collections or payouts until the provider's sandbox/test process and account contract are confirmed.

## Required automated test cases

- Each service classification maps to the intended platform payment route.
- Reject malformed or conflicting service flags.
- Existing order classification cannot be changed by editing the listing.
- Digital SKU cannot be routed to Eversend by a client-supplied flag.
- Live one-to-one exception rejected if group, recorded, replayable or not real-time.
- Store receipt invalid/duplicate/refunded/revoked and wrong-product cases.
- Eversend invalid signature, duplicate/replayed webhook, amount/currency/reference mismatch, delayed success, failure and reversal.
- Unauthorised buyer/provider/admin, wrong order, incomplete job, open dispute, frozen escrow, insufficient funds and duplicate payout.
- Customer/provider/admin RLS isolation and private file access.

## Store policy references

- Apple App Review Guidelines: https://developer.apple.com/app-store/review/guidelines/
- Google Play Payments policy: https://support.google.com/googleplay/android-developer/answer/9858738
- Google Play billing policy FAQ: https://support.google.com/googleplay/android-developer/answer/10281818

These policies change. Re-check them immediately before submission and obtain qualified advice on marketplace-specific payment treatment.
