DO $migration$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['beta_feedback','clients','companies','company_members','jobs','nala_workspaces','profiles','quotes'] LOOP
    EXECUTE format('DROP POLICY beta_active ON public.%I',t);
    EXECUTE format($policy$CREATE POLICY beta_active ON public.%I AS RESTRICTIVE FOR ALL TO authenticated USING ((SELECT EXISTS (SELECT 1 FROM public.beta_members b WHERE b.user_id = (SELECT auth.uid()) AND b.state = 'active'))) WITH CHECK ((SELECT EXISTS (SELECT 1 FROM public.beta_members b WHERE b.user_id = (SELECT auth.uid()) AND b.state = 'active')))$policy$,t);
  END LOOP;
END $migration$;
