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
  IF NOT public.has_project_role(auth.uid(), pid, roles) THEN
    RAISE EXCEPTION 'Your role cannot do this on %: needs one of %', TG_TABLE_NAME, TG_ARGV[0];
  END IF;
  RETURN NEW;
END; $$;