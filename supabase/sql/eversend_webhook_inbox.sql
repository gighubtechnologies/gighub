-- Draft SQL for the isolated development environment only.
-- Do not apply to either production Supabase project until reviewed and approved.

create table if not exists public.eversend_webhook_events (
  id uuid primary key default gen_random_uuid(),
  provider text not null default 'eversend' check (provider = 'eversend'),
  event_fingerprint text not null check (event_fingerprint ~ '^[a-f0-9]{64}$'),
  event_type text,
  provider_transaction_id text,
  transaction_ref text,
  event_status text,
  amount numeric(20, 4),
  currency text,
  event_metadata jsonb not null default '{}'::jsonb,
  processing_status text not null default 'received'
    check (processing_status in ('received', 'processing', 'processed', 'failed', 'manual_review')),
  received_at timestamptz not null default now(),
  verified_at timestamptz not null default now(),
  processed_at timestamptz,
  error_code text,
  constraint eversend_webhook_events_provider_fingerprint_key
    unique (provider, event_fingerprint)
);

create index if not exists eversend_webhook_events_transaction_id_idx
  on public.eversend_webhook_events (provider_transaction_id)
  where provider_transaction_id is not null;

create index if not exists eversend_webhook_events_transaction_ref_idx
  on public.eversend_webhook_events (transaction_ref)
  where transaction_ref is not null;

create index if not exists eversend_webhook_events_received_at_idx
  on public.eversend_webhook_events (received_at desc);

alter table public.eversend_webhook_events enable row level security;

revoke all on table public.eversend_webhook_events from public, anon, authenticated;
grant all on table public.eversend_webhook_events to service_role;

comment on table public.eversend_webhook_events is
  'Verified Eversend webhook inbox. Events are not financial ledger entries; reconciliation must separately validate provider transaction status and BlindPay release state.';
