-- Isolated shared archive for approved Edilizia users.
create table public.nala_team_v3 (
  member uuid primary key references auth.users(id) on delete cascade,
  team uuid not null
);
create table public.nala_quotes_v3 (
  team uuid not null,
  id uuid not null,
  rev integer not null default 1 check (rev > 0),
  payload jsonb not null check (
   (payload->>'type' = 'Edilizia' and payload->>'id'=id::text
    and jsonb_typeof(payload->'voci')='array'
    and jsonb_typeof(payload->'costs')='array'
    and length(trim(payload->>'number'))>0) is true
  ),
  primary key(team,id)
);
create unique index nala_v3_number on public.nala_quotes_v3(team,(payload->>'number'));
alter table public.nala_team_v3 enable row level security;
alter table public.nala_quotes_v3 enable row level security;
revoke all on public.nala_team_v3,public.nala_quotes_v3 from public,anon,authenticated;
grant select on public.nala_team_v3 to authenticated;
grant select,insert,update(payload,rev) on public.nala_quotes_v3 to authenticated;
create policy read_self on public.nala_team_v3 for select to authenticated
 using (member=(select auth.uid()));
create policy own_team on public.nala_quotes_v3 for all to authenticated
 using (team in (select team from public.nala_team_v3 where member=(select auth.uid())))
 with check (team in (select team from public.nala_team_v3 where member=(select auth.uid())));
