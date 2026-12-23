CREATE OR REPLACE FUNCTION nala_private.consume_ai_quota()
RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $function$
DECLARE uid uuid := auth.uid(); allowance integer; cur_month date := date_trunc('month',now() at time zone 'UTC')::date; consumed integer;
BEGIN
 IF uid IS NULL THEN RETURN 'denied'; END IF;
 SELECT a.monthly_limit INTO allowance FROM nala_private.ai_access a JOIN public.beta_members b ON b.user_id=a.user_id WHERE a.user_id=uid AND a.enabled AND b.state='active';
 IF allowance IS NULL THEN RETURN 'denied'; END IF;
 IF allowance<=0 THEN RETURN 'limit'; END IF;
 INSERT INTO nala_private.ai_usage(user_id,month,requests) VALUES(uid,cur_month,1)
 ON CONFLICT(user_id,month) DO UPDATE SET requests=nala_private.ai_usage.requests+1
 WHERE nala_private.ai_usage.requests<allowance RETURNING requests INTO consumed;
 IF consumed IS NULL THEN RETURN 'limit'; END IF;
 RETURN 'ok';
END $function$;
