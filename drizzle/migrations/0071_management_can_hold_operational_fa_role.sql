-- FA Management may now sit alongside an operational FA staff role, so the same
-- account can be assigned as an engagement lead. A Management-only account stays
-- out of engagement roles: the investigator requirement keeps it there.

CREATE OR REPLACE FUNCTION public.portal_identity_guard()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended(NEW.user_id::text,1));
  IF EXISTS(SELECT 1 FROM public.client_users WHERE user_id=NEW.user_id) THEN
    RAISE EXCEPTION 'A client administrator cannot have a staff role or engagement membership.';
  END IF;
  IF TG_TABLE_NAME='project_members'
     AND public.has_role(NEW.user_id,'management'::app_role)
     AND NOT public.is_investigator(NEW.user_id) THEN
    RAISE EXCEPTION 'FA Management on its own cannot hold an engagement role';
  END IF;
  RETURN NEW;
END $$;

-- Lead candidates: an active FA staff or SuperAdmin account holding an operational
-- FA role, excluding the global Curator and any client or Member login. Management
-- on its own stays out because it holds no operational FA role.
CREATE OR REPLACE FUNCTION public.project_engagement_lead_candidates(_project uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF auth.uid() IS NULL OR NOT (
    public.is_active_management(auth.uid()) OR public.can_manage_project(auth.uid(), _project)
  ) THEN
    RAISE EXCEPTION 'You cannot assign the engagement lead on this project';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.projects WHERE id = _project) THEN
    RAISE EXCEPTION 'Unknown engagement';
  END IF;
  RETURN COALESCE((
    SELECT jsonb_agg(jsonb_build_object(
      'user_id', a.user_id,
      'name', COALESCE(NULLIF(trim(p.display_name), ''), p.email),
      'email', p.email,
      'current_role', m.role
    ) ORDER BY COALESCE(NULLIF(trim(p.display_name), ''), p.email))
    FROM public.account_access a
    JOIN public.profiles p ON p.id = a.user_id
    LEFT JOIN public.project_members m ON m.project_id = _project AND m.user_id = a.user_id
    WHERE a.status = 'active'
      AND a.level IN ('fa_staff','superadmin')
      AND public.is_investigator(a.user_id)
      AND NOT public.has_role(a.user_id, 'curator')
      AND NOT EXISTS (SELECT 1 FROM public.client_users cu WHERE cu.user_id = a.user_id)
  ), '[]'::jsonb);
END $$;

CREATE OR REPLACE FUNCTION public.project_assign_engagement_lead(_project uuid, _user uuid)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE actor uuid := auth.uid(); existing public.project_members;
BEGIN
  IF actor IS NULL OR NOT (
    public.is_active_management(actor) OR public.can_manage_project(actor, _project)
  ) THEN
    RAISE EXCEPTION 'Only Management or an existing project manager can assign the engagement lead';
  END IF;
  PERFORM 1 FROM public.projects WHERE id = _project FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Unknown engagement'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.account_access a
    WHERE a.user_id = _user AND a.status = 'active' AND a.level IN ('fa_staff','superadmin')
      AND public.is_investigator(a.user_id)
      AND NOT public.has_role(a.user_id, 'curator')
      AND NOT EXISTS (SELECT 1 FROM public.client_users cu WHERE cu.user_id = a.user_id)
  ) THEN
    RAISE EXCEPTION 'Choose an active FA staff member eligible to hold an engagement role';
  END IF;
  SELECT * INTO existing FROM public.project_members
    WHERE project_id = _project AND user_id = _user FOR UPDATE;
  IF FOUND AND existing.role = 'engagement_lead' THEN
    RAISE EXCEPTION 'This person is already an engagement lead on this project';
  END IF;
  IF FOUND THEN
    UPDATE public.project_members SET role = 'engagement_lead'
      WHERE project_id = _project AND user_id = _user;
  ELSE
    INSERT INTO public.project_members(project_id, user_id, role, added_by)
      VALUES (_project, _user, 'engagement_lead', actor);
  END IF;
  -- The existing project_members trigger writes the append-only engagement event.
END $$;

-- An account that holds an engagement membership is seen in that engagement role;
-- Management on its own is still reported as Management.
CREATE OR REPLACE FUNCTION public.project_role(_user_id uuid, _project_id uuid)
RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT CASE
    WHEN public.has_role(_user_id,'management'::app_role) AND public.is_investigator(_user_id)
      THEN COALESCE((SELECT role FROM public.project_members WHERE user_id=_user_id AND project_id=_project_id), 'management')
    WHEN public.has_role(_user_id,'management'::app_role) THEN 'management'
    WHEN public.has_role(_user_id,'owner'::app_role) THEN 'owner'
    WHEN public.has_role(_user_id,'curator'::app_role) THEN 'curator'
    ELSE (SELECT role FROM public.project_members WHERE user_id=_user_id AND project_id=_project_id)
  END;
$$;

REVOKE EXECUTE ON FUNCTION public.project_engagement_lead_candidates(uuid) FROM public, anon;
REVOKE EXECUTE ON FUNCTION public.project_assign_engagement_lead(uuid,uuid) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.project_engagement_lead_candidates(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.project_assign_engagement_lead(uuid,uuid) TO authenticated, service_role;