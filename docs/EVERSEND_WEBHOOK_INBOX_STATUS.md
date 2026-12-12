# Eversend webhook inbox — implementation status

## Implemented on this feature branch
- Added `supabase/functions/eversend-webhook/index.ts`.
- Verifies `X-Eversend-Signature` as HMAC-SHA512 over the exact raw request bytes before parsing JSON.
- Uses constant-time byte comparison and rejects malformed or invalid signatures.
- Limits request bodies to 256 KiB.
- Persists a minimal, redacted event record with a SHA-256 body fingerprint and a unique provider/fingerprint key.
- Duplicate deliveries are acknowledged without creating duplicate inbox rows.
- Acknowledges only after persistence succeeds; storage errors return 500 so the provider can retry.
- Does not update Gighub payments, wallet balances, job state, or BlindPay escrow.
- Added Deno tests for valid signatures, wrong secrets, body tampering, and malformed signatures.
- Replaced the dormant collection function source with a fail-closed placeholder. It must not be deployed until the BlindPay payment/release workflow is complete.

## Required database object
The draft SQL at `supabase/sql/eversend_webhook_inbox.sql` creates the isolated webhook inbox with RLS enabled and table access restricted to `service_role`. It is a review script, not an applied migration.

## Important operational status
- The existing deployed `eversend-account-check` Edge Function is read-only.
- `eversend-create-collection` is present in the repository but was not listed among deployed Edge Functions at the time of inspection.
- The user reports that `EVERSEND_WEBHOOK_SECRET` has been added. The current connector cannot list Supabase secret names, so this has not been independently verified.
- No Edge Function has been deployed or invoked in this change.
- No database object or migration has been applied.
- No Eversend dashboard webhook URL, signing secret, or IP whitelist has been changed.
- No collection, payout, wallet transfer, or balance mutation has been made.

## Before enabling webhook ingestion
1. Apply the draft SQL only to an isolated development database.
2. Set the webhook secret in that same environment.
3. Deploy the webhook function to the development project only.
4. Test valid, invalid, altered-body, duplicate, malformed JSON, and database-failure cases with synthetic payloads.
5. Confirm with Eversend that its sender uses the documented Developers v1 HMAC-SHA512 format.
6. Deploy to production and update the Eversend dashboard URL only after explicit approval and a successful controlled verification.

## Eversend API contract
This implementation targets Eversend Developers v1 webhook format only. Do not mix it with the separate Eversend Platform API. Provider event signatures and event payloads must be confirmed against the account's current Developers v1 setup.
