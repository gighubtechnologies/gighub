# Eversend collection and payout setup

Status: **BLOCKED ON PROVIDER CONFIRMATION.** Gighub and BlindPay will use Eversend as the external payment provider, but we are still waiting for Eversend to confirm the exact API product and account entitlements for Peter's account.

## What is known

- The account dashboard displayed a Developers v1 area, Client ID / Client Secret fields, webhook settings and IP allowlisting.
- Historical account activity showed UGX mobile-money collections and a UGX payout.
- These observations do not prove which API product is enabled for the intended integration or whether all required Uganda rails are enabled.
- The newer Eversend Platform API is a separate API surface from the Developers v1 reference. Their authentication, endpoints, payloads and webhook contracts must not be mixed.
- Credentials previously exposed in chat were reported as rotated. Only the replacement secrets may be used, and only after the provider contract is confirmed.

## Provider confirmation required

Wait for written confirmation from Eversend/Bwanika of:
1. Exact API product/version and base URL enabled for Peter's account.
2. Authentication method and credential type.
3. Sandbox/test access and approved non-financial test procedure.
4. Uganda collection support and payout support for MTN MoMo, Airtel Money and bank transfer.
5. Exact collection, quote and payout request/response schemas.
6. Fees, limits, settlement timing, OTP/phone verification and supported banks.
7. Idempotency requirements and transaction lookup/reconciliation endpoints.
8. Webhook URL registration, signature header/algorithm and event types.
9. Required server egress IPs and account approval status.

Do not infer the selected API from the dashboard's Client ID / Client Secret fields. Do not call either API product until Eversend confirms the correct account-specific contract.

## Architecture

- Gighub remains the marketplace web and mobile application.
- BlindPay remains the wallet and escrow orchestration layer and the authoritative release ledger.
- Eversend remains the external payment rail.
- Gighub must not create a second spendable balance or release escrow independently of BlindPay.
- Provider payouts must be tied to a verified BlindPay release after job completion and dispute checks.
- MTN MoMo, Airtel Money and bank transfer remain the required Uganda payment routes, subject to Eversend account enablement.

## Security and deployment gates

- Keep live collections and payouts disabled.
- Do not put provider credentials in Vite variables, frontend code, Android resources, GitHub, logs or chat.
- Store confirmed credentials only in Supabase Edge Function secrets.
- Do not deploy a diagnostic or payment function until its exact API contract, secret requirements and authentication model are reviewed.
- The old webhook URL belongs to a discontinued project and uses plain HTTP. Replace it only after a new HTTPS receiver is deployed and tested.
- Do not change IP allowlisting until the actual deployed server egress IP is verified.
- If no sandbox exists, obtain a written Eversend-approved test procedure. Do not use real customer money for developer testing.

## Current implementation status

- Eversend collection endpoint remains a fail-closed placeholder.
- Webhook code currently verifies and records events only under the legacy Developers v1 HMAC-SHA512 assumption; that signature contract is not approved for production until Eversend confirms it.
- The read-only connectivity diagnostic currently targets Developers v1; do not deploy or invoke it until Eversend confirms that this is the selected API.
- Webhook events do not currently reconcile into BlindPay balances or escrow.
- No live collection or payout has been initiated.
- No Eversend API request has been made with the rotated credentials.
- No payment provider secret has been added to source control.

## Next steps after Eversend replies

1. Review the provider's written response and API specification.
2. Update the adapter and webhook verification to match only the confirmed product.
3. Define and test the Gighub-to-BlindPay server-to-server release contract.
4. Test in Eversend sandbox or the provider-approved non-production procedure.
5. Verify webhook idempotency, reconciliation, duplicate requests, timeouts, failures and reversals.
6. Enable production only after a controlled test plan and Peter's explicit approval.
