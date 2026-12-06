CREATE TABLE public.engagement_defaults (
 singleton boolean PRIMARY KEY DEFAULT true CHECK (singleton),
 lead_user_id uuid REFERENCES public.profiles(id),
 updated_by uuid,
 updated_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT ON public.engagement_defaults TO authenticated;
GRANT ALL ON public.engagement_defaults TO service_role;
ALTER TABLE public.engagement_defaults ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Staff read engagement defaults" ON public.engagement_defaults FOR SELECT TO authenticated
 USING ((select public.access_active((select auth.uid()))) AND (select public.is_investigator((select auth.uid()))));
CREATE INDEX engagement_defaults_lead_idx ON public.engagement_defaults(lead_user_id);
INSERT INTO public.engagement_defaults(singleton) VALUES (true);

CREATE FUNCTION public.engagement_set_default_lead(_user uuid, _fill_existing boolean DEFAULT false)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE actor uuid := auth.uid(); pid uuid; assigned integer := 0;
BEGIN
 IF actor IS NULL OR NOT (public.access_is_superadmin(actor) OR public.is_active_management(actor)) THEN
  RAISE EXCEPTION 'Only an active SuperAdmin or Management can set the default engagement lead';
 END IF;
 IF NOT EXISTS (SELECT 1 FROM public.account_access a WHERE a.user_id=_user AND a.status='active'
  AND a.level IN ('fa_staff','superadmin') AND public.is_investigator(a.user_id)
  AND NOT public.has_role(a.user_id,'curator')
  AND NOT EXISTS (SELECT 1 FROM public.client_users cu WHERE cu.user_id=a.user_id)) THEN
  RAISE EXCEPTION 'Choose an active FA staff member eligible to hold an engagement role';
 END IF;
 UPDATE public.engagement_defaults SET lead_user_id=_user,updated_by=actor,updated_at=now() WHERE singleton;
 IF _fill_existing THEN
  FOR pid IN SELECT p.id FROM public.projects p
   WHERE NOT public.housekeeping_is_deleted('project',p.id)
   ORDER BY p.id FOR UPDATE
  LOOP
   IF NOT EXISTS (SELECT 1 FROM public.project_members m WHERE m.project_id=pid AND m.role='engagement_lead') THEN
    PERFORM public.project_assign_engagement_lead(pid,_user);
    assigned := assigned + 1;
   END IF;
  END LOOP;
 END IF;
 PERFORM public.access_log_admin(actor,_user,'engagement_default_lead_set',jsonb_build_object('filled_existing',assigned));
 RETURN jsonb_build_object('lead_user_id',_user,'assigned_existing',assigned);
END $$;
REVOKE ALL ON FUNCTION public.engagement_set_default_lead(uuid,boolean) FROM public,anon;
GRANT EXECUTE ON FUNCTION public.engagement_set_default_lead(uuid,boolean) TO authenticated,service_role;

CREATE OR REPLACE FUNCTION public.project_creator_is_lead()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE configured uuid;
BEGIN
 SELECT lead_user_id INTO configured FROM public.engagement_defaults WHERE singleton;
 IF configured IS NOT NULL THEN
  IF NOT EXISTS (SELECT 1 FROM public.account_access a WHERE a.user_id=configured AND a.status='active'
   AND a.level IN ('fa_staff','superadmin') AND public.is_investigator(a.user_id)
   AND NOT public.has_role(a.user_id,'curator')
   AND NOT EXISTS (SELECT 1 FROM public.client_users cu WHERE cu.user_id=a.user_id)) THEN
   RAISE EXCEPTION 'The default engagement lead is no longer eligible; Management must update the default';
  END IF;
  INSERT INTO public.project_members(project_id,user_id,role,added_by)
   VALUES (NEW.id,configured,'engagement_lead',auth.uid());
 ELSIF auth.uid() IS NOT NULL AND NOT public.has_role(auth.uid(),'curator') AND public.is_investigator(auth.uid()) THEN
  INSERT INTO public.project_members(project_id,user_id,role,added_by)
   VALUES (NEW.id,auth.uid(),'engagement_lead',auth.uid()) ON CONFLICT DO NOTHING;
 END IF;
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.project_creator_is_lead() FROM public,anon,authenticated;