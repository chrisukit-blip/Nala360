-- Test in a single transaction using fake records, always rolled back.
begin;
insert into auth.users(id,email) values('11111111-1111-4111-8111-111111111111','nala-test-a@example.invalid'),('22222222-2222-4222-8222-222222222222','nala-test-b@example.invalid');
insert into public.beta_members(user_id,state) values ('11111111-1111-4111-8111-111111111111','active'),('22222222-2222-4222-8222-222222222222','active') on conflict(user_id) do update set state='active';
set local role authenticated; select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true); select set_config('request.jwt.claims','{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}',true); insert into public.companies(id,name) values('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','Test A'); insert into public.clients(company_id,name) values('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','Cliente test A'); insert into public.quotes(company_id,sector,client_name) values('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','edilizia','Cliente test A'); select set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',true); select set_config('request.jwt.claims','{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}',true); insert into public.companies(id,name) values('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','Test B'); insert into public.clients(company_id,name) values('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','Cliente test B'); insert into public.quotes(company_id,sector,client_name) values('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','edilizia','Cliente test B'); select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true); select set_config('request.jwt.claims','{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}',true);
reset role; do $$ begin if (select count(*) from public.clients where company_id in ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'))<>2 or (select count(*) from public.quotes where company_id in ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'))<>2 then raise exception 'fixtures missing'; end if; end $$; set local role authenticated;
do $$ declare n integer; t text; begin
foreach t in array array['clients','quotes'] loop
 execute format('select count(*) from public.%I where company_id = %L',t,'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa') into n; if n<>1 then raise exception 'own read failed %',t;end if;
 execute format('select count(*) from public.%I where company_id = %L',t,'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb') into n; if n<>0 then raise exception 'cross read failed %',t;end if;
 execute format('update public.%I set details = %L::jsonb where company_id = %L',t,'{"test":true}','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'); get diagnostics n = row_count; if n<>1 then raise exception 'own write failed %',t; end if;
 execute format('update public.%I set details = %L::jsonb where company_id = %L',t,'{"cross":true}','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'); get diagnostics n = row_count; if n<>0 then raise exception 'cross write failed %',t;end if;
 execute format('delete from public.%I where company_id = %L',t,'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'); get diagnostics n = row_count; if n<>0 then raise exception 'cross delete failed %',t;end if;
 begin
 if t='clients' then insert into public.clients(company_id,name) values('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','cross');else insert into public.quotes(company_id,sector) values('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','edilizia');end if;
 raise exception 'cross insert allowed %',t;
 exception when insufficient_privilege then null;end;
end loop; end $$; select set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',true); select set_config('request.jwt.claims','{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}',true);
do $$ declare n integer; t text; begin
foreach t in array array['clients','quotes'] loop
 execute format('select count(*) from public.%I where company_id = %L',t,'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb') into n; if n<>1 then raise exception 'own read failed %',t;end if;
 execute format('select count(*) from public.%I where company_id = %L',t,'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa') into n; if n<>0 then raise exception 'cross read failed %',t;end if;
 execute format('update public.%I set details = %L::jsonb where company_id = %L',t,'{"test":true}','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'); get diagnostics n = row_count; if n<>1 then raise exception 'own write failed %',t; end if;
 execute format('update public.%I set details = %L::jsonb where company_id = %L',t,'{"cross":true}','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'); get diagnostics n = row_count; if n<>0 then raise exception 'cross write failed %',t;end if;
 execute format('delete from public.%I where company_id = %L',t,'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'); get diagnostics n = row_count; if n<>0 then raise exception 'cross delete failed %',t;end if;
 begin
 if t='clients' then insert into public.clients(company_id,name) values('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','cross');else insert into public.quotes(company_id,sector) values('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','edilizia');end if;
 raise exception 'cross insert allowed %',t;
 exception when insufficient_privilege then null;end;
