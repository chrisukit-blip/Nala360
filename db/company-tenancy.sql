-- Tenant boundary: all shared records carry a mandatory company_id.
-- Existing tables must be empty before changing their ownership model.
do $$ begin
  if exists(select 1 from public.clients) or exists(select 1 from public.quotes) then
    raise exception 'Migration halted: shared records require an explicit backfill';
  end if;
end $$;
create schema nala_private;
revoke all on schema nala_private from public, anon, authenticated;
grant usage on schema nala_private to authenticated;

create table public.companies (
 id uuid primary key default gen_random_uuid(),
 name text not null check(length(btrim(name)) > 0),
 created_by uuid references auth.users(id) on delete set null default auth.uid(),
 created_at timestamptz not null default now()
);
create table public.company_members (
 company_id uuid not null references public.companies(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 role text not null check(role in ('owner','admin','member')),
 created_at timestamptz not null default now(),
 primary key(company_id,user_id)
);
create index company_members_user_idx on public.company_members(user_id);
alter table public.companies enable row level security;
alter table public.company_members enable row level security;

-- A private, narrowly scoped membership lookup avoids recursive RLS.
create function nala_private.can_access(cid uuid, restricted boolean)
returns boolean language sql stable security definer set search_path = ''
as $$ select exists (
 select 1 from public.company_members m
 where m.company_id = cid and m.user_id = (select auth.uid())
 and (not restricted or m.role in ('owner','admin'))
) $$;
revoke all on function nala_private.can_access(uuid,boolean) from public, anon, authenticated;
grant execute on function nala_private.can_access(uuid,boolean) to authenticated;

-- The creator is automatically enrolled. Direct membership writes are deliberately
-- unavailable to browser users until a verified invitation workflow is implemented.
create function nala_private.enroll_owner()
returns trigger language plpgsql security definer set search_path = ''
as $$ begin
 if new.created_by is null then raise exception 'Company creator required'; end if;
 insert into public.company_members(company_id,user_id,role) values(new.id,new.created_by,'owner');
 return new;
end $$;
revoke all on function nala_private.enroll_owner() from public, anon, authenticated;
create trigger company_enroll_owner after insert on public.companies
 for each row execute function nala_private.enroll_owner();

revoke all on public.companies,public.company_members from public,anon,authenticated;
grant select on public.companies,public.company_members to authenticated;
grant insert(id,name), update(name) on public.companies to authenticated;
create policy companies_select on public.companies for select to authenticated
 using (nala_private.can_access(id,false));
create policy companies_insert on public.companies for insert to authenticated
 with check (created_by = (select auth.uid()));
create policy companies_update on public.companies for update to authenticated
 using (nala_private.can_access(id,true)) with check (nala_private.can_access(id,true));
create policy members_select on public.company_members for select to authenticated
 using (user_id = (select auth.uid()) or nala_private.can_access(company_id,true));

alter table public.clients add column company_id uuid not null references public.companies(id) on delete restrict;
alter table public.quotes add column company_id uuid not null references public.companies(id) on delete restrict;

-- Preserve shared records when the creator's personal account is removed.
alter table public.clients alter column user_id drop not null;
alter table public.quotes alter column user_id drop not null;
alter table public.clients drop constraint clients_user_id_fkey;
alter table public.quotes drop constraint quotes_user_id_fkey;
alter table public.clients add constraint clients_user_id_fkey foreign key(user_id) references auth.users(id) on delete set null;
alter table public.quotes add constraint quotes_user_id_fkey foreign key(user_id) references auth.users(id) on delete set null;
create index clients_company_idx on public.clients(company_id);
create index quotes_company_idx on public.quotes(company_id);

drop policy own_rows on public.clients;
drop policy own_rows on public.quotes;
revoke all on public.clients,public.quotes from public,anon,authenticated;
grant select,delete on public.clients,public.quotes to authenticated;
grant insert(company_id,name,details), update(name,details) on public.clients to authenticated;
grant insert(company_id,sector,client_name,status,details,items), update(sector,client_name,status,details,items) on public.quotes to authenticated;
create policy clients_select on public.clients for select to authenticated using (nala_private.can_access(company_id,false));
create policy clients_insert on public.clients for insert to authenticated with check (nala_private.can_access(company_id,false) and user_id = (select auth.uid()));
create policy clients_update on public.clients for update to authenticated using (nala_private.can_access(company_id,false)) with check (nala_private.can_access(company_id,false));
create policy clients_delete on public.clients for delete to authenticated using (nala_private.can_access(company_id,true));
create policy quotes_select on public.quotes for select to authenticated using (nala_private.can_access(company_id,true));
create policy quotes_insert on public.quotes for insert to authenticated with check (nala_private.can_access(company_id,true) and user_id = (select auth.uid()));
create policy quotes_update on public.quotes for update to authenticated using (nala_private.can_access(company_id,true)) with check (nala_private.can_access(company_id,true));
create policy quotes_delete on public.quotes for delete to authenticated using (nala_private.can_access(company_id,true));

-- Personal profiles are not company records and remain private per-user.
-- Future notes, attachments, financial transactions, appointments, and AI logs
-- must also have NOT NULL company_id, tenant-scoped foreign keys and matching RLS.

-- Composite targets guarantee future child records cannot reference another tenant.
alter table public.clients add constraint clients_company_id_id_key unique(company_id,id);
alter table public.quotes add constraint quotes_company_id_id_key unique(company_id,id);
-- Example for future notes: foreign key(company_id,client_id) references public.clients(company_id,id).
