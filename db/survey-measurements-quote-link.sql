-- Additive migration: compatible with existing clients and jobs.
alter table public.jobs add column survey jsonb not null default '{}'::jsonb,
 add constraint jobs_survey_shape check (jsonb_typeof(survey)='object' and octet_length(survey::text)<=65536),
 add constraint jobs_survey_only_on_survey check (kind='sopralluogo' or survey='{}'::jsonb),
 add constraint jobs_survey_reference_key unique (company_id,client_id,id,kind);
alter table public.quotes add column survey_id uuid,
 add column survey_kind text generated always as (case when survey_id is not null then 'sopralluogo'::text else null end) stored,
 add constraint quotes_survey_has_client check (survey_id is null or client_id is not null),
 add constraint quotes_survey_same_tenant_client_fk foreign key (company_id,client_id,survey_id,survey_kind)
 references public.jobs(company_id,client_id,id,kind);
create index quotes_survey_lookup on public.quotes(company_id,client_id,survey_id,survey_kind) where survey_id is not null;
grant select (survey), insert (survey), update (survey) on public.jobs to authenticated;
grant select (survey_id,survey_kind), insert (survey_id), update (survey_id) on public.quotes to authenticated;
