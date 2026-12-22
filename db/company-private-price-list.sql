create table public.company_price_items (
 id uuid primary key default gen_random_uuid(),
 company_id uuid not null references public.companies(id),
 trade text not null check (trade in ('Ristrutturazioni','Idraulica','Elettricità','Imbiancatura','Cartongesso','Piastrelle','Parquet','Falegnameria','Serramenti','Altro')),
 name text not null check (length(btrim(name)) between 1 and 200),
 unit text not null check (length(btrim(unit)) between 1 and 40),
 unit_price_cents integer not null check (unit_price_cents between 0 and 100000000),
 is_active boolean not null default true,
 created_at timestamptz not null default now()
);
create unique index company_price_items_unique_name on public.company_price_items(company_id,trade,lower(btrim(name)),lower(btrim(unit)));
alter table public.company_price_items enable row level security;
revoke all on public.company_price_items from anon, authenticated;
grant select on public.company_price_items to authenticated;
grant insert (company_id,trade,name,unit,unit_price_cents,is_active),update (trade,name,unit,unit_price_cents,is_active) on public.company_price_items to authenticated;
create policy price_read on public.company_price_items for select to authenticated using (nala_private.can_access(company_id,true) and exists(select 1 from public.beta_members b where b.user_id=(select auth.uid()) and b.state='active'));
create policy price_create on public.company_price_items for insert to authenticated with check (nala_private.can_access(company_id,true) and exists(select 1 from public.beta_members b where b.user_id=(select auth.uid()) and b.state='active'));
create policy price_update on public.company_price_items for update to authenticated using (nala_private.can_access(company_id,true) and exists(select 1 from public.beta_members b where b.user_id=(select auth.uid()) and b.state='active')) with check (nala_private.can_access(company_id,true) and exists(select 1 from public.beta_members b where b.user_id=(select auth.uid()) and b.state='active'));
