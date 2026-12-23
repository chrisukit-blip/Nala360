BEGIN;
DO $test$
DECLARE a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); pending uuid:=gen_random_uuid(); ca uuid:=gen_random_uuid(); cb uuid:=gen_random_uuid(); xa uuid:=gen_random_uuid(); xb uuid:=gen_random_uuid(); actor uuid; ownc uuid; otherc uuid; ownx uuid; otherx uuid; n int; tab text;
BEGIN
 INSERT INTO auth.users(id,email,aud,role) VALUES(a,a||'@example.invalid','authenticated','authenticated'),(b,b||'@example.invalid','authenticated','authenticated'),(pending,pending||'@example.invalid','authenticated','authenticated');
 INSERT INTO public.beta_members(user_id,state) VALUES(a,'active'),(b,'active'),(pending,'pending');
 INSERT INTO public.companies(id,name,created_by) VALUES(ca,'QA A rollback',a),(cb,'QA B rollback',b);
 INSERT INTO public.clients(id,company_id,user_id,name) VALUES(xa,ca,a,'QA Cliente A'),(xb,cb,b,'QA Cliente B');
 INSERT INTO public.jobs(company_id,client_id,kind,title,due_at) VALUES(ca,xa,'sopralluogo','QA A',now()),(cb,xb,'sopralluogo','QA B',now());
 INSERT INTO public.quotes(company_id,client_id,user_id,sector,client_name) VALUES(ca,xa,a,'edilizia','QA A'),(cb,xb,b,'edilizia','QA B');
 INSERT INTO public.company_price_items(company_id,trade,name,unit,unit_price_cents) VALUES(ca,'Ristrutturazioni','QA A','m²',100),(cb,'Ristrutturazioni','QA B','m²',100);
 INSERT INTO public.nala_workspaces(company_id,user_id,sector,payload) VALUES(ca,a,'education','{}'),(cb,b,'education','{}');
 FOR i IN 1..2 LOOP
  actor:=CASE WHEN i=1 THEN a ELSE b END; ownc:=CASE WHEN i=1 THEN ca ELSE cb END; otherc:=CASE WHEN i=1 THEN cb ELSE ca END; ownx:=CASE WHEN i=1 THEN xa ELSE xb END; otherx:=CASE WHEN i=1 THEN xb ELSE xa END;
  EXECUTE 'SET LOCAL ROLE authenticated'; PERFORM set_config('request.jwt.claim.sub',actor::text,true);
  FOREACH tab IN ARRAY ARRAY['clients','jobs','quotes','company_price_items','nala_workspaces','company_members'] LOOP
   EXECUTE format('SELECT count(*) FROM public.%I WHERE company_id=$1',tab) INTO n USING ownc;
   IF n<1 THEN RAISE EXCEPTION 'Own read failed on %',tab; END IF;
   EXECUTE format('SELECT count(*) FROM public.%I WHERE company_id=$1',tab) INTO n USING otherc;
   IF n<>0 THEN RAISE EXCEPTION 'Cross read succeeded on %',tab; END IF;
  END LOOP;
  UPDATE public.clients SET name='QA modified' WHERE id=ownx; GET DIAGNOSTICS n=ROW_COUNT; IF n<>1 THEN RAISE EXCEPTION 'Own update failed'; END IF;
  UPDATE public.clients SET name='QA unauthorized' WHERE id=otherx; GET DIAGNOSTICS n=ROW_COUNT; IF n<>0 THEN RAISE EXCEPTION 'Cross update succeeded'; END IF;
  BEGIN INSERT INTO public.clients(company_id,user_id,name) VALUES(otherc,actor,'QA forbidden'); RAISE EXCEPTION 'Cross insert succeeded'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN INSERT INTO public.company_members(company_id,user_id,role) VALUES(otherc,actor,'owner'); RAISE EXCEPTION 'Cross membership succeeded'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN INSERT INTO public.jobs(company_id,client_id,kind,title,due_at) VALUES(ownc,otherx,'sopralluogo','QA cross FK',now()); RAISE EXCEPTION 'Cross foreign key succeeded'; EXCEPTION WHEN foreign_key_violation THEN NULL; END;
  RESET ROLE;
 END LOOP;
 EXECUTE 'SET LOCAL ROLE authenticated'; PERFORM set_config('request.jwt.claim.sub',pending::text,true);
 SELECT count(*) INTO n FROM public.clients WHERE company_id IN (ca,cb); IF n<>0 THEN RAISE EXCEPTION 'Pending access succeeded'; END IF;
 BEGIN INSERT INTO public.companies(name,created_by) VALUES('QA forbidden pending',pending); RAISE EXCEPTION 'Pending create succeeded'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 RESET ROLE;
END $test$;
ROLLBACK;
SELECT 'PASS: bilateral own/cross reads, own update, cross update and insert, membership, FK, pending access; rollback' AS outcome;

BEGIN;
DO $test$ DECLARE a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); c uuid:=gen_random_uuid(); result text; BEGIN
 INSERT INTO auth.users(id,email,aud,role) VALUES(a,a||'@example.invalid','authenticated','authenticated'),(b,b||'@example.invalid','authenticated','authenticated'),(c,c||'@example.invalid','authenticated','authenticated');
 INSERT INTO public.beta_members(user_id,state) VALUES(a,'active'),(b,'paused'),(c,'pending');
 INSERT INTO nala_private.ai_access(user_id,monthly_limit,enabled) VALUES(a,2,true),(b,2,true),(c,2,true);
 SET LOCAL ROLE authenticated;
 PERFORM set_config('request.jwt.claim.sub',a::text,true);
 IF public.consume_nala_ai_quota()<>'ok' THEN RAISE EXCEPTION 'first allowed request failed'; END IF;
 IF public.consume_nala_ai_quota()<>'ok' THEN RAISE EXCEPTION 'second allowed request failed'; END IF;
 IF public.consume_nala_ai_quota()<>'limit' THEN RAISE EXCEPTION 'quota not enforced'; END IF;
 PERFORM set_config('request.jwt.claim.sub',b::text,true);
 IF public.consume_nala_ai_quota()<>'denied' THEN RAISE EXCEPTION 'paused AI allowed'; END IF;
 PERFORM set_config('request.jwt.claim.sub',c::text,true);
 IF public.consume_nala_ai_quota()<>'denied' THEN RAISE EXCEPTION 'pending AI allowed'; END IF;
 RESET ROLE;
END $test$;
ROLLBACK;
SELECT 'PASS: monthly cap and pending/paused denials; rollback' AS outcome;