end loop; end $$;
reset role;insert into auth.users(id,email) values('33333333-3333-4333-8333-333333333333','nala-test-c@example.invalid');insert into public.beta_members(user_id,state) values ('33333333-3333-4333-8333-333333333333','active') on conflict(user_id) do update set state='active';insert into public.company_members(company_id,user_id,role) values('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','33333333-3333-4333-8333-333333333333','member'); insert into public.jobs(company_id,client_id,kind,title,due_at) select company_id,id,'sopralluogo','Test',now() from public.clients where company_id in ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb');
select set_config('nala.test_other_a',(select id::text from public.clients where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),true);
select set_config('nala.test_other_b',(select id::text from public.clients where company_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'),true);
set local role authenticated;select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true); select set_config('request.jwt.claims','{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}',true); do $$ declare n integer; other_client uuid := current_setting('nala.test_other_b')::uuid; begin
select count(*) into n from public.jobs where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'; if n<>1 then raise exception 'own job read';end if;
select count(*) into n from public.jobs where company_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'; if n<>0 then raise exception 'cross job read';end if;
update public.jobs set completed=true where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';get diagnostics n=row_count;if n<>1 then raise exception 'own job write';end if;
update public.jobs set notes='bad' where company_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';get diagnostics n=row_count;if n<>0 then raise exception 'cross job write';end if;
delete from public.jobs where company_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';get diagnostics n=row_count;if n<>0 then raise exception 'cross job delete';end if;
begin insert into public.jobs(company_id,client_id,kind,title,due_at) values('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',other_client,'sopralluogo','bad',now());raise exception 'cross job insert';exception when insufficient_privilege then null;end;
begin insert into public.jobs(company_id,client_id,kind,title,due_at) values('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',other_client,'sopralluogo','bad',now());raise exception 'cross foreign key';exception when foreign_key_violation then null;end;
begin update public.quotes set client_id=other_client where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';raise exception 'cross quote foreign key';exception when foreign_key_violation then null;end;
end $$;select set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',true); select set_config('request.jwt.claims','{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}',true); do $$ declare n integer; other_client uuid := current_setting('nala.test_other_a')::uuid; begin
select count(*) into n from public.jobs where company_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'; if n<>1 then raise exception 'own job read';end if;
select count(*) into n from public.jobs where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'; if n<>0 then raise exception 'cross job read';end if;
update public.jobs set completed=true where company_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';get diagnostics n=row_count;if n<>1 then raise exception 'own job write';end if;
update public.jobs set notes='bad' where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';get diagnostics n=row_count;if n<>0 then raise exception 'cross job write';end if;
delete from public.jobs where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';get diagnostics n=row_count;if n<>0 then raise exception 'cross job delete';end if;
begin insert into public.jobs(company_id,client_id,kind,title,due_at) values('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',other_client,'sopralluogo','bad',now());raise exception 'cross job insert';exception when insufficient_privilege then null;end;
begin insert into public.jobs(company_id,client_id,kind,title,due_at) values('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',other_client,'sopralluogo','bad',now());raise exception 'cross foreign key';exception when foreign_key_violation then null;end;
begin update public.quotes set client_id=other_client where company_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';raise exception 'cross quote foreign key';exception when foreign_key_violation then null;end;
end $$;select set_config('request.jwt.claim.sub','33333333-3333-4333-8333-333333333333',true); select set_config('request.jwt.claims','{"sub":"33333333-3333-4333-8333-333333333333","role":"authenticated"}',true);
do $$ declare n integer;begin select count(*) into n from public.clients where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';if n<>1 then raise exception 'member client read';end if;select count(*) into n from public.quotes where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';if n<>0 then raise exception 'member finance read';end if;update public.quotes set details='{}' where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';get diagnostics n=row_count;if n<>0 then raise exception 'member finance write';end if;begin insert into public.quotes(company_id,sector) values('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','edilizia');raise exception 'member finance insert';exception when insufficient_privilege then null;end;end $$;
reset role;do $$begin if (select count(*) from public.jobs where completed and notes='' and company_id in ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'))<>2 then raise exception 'jobs invariance';end if;end $$;
do $$ begin if (select count(*) from public.clients where company_id in ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb') and details='{"test":true}'::jsonb)<>2 or (select count(*) from public.quotes where company_id in ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb') and details='{"test":true}'::jsonb)<>2 then raise exception 'final invariance failed'; end if; end $$;
-- Validate the new foreign key with authenticated users and genuine fixtures.
insert into public.jobs(company_id,client_id,kind,title,due_at) select company_id,id,'sopralluogo','Survey isolation fixture',now() from public.clients where company_id in ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb');
select set_config('nala.survey_a',(select id::text from public.jobs where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa' and title='Survey isolation fixture'),true);
select set_config('nala.survey_b',(select id::text from public.jobs where company_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb' and title='Survey isolation fixture'),true);
set local role authenticated;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true);
select set_config('request.jwt.claims','{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}',true);
do $$ declare own uuid:=current_setting('nala.survey_a')::uuid; other uuid:=current_setting('nala.survey_b')::uuid; n int; own_client uuid; begin
 select client_id into own_client from public.jobs where id=own;
 update public.jobs set survey='{"rooms":[{"name":"Bagno","length":2.5,"width":2}]}' where id=own;get diagnostics n=row_count;if n<>1 then raise exception 'own survey write failed';end if;
 update public.jobs set survey='{"bad":true}' where id=other;get diagnostics n=row_count;if n<>0 then raise exception 'cross survey write';end if;
 update public.quotes set client_id=own_client,survey_id=own where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';get diagnostics n=row_count;if n<>1 then raise exception 'own quote link failed';end if;
 begin update public.quotes set survey_id=other where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';raise exception 'cross survey link allowed';exception when foreign_key_violation then null;end;
 begin update public.quotes set client_id=null where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';raise exception 'survey with no client allowed';exception when check_violation then null;end;
end $$;
reset role;
do $$ begin if (select survey from public.jobs where id=current_setting('nala.survey_b')::uuid) <> '{}'::jsonb then raise exception 'cross survey changed';end if;end $$;
-- Approved company owners, genuine fixtures and a collaborator.
set local role authenticated;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true);
select set_config('request.jwt.claims','{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}',true);
insert into public.company_price_items(company_id,trade,name,unit,unit_price_cents) values('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','Imbiancatura','Test A','m²',1250);
select set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',true);
select set_config('request.jwt.claims','{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}',true);
insert into public.company_price_items(company_id,trade,name,unit,unit_price_cents) values('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','Imbiancatura','Test B','m²',2500);
reset role;
do $$ begin if (select count(*) from public.company_price_items where company_id in ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'))<>2 then raise exception 'price fixtures missing'; end if;end $$;
set local role authenticated;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true);
select set_config('request.jwt.claims','{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}',true);
do $$ declare n int;begin
 if (select count(*) from public.company_price_items where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa')<>1 then raise exception 'own read failed';end if;
 if (select count(*) from public.company_price_items where company_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb')<>0 then raise exception 'cross read';end if;
 update public.company_price_items set unit_price_cents=1300 where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';get diagnostics n=row_count;if n<>1 then raise exception 'own write failed';end if;
 update public.company_price_items set unit_price_cents=0 where company_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';get diagnostics n=row_count;if n<>0 then raise exception 'cross write';end if;
 begin insert into public.company_price_items(company_id,trade,name,unit,unit_price_cents) values('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','Altro','Cross','pz',1);raise exception 'cross insert allowed';exception when insufficient_privilege then null;end;
 begin insert into public.company_price_items(company_id,trade,name,unit,unit_price_cents) values('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','Imbiancatura',' test a ','M²',1);raise exception 'duplicate allowed';exception when unique_violation then null;end;
 begin update public.company_price_items set company_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb' where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';raise exception 'tenant transfer allowed';exception when insufficient_privilege then null;end;
end $$;
select set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',true);
select set_config('request.jwt.claims','{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}',true);
do $$ declare n int;begin
 if (select count(*) from public.company_price_items where company_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb')<>1 then raise exception 'own read B failed';end if;
 if (select count(*) from public.company_price_items where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa')<>0 then raise exception 'cross read B';end if;
 update public.company_price_items set unit_price_cents=2600 where company_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';get diagnostics n=row_count;if n<>1 then raise exception 'own write B failed';end if;
 update public.company_price_items set unit_price_cents=0 where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';get diagnostics n=row_count;if n<>0 then raise exception 'cross write B';end if;
end $$;
select set_config('request.jwt.claim.sub','33333333-3333-4333-8333-333333333333',true);
select set_config('request.jwt.claims','{"sub":"33333333-3333-4333-8333-333333333333","role":"authenticated"}',true);
do $$ declare n int;begin
 if (select count(*) from public.company_price_items where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa')<>0 then raise exception 'collaborator sees price';end if;
 update public.company_price_items set unit_price_cents=0 where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';get diagnostics n=row_count;if n<>0 then raise exception 'collaborator writes price';end if;
 begin insert into public.company_price_items(company_id,trade,name,unit,unit_price_cents) values('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','Altro','Bad','pz',1);raise exception 'collaborator insert allowed';exception when insufficient_privilege then null;end;
end $$;
reset role;
do $$ begin if (select unit_price_cents from public.company_price_items where company_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa')<>1300 or (select unit_price_cents from public.company_price_items where company_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb')<>2600 then raise exception 'price invariance';end if;end $$;
rollback;select 'PASS tenant isolation, survey link, price list and collaborator restrictions, rollback' as result;