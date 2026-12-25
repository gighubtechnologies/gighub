-- Durable, minimal Eversend webhook event inbox.
-- This table records verified events only; it does not alter wallet or escrow balances.
create table if not exists public.eversend_webhook_events (
  id uuid primary key default gen_random_uuid(),
  provider text not null default 'eversend' check (provider = 'eversend'),
  event_fingerprint text not null check (event_fingerprint ~ '^[0-9a-f]{64}$'),
  event_type text,
  provider_transaction_id text,
  transaction_ref text,
  event_status text,
  amount numeric(20, 6) check (amount is null or amount >= 0),
  currency text,
  event_metadata jsonb not null default '{}'::jsonb,
  processing_status text not null default 'received'
    check (processing_status in ('received', 'pending_reconciliation', 'processed', 'failed')),
  verified_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  constraint eversend_webhook_events_provider_fingerprint_key
    unique (provider, event_fingerprint)
);

create index if not exists eversend_webhook_events_transaction_ref_idx
  on public.eversend_webhook_events (transaction_ref)
  where transaction_ref is not null;

create index if not exists eversend_webhook_events_processing_status_idx
  on public.eversend_webhook_events (processing_status, created_at);

alter table public.eversend_webhook_events enable row level security;
revoke all on table public.eversend_webhook_events from anon, authenticated;
grant all on table public.eversend_webhook_events to service_role;

comment on table public.eversend_webhook_events is
  'Verified Eversend webhook inbox. Events remain pending reconciliation; this table does not move money or update wallet/escrow balances.';
