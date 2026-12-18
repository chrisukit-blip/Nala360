create table nala_private.ai_access (
 user_id uuid primary key references auth.users(id) on delete cascade,
 monthly_limit integer not null check(monthly_limit between 1 and 200),
 enabled boolean not null default true
);
create table nala_private.ai_usage(
 user_id uuid not null references auth.users(id) on delete cascade,
 month date not null,
 requests integer not null check(requests>=0),
 primary key(user_id,month)
);
alter table nala_private.ai_access enable row level security;
alter table nala_private.ai_usage enable row level security;
revoke all on nala_private.ai_access,nala_private.ai_usage from public,anon,authenticated;
create function nala_private.consume_ai_quota() returns text
language plpgsql security definer set search_path='' as $$
declare uid uuid := auth.uid(); allowance integer; cur_month date := date_trunc('month',now() at time zone 'UTC')::date; consumed integer;
begin
 if uid is null then return 'denied'; end if;
 select monthly_limit into allowance from nala_private.ai_access where user_id=uid and enabled;
 if allowance is null then return 'denied'; end if;
 insert into nala_private.ai_usage(user_id,month,requests) values(uid,cur_month,1)
 on conflict(user_id,month) do update set requests=nala_private.ai_usage.requests+1
 where nala_private.ai_usage.requests<allowance returning requests into consumed;
 if consumed is null then return 'limit'; end if;
 return 'ok';
end $$;
revoke all on function nala_private.consume_ai_quota() from public,anon,authenticated;
grant execute on function nala_private.consume_ai_quota() to authenticated;
create function public.consume_nala_ai_quota() returns text
language sql security invoker set search_path='' as $$select nala_private.consume_ai_quota()$$;
revoke all on function public.consume_nala_ai_quota() from public,anon,authenticated;
grant execute on function public.consume_nala_ai_quota() to authenticated;
-- Pilot allowance must be provisioned by an administrator; do not commit personal account IDs.
