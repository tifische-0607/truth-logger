CREATE OR REPLACE FUNCTION public.engagement_set_default_lead(_user uuid, _fill_existing boolean DEFAULT false)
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
 INSERT INTO public.account_admin_events(actor,target,action,detail)
  VALUES(actor,_user,'engagement_default_lead_set',jsonb_build_object('filled_existing',assigned));
 RETURN jsonb_build_object('lead_user_id',_user,'assigned_existing',assigned);
END $$;