-- Keep administrator authority outside user-editable profile fields.
-- This migration is committed for review only; it is not applied to production here.

create table if not exists public.gighub_admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id) on delete set null
);

-- Provision the administrator explicitly confirmed by the project owner.
insert into public.gighub_admin_users (user_id, active)
select id, true
from auth.users
where lower(email) = lower('wandageijoshua@gmail.com')
on conflict (user_id) do update set active = excluded.active;

do $
begin
  if not exists (
    select 1 from public.gighub_admin_users
    where user_id = (select id from auth.users where lower(email) = lower('wandageijoshua@gmail.com'))
      and active = true
  ) then
    raise exception 'The owner-confirmed administrator account was not found; refusing to provision an empty admin allowlist.';
  end if;
end;
$;

create table if not exists public.admin_moderation_audit (
  id uuid primary key default gen_random_uuid(),
  actor_user_id uuid not null references auth.users(id),
  action text not null,
  target_type text not null check (target_type in ('user', 'service')),
  target_id uuid not null,
  outcome text not null default 'pending' check (outcome in ('pending', 'succeeded', 'failed')),
  created_at timestamptz not null default now(),
  completed_at timestamptz
);

create index if not exists admin_moderation_audit_actor_created_idx
  on public.admin_moderation_audit (actor_user_id, created_at desc);
create index if not exists admin_moderation_audit_target_idx
  on public.admin_moderation_audit (target_type, target_id, created_at desc);

alter table public.gighub_admin_users enable row level security;
alter table public.admin_moderation_audit enable row level security;

revoke all on table public.gighub_admin_users from anon, authenticated;
revoke all on table public.admin_moderation_audit from anon, authenticated;
grant all on table public.gighub_admin_users to service_role;
grant all on table public.admin_moderation_audit to service_role;

-- A user's own profile must never be able to grant itself administrator or
-- moderation privileges by changing fields used elsewhere for authorization.
create or replace function public.guard_profile_privileged_fields()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user not in ('postgres', 'service_role') and (
    new.user_type is distinct from old.user_type
    or new.role is distinct from old.role
    or new.is_admin is distinct from old.is_admin
    or new.is_approved is distinct from old.is_approved
    or new.is_banned is distinct from old.is_banned
    or new.is_deleted is distinct from old.is_deleted
    or new.is_verified_provider is distinct from old.is_verified_provider
    or new.payment_status is distinct from old.payment_status
  ) then
    raise exception 'Privileged profile fields can only be changed by trusted server operations.'
      using errcode = '42501';
  end if;

  return new;
end;
$$;

drop trigger if exists guard_profile_privileged_fields on public.profiles;
create trigger guard_profile_privileged_fields
before update on public.profiles
for each row execute function public.guard_profile_privileged_fields();

-- Remove the permissive policy that allowed any caller to write any service row.
drop policy if exists "Allow all" on public.services;
drop policy if exists "Allow authenticated insert services" on public.services;
drop policy if exists "Admin can delete services" on public.services;

create policy "Providers can insert their own services"
on public.services
for insert
to authenticated
with check (
  exists (
    select 1
    from public.profiles p
    where p.id = provider_id
      and p.user_id = (select auth.uid())
  )
);

create policy "Providers can update their own services"
on public.services
for update
to authenticated
using (
  exists (
    select 1
    from public.profiles p
    where p.id = provider_id
      and p.user_id = (select auth.uid())
  )
)
with check (
  exists (
    select 1
    from public.profiles p
    where p.id = provider_id
      and p.user_id = (select auth.uid())
  )
);

-- Providers may edit their own listing, but cannot approve it themselves.
create or replace function public.guard_service_moderation_fields()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user not in ('postgres', 'service_role') then
    if tg_op = 'INSERT' then
      new.status := 'pending';
      new.is_active := false;
    elsif new.status is distinct from old.status
      or new.is_active is distinct from old.is_active then
      raise exception 'Service approval and visibility can only be changed by trusted server operations.'
        using errcode = '42501';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists guard_service_moderation_fields on public.services;
create trigger guard_service_moderation_fields
before insert or update on public.services
for each row execute function public.guard_service_moderation_fields();
