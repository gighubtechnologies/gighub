# Eversend account verification — 12 December 2026

## Evidence reviewed

The developer dashboard supplied by the account operator showed:
- A Developers v1 page linking to the Eversend API Reference at https://eversend.readme.io/.
- The API base URL https://api.eversend.co/v1.
- Client ID / Client Secret authentication fields.
- Webhook endpoint and signing-secret settings.
- IP whitelist configuration.

The business dashboard transaction history showed prior UGX mobile-money collections and a UGX payout. This confirms historical account activity only. It does not prove which API product or endpoints processed those transactions, nor that collections and payouts are enabled for Gighub's API integration.

## API product selection — PENDING

**No Eversend API product is approved for implementation yet. We are waiting for Eversend to reply with written, account-specific confirmation.**

The dashboard's Developers v1 page and Client ID / Client Secret fields are evidence of a Developers v1 interface, but they do not establish whether Peter's account is provisioned for the newer Platform API or which product Eversend expects Gighub and BlindPay to use.

Do not select or mix either API contract based on dashboard appearance or public documentation alone. In particular:
- Do not assume Developers v1 (clientId / clientSecret, /v1/auth/token) is the approved integration.
- Do not assume Platform API (sk_test_ / sk_live_ or rail-based payloads) is enabled for Peter's account.
- Do not implement collections, payouts, quotes or provider-specific webhook processing until Eversend confirms the exact product and contract.

Request written confirmation of:
1. Exact API product, version and base URL for Peter's account.
2. Authentication method and credential type.
3. Test/sandbox availability and how to obtain test credentials.
4. Uganda collection and payout support for MTN MoMo, Airtel Money and bank transfer.
5. Exact request/response schemas, fees, limits, quote flow and idempotency requirements.
6. Webhook registration, signature header/algorithm and event lifecycle.
7. Account approval and any IP allowlisting or OTP requirements.

## Security and environment status

- Credentials and a webhook signing secret were previously exposed in chat. Use only rotated values; never commit credentials or place them in Vite/Android client variables.
- Sandbox/test availability is not confirmed. Historical successful transactions do not prove a sandbox exists.
- The old webhook target belongs to a discontinued project and uses plain HTTP. Do not reuse it for production.
- Confirm the deployed server's actual egress IP with the hosting provider before changing any IP allowlist.
- Do not place secrets in GitHub, logs, browser code or chat. Store approved credentials only in the appropriate Supabase Edge Function secrets after the API contract is confirmed.

## Safe implementation sequence

1. Wait for Eversend's written account-specific API confirmation.
2. Confirm sandbox/test credentials or obtain an Eversend-approved test procedure. Never use customer funds as a developer test.
3. Inspect the confirmed API specification before implementing authentication, collections, payouts or webhook verification.
4. Build and test the HTTPS webhook receiver using the confirmed signature contract and idempotent event storage.
5. Reconcile verified Eversend events with BlindPay's authoritative escrow ledger; do not create a second spendable balance in Gighub.
6. Run non-financial/read-only checks first. Do not initiate a real collection or payout without Peter's explicit authorization and a controlled test plan.
7. Replace the obsolete webhook URL only after the new endpoint is deployed and verified.

## Not yet done

- No API request has been made with Peter's rotated credentials.
- No collection, payout or quote has been initiated.
- No new webhook URL or IP whitelist setting has been configured.
- No live payment has been enabled.
