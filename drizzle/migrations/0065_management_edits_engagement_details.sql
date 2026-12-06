CREATE OR REPLACE FUNCTION public.is_active_management(_user_id uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$ SELECT _user_id IS NOT NULL AND public.has_role(_user_id,'management'::app_role) AND public.access_active(_user_id); $$;
REVOKE EXECUTE ON FUNCTION public.is_active_management(uuid) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.is_active_management(uuid) TO authenticated, service_role;
DROP POLICY IF EXISTS "FA Management cannot write" ON public.projects;
CREATE POLICY "Management edits project details" ON public.projects FOR UPDATE TO authenticated USING ((select public.is_active_management((select auth.uid())))) WITH CHECK ((select public.is_active_management((select auth.uid()))));
DO $$ DECLARE t text; BEGIN
FOREACH t IN ARRAY ARRAY['project_briefs','project_scope_sheets','project_design_sheets','project_research_questions','project_targets','project_success_measures','project_scenarios','project_intake_items','project_interviews'] LOOP
  EXECUTE format('DROP POLICY IF EXISTS "FA Management cannot write" ON public.%I', t);
  EXECUTE format('CREATE POLICY "FA Management cannot update" ON public.%I AS RESTRICTIVE FOR UPDATE TO authenticated USING (true) WITH CHECK (NOT public.has_role(auth.uid(), %L::app_role))', t, 'management');
  EXECUTE format('CREATE POLICY "Management records phase details" ON public.%I FOR INSERT TO authenticated WITH CHECK ((select public.is_active_management((select auth.uid()))))', t);
END LOOP; END $$;