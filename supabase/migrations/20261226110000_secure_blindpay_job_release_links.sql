-- Secure server-side mapping between a Gighub job and its BlindPay escrow order.
create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to service_role;

-- This is a mapping foundation only: it does not create orders or release funds.

create table if not exists public.blindpay_job_links (
  job_id uuid primary key references public.jobs(id) on delete restrict,
  blindpay_order_id uuid not null unique,
  provider_user_ref text not null
    check (length(trim(provider_user_ref)) between 3 and 200),
  beneficiary_profile_ref text not null
    check (length(trim(beneficiary_profile_ref)) between 3 and 200),
  payout_rail text not null
    check (payout_rail in ('mtn_momo', 'airtel_money', 'bank')),
  currency text not null default 'UGX'
    check (currency = 'UGX'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists blindpay_job_links_order_idx
  on public.blindpay_job_links(blindpay_order_id);

alter table public.blindpay_job_links enable row level security;
revoke all on table public.blindpay_job_links from public, anon, authenticated;
grant all on table public.blindpay_job_links to service_role;

comment on table public.blindpay_job_links is
  'Server-only mapping of a Gighub job to its BlindPay order and verified payout beneficiary references. Populate only from a trusted server-side funding/beneficiary workflow.';

create or replace function private.guard_gighub_job_financial_integrity()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce(auth.role(), '') = 'authenticated' then
    if new.status = 'completed' and old.status is distinct from 'completed' then
      raise exception 'Job completion must be confirmed by the trusted server workflow'
        using errcode = '42501';
    end if;

    if new.status = 'funded' and old.status is distinct from 'funded' then
      raise exception 'A job can only be marked funded by the trusted payment workflow'
        using errcode = '42501';
    end if;

    if old.status <> 'pending' and new.status = 'pending' then
      raise exception 'A funded or active job cannot be reset to pending'
        using errcode = '42501';
    end if;

    if old.status <> 'pending' and new.status = 'cancelled' then
      raise exception 'A funded or active job must use the trusted cancellation workflow'
        using errcode = '42501';
    end if;

    if old.status <> 'pending' and (
      new.client_id is distinct from old.client_id
      or new.provider_id is distinct from old.provider_id
      or new.agreed_amount is distinct from old.agreed_amount
    ) then
      raise exception 'Client, provider, and agreed amount are immutable after funding'
        using errcode = '42501';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists jobs_financial_integrity_guard on public.jobs;
create trigger jobs_financial_integrity_guard
before update on public.jobs
for each row
execute function private.guard_gighub_job_financial_integrity();

comment on function private.guard_gighub_job_financial_integrity() is
  'Prevents browser-authenticated users from marking jobs funded/completed, resetting funded jobs, or changing funded job identity and amount. Trusted service-role workflows perform these transitions.';
