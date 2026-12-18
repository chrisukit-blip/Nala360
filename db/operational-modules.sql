alter table public.companies add column details jsonb not null default '{}'::jsonb check(jsonb_typeof(details)='object');
grant update(details) on public.companies to authenticated;
alter table public.quotes add column client_id uuid;
alter table public.quotes add constraint quotes_client_tenant_fkey foreign key(company_id,client_id) references public.clients(company_id,id) on delete restrict;
grant insert(client_id),update(client_id) on public.quotes to authenticated;
create table public.jobs (
 id uuid primary key default gen_random_uuid(),
 company_id uuid not null references public.companies(id) on delete restrict,
 client_id uuid not null,
 kind text not null check(kind in ('sopralluogo','appuntamento','richiamo','cantiere')),
 title text not null check(length(btrim(title))>0),
 due_at timestamptz not null,
 notes text not null default '',
 completed boolean not null default false,
 created_at timestamptz not null default now(),
 foreign key(company_id,client_id) references public.clients(company_id,id) on delete restrict
);
create index jobs_company_due_idx on public.jobs(company_id,due_at);
alter table public.jobs enable row level security;
revoke all on public.jobs from public,anon,authenticated;
grant select,delete on public.jobs to authenticated;
grant insert(company_id,client_id,kind,title,due_at,notes,completed),update(client_id,kind,title,due_at,notes,completed) on public.jobs to authenticated;
create policy jobs_select on public.jobs for select to authenticated using(nala_private.can_access(company_id,false));
create policy jobs_insert on public.jobs for insert to authenticated with check(nala_private.can_access(company_id,false));
create policy jobs_update on public.jobs for update to authenticated using(nala_private.can_access(company_id,false)) with check(nala_private.can_access(company_id,false));
create policy jobs_delete on public.jobs for delete to authenticated using(nala_private.can_access(company_id,true));