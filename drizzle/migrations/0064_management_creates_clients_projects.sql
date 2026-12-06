DROP POLICY IF EXISTS "FA Management cannot write" ON public.clients;
CREATE POLICY "FA Management cannot write" ON public.clients AS RESTRICTIVE FOR UPDATE TO authenticated USING (true) WITH CHECK (NOT public.has_role(auth.uid(), 'management'::app_role));
DROP POLICY IF EXISTS "FA Management cannot write" ON public.projects;
CREATE POLICY "FA Management cannot write" ON public.projects AS RESTRICTIVE FOR UPDATE TO authenticated USING (true) WITH CHECK (NOT public.has_role(auth.uid(), 'management'::app_role));
DROP POLICY IF EXISTS "owner creates clients" ON public.clients;
CREATE POLICY "owner creates clients" ON public.clients FOR INSERT TO authenticated WITH CHECK (public.has_role(auth.uid(), 'owner'::app_role) OR (public.has_role(auth.uid(), 'management'::app_role) AND public.access_active(auth.uid())));
DROP POLICY IF EXISTS "investigators create projects" ON public.projects;
CREATE POLICY "investigators create projects" ON public.projects FOR INSERT TO authenticated WITH CHECK (created_by = auth.uid() AND (public.is_investigator(auth.uid()) OR (public.has_role(auth.uid(), 'management'::app_role) AND public.access_active(auth.uid()))));
CREATE OR REPLACE FUNCTION public.project_creator_is_lead() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public' AS $function$
BEGIN
  IF auth.uid() IS NOT NULL AND NOT public.has_role(auth.uid(), 'curator') AND public.is_investigator(auth.uid()) THEN
    INSERT INTO public.project_members(project_id, user_id, role, added_by)
      VALUES (NEW.id, auth.uid(), 'engagement_lead', auth.uid()) ON CONFLICT DO NOTHING;
  END IF;
  RETURN NEW;
END; $function$;