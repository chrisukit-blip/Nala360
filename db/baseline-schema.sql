-- Baseline schema reconstruction for the Nala 360 development database.
-- Verified empty tables before tenant redesign. Not a data dump.
-- Only use against a blank schema, never to overwrite live data.
create table public.profiles (
 user_id uuid primary key references auth.users(id) on delete cascade,
 business_name text not null default '', details jsonb not null default '{}'::jsonb,
 created_at timestamptz not null default now());
create table public.clients (
 id uuid primary key default gen_random_uuid(), user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
 name text not null, details jsonb not null default '{}'::jsonb, created_at timestamptz not null default now());
create table public.quotes (
 id uuid primary key default gen_random_uuid(), user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
 sector text not null check (sector in ('edilizia','eventi','formazione')), client_name text not null default '',
 status text not null default 'draft' check(status in ('draft','sent','accepted','rejected')),
 details jsonb not null default '{}'::jsonb, items jsonb not null default '[]'::jsonb check(jsonb_typeof(items)='array'),
 created_at timestamptz not null default now());
alter table public.profiles enable row level security;
alter table public.clients enable row level security;
alter table public.quotes enable row level security;
revoke all on public.profiles,public.clients,public.quotes from anon,authenticated,public;
grant select,insert,update,delete on public.profiles,public.clients,public.quotes to authenticated;
create policy own_rows on public.profiles for all to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
create policy own_rows on public.clients for all to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
create policy own_rows on public.quotes for all to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
create index on public.clients(user_id);
create index on public.quotes(user_id);
