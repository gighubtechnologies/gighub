// Deliberately fail-closed placeholder.
//
// This endpoint previously contained code that could initiate a live Eversend
// collection. It must not be deployed or enabled until the BlindPay escrow
// contract, durable webhook reconciliation, idempotency controls, and an
// Eversend-approved non-production test procedure are complete.
//
// Keep the customer-facing collection flow disabled in the meantime.

const json = (body: unknown, status = 503) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json", "Cache-Control": "no-store" },
  });

Deno.serve((req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", {
      headers: {
        "Access-Control-Allow-Origin": "null",
        "Access-Control-Allow-Methods": "POST, OPTIONS",
        "Access-Control-Allow-Headers": "authorization, apikey, content-type",
      },
    });
  }

  if (req.method !== "POST") return json({ error: "Method not allowed." }, 405);

  return json({
    error: "Collections are temporarily disabled.",
    code: "PAYMENTS_NOT_READY",
    message: "Secure escrow and payment reconciliation must be completed before collections can be enabled.",
    money_moved: false,
  });
});
