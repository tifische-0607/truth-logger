-- Admins (SuperAdmin / active Management) and the project's engagement lead may
-- revise engagement screening details that were already recorded. Every other
-- engagement record stays append-only: a correction is a new version.

CREATE OR REPLACE FUNCTION public.can_edit_engagement_details(_user uuid, _project uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT _user IS NOT NULL AND _project IS NOT NULL AND public.access_active(_user) AND (
    public.access_is_superadmin(_user)
    OR public.is_active_management(_user)
    OR public.has_project_role(_user, _project, ARRAY['owner','engagement_lead'])
  );
$$;
REVOKE EXECUTE ON FUNCTION public.can_edit_engagement_details(uuid,uuid) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.can_edit_engagement_details(uuid,uuid) TO authenticated, service_role;

-- Only these two engagement detail records allow in-place revision; every other
-- one is blocked by its own append-only trigger.
DROP POLICY IF EXISTS "FA Management cannot update" ON public.project_items;
DROP POLICY IF EXISTS "FA Management cannot update" ON public.project_cases;

CREATE POLICY "Admins and leads edit item details" ON public.project_items
  FOR UPDATE TO authenticated
  USING (public.can_edit_engagement_details(auth.uid(), project_id))
  WITH CHECK (public.can_edit_engagement_details(auth.uid(), project_id));

CREATE POLICY "Admins and leads edit case link details" ON public.project_cases
  FOR UPDATE TO authenticated
  USING (public.can_edit_engagement_details(auth.uid(), project_id))
  WITH CHECK (public.can_edit_engagement_details(auth.uid(), project_id));

-- The role trigger that guards engagement writes must let the same people through
-- when they revise a recorded detail on those two tables.
CREATE OR REPLACE FUNCTION public.project_require_roles()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE pid uuid; roles text[] := string_to_array(TG_ARGV[0], ',');
BEGIN
  IF auth.uid() IS NULL THEN RETURN NEW; END IF;
  -- Management may enter new section details. This is deliberately table- and operation-scoped:
  -- approvals, analyst decisions, gates and void/update operations keep their original roles.
  IF TG_OP = 'INSERT' AND public.is_active_management(auth.uid()) AND TG_TABLE_NAME = ANY (ARRAY[
    'project_briefs','project_interviews','project_intake_items','project_research_questions',
    'project_scenarios','project_success_measures','project_scope_sheets','project_design_sheets',
    'project_targets','project_cycles','project_cases','project_items','project_scenario_events',
    'project_captures','project_item_tiers','project_load_reports','project_report_entries',
    'project_closeouts'
  ]) THEN
    RETURN NEW;
  END IF;
  pid := (to_jsonb(NEW)->>'project_id')::uuid;
  -- Admins and the engagement lead may revise a screening detail already recorded.
  IF TG_OP = 'UPDATE' AND TG_TABLE_NAME = ANY (ARRAY['project_items','project_cases'])
     AND public.can_edit_engagement_details(auth.uid(), pid) THEN
    RETURN NEW;
  END IF;
  IF NOT public.has_project_role(auth.uid(), pid, roles) THEN
    RAISE EXCEPTION 'Your role cannot do this on %: needs one of %', TG_TABLE_NAME, TG_ARGV[0];
  END IF;
  RETURN NEW;
END; $$;