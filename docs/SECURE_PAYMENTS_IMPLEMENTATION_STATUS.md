# Secure payments implementation status

## Scope
Gighub is the customer-facing marketplace. BlindPay is the authoritative escrow/release ledger. Eversend Developers API v1 is the external collection/payout provider. The two Supabase projects remain separate.

## Safety changes in this branch
- Removed browser-side wallet balance credits and withdrawals from `DashboardWallet.jsx`.
- Deposit/withdraw handlers now fail closed with an explanatory message until server-side payment operations exist.
- No client-side action can mark an Eversend collection or payout as successful.
- No live payment, payout, webhook setting, credential, IP whitelist, or production database change has been made.

## Verified Eversend Developers v1 facts
- Official base URL: `https://api.eversend.co/v1`.
- Authentication: clientId/clientSecret to `GET /v1/auth/token`, then bearer token.
- Uganda mobile-money collection is documented at `POST /v1/collections/momo`, with phone, amount, country=UG, currency=UGX, and optional client transactionRef.
- Payouts use quote-first `POST /v1/payouts/quotation`, then `POST /v1/payouts`.
- Webhooks use `X-Eversend-Signature`, HMAC-SHA512 over the exact raw body.
- The account dashboard showed mobile-money collection and payout transactions in UGX and +256 numbers. It did not identify MTN vs Airtel separately.
- No sandbox/test-mode was visible in the account dashboard.

Official references:
- https://eversend.readme.io/reference/api-overview
- https://eversend.readme.io/reference/authentication-1
- https://eversend.readme.io/reference/mobile-money-collection
- https://eversend.readme.io/reference/create-payout-quotation
- https://eversend.readme.io/reference/webhooks

## Live schema incompatibility
The Gighub and BlindPay live Supabase schemas do not match the richer repository schema/escrow assumptions. In particular, live BlindPay currently has only basic order, wallet, transaction and audit columns; the provider chain, locked escrow ledger, release approvals and idempotent webhook event model are not present. Therefore, do not deploy the repository schema wholesale or call its SQL functions against production.

## Remaining implementation gates
1. Define and review a new BlindPay migration that adds a double-entry ledger, release intents, provider transaction references, idempotency constraints, webhook event inbox and audit trail without rewriting existing records.
2. Add server-only Gighub-to-BlindPay authentication and an explicit job/order mapping.
3. Add Eversend Edge Functions for quote, collection initiation, payout submission guarded by BlindPay approval, webhook verification and reconciliation. Keep all provider secrets server-side.
4. Apply migrations to isolated development projects first; run schema, RLS, duplicate-event, invalid-signature, amount-mismatch, retry and timeout tests.
5. Obtain Eversend written confirmation of sandbox availability, supported Uganda mobile networks, collection OTP whitelist status, fees/limits, reversals and marketplace/escrow use.
6. Deploy the HTTPS webhook endpoint, verify it, then replace the obsolete HTTP webhook URL in the Eversend dashboard with user approval.
7. Only after test sign-off, request explicit approval for production migrations/deployment and any live financial test.

## Not authorised / not done
No real collection or payout, no transfer of funds, no production migration, no production RLS change, no Edge Function deployment, no Vercel deployment, no secret rotation, and no Eversend dashboard settings change.
