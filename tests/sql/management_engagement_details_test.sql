-- Read-only regression checks; every query must return true.

-- Management has an insert route for every operational detail section newly opened.
WITH required(t) AS (VALUES
  ('project_cycles'),('project_cases'),('project_items'),('project_captures'),
  ('project_item_tiers'),('project_load_reports'),('project_closeouts'),
  ('project_scenario_events'),('project_report_entries')
)
SELECT NOT EXISTS (
  SELECT 1 FROM required r
  WHERE NOT EXISTS (
    SELECT 1 FROM pg_policies p
    WHERE p.schemaname='public' AND p.tablename=r.t
      AND p.policyname='Management records section details' AND p.cmd='INSERT'
      AND p.with_check ILIKE '%is_active_management%'
  )
) AS management_can_record_all_section_details;

-- The newly opened append-only records still cannot be updated or deleted by Management.
WITH required(t) AS (VALUES
  ('project_cycles'),('project_cases'),('project_items'),('project_captures'),
  ('project_item_tiers'),('project_load_reports'),('project_closeouts'),
  ('project_scenario_events'),('project_report_entries')
)
SELECT NOT EXISTS (
  SELECT 1 FROM required r
  WHERE NOT EXISTS (
    SELECT 1 FROM pg_policies p
    WHERE p.schemaname='public' AND p.tablename=r.t
      AND p.policyname='FA Management cannot update' AND p.cmd='UPDATE'
      AND p.permissive='RESTRICTIVE' AND p.with_check ILIKE '%NOT%management%'
  ) OR NOT EXISTS (
    SELECT 1 FROM pg_policies p
    WHERE p.schemaname='public' AND p.tablename=r.t
      AND p.policyname='FA Management cannot delete' AND p.cmd='DELETE'
      AND p.permissive='RESTRICTIVE'
  )
) AS management_cannot_rewrite_or_delete_details;

SELECT pg_get_functiondef('public.research_start_plan(uuid)'::regprocedure)
  ILIKE '%IF public.has_role(auth.uid(), ''management'') THEN RAISE EXCEPTION%'
  AS management_still_cannot_start_research;

SELECT pg_get_functiondef('public.research_mark_register(uuid,boolean,text)'::regprocedure)
  ILIKE '%IF public.has_role(auth.uid(), ''management'') THEN RAISE EXCEPTION%'
  AS management_still_cannot_mark_register_complete;

SELECT pg_get_functiondef('public.project_output_guard()'::regprocedure)
  ILIKE '%FA Management edits draft details only; QA, sharing, withdrawal and release need an authorised workflow role%'
  AS management_still_cannot_change_output_workflow;

SELECT pg_get_functiondef('public.project_gate_check()'::regprocedure)
  NOT ILIKE '%is_active_management%'
  AS management_was_not_added_to_gate_signing;

SELECT pg_get_functiondef('public.project_require_roles()'::regprocedure)
  ILIKE '%TG_OP = ''INSERT''%'
  AND pg_get_functiondef('public.project_require_roles()'::regprocedure)
  NOT ILIKE '%''project_amendment_approvals''%'
  AS management_detail_exception_excludes_amendment_approvals;

SELECT NOT has_function_privilege('anon', 'public.project_assign_engagement_lead(uuid,uuid)', 'EXECUTE')
  AND NOT has_function_privilege('anon', 'public.project_engagement_lead_candidates(uuid)', 'EXECUTE')
  AS anonymous_cannot_assign_or_list_leads;

SELECT pg_get_functiondef('public.project_assign_engagement_lead(uuid,uuid)'::regprocedure)
  ILIKE '%public.is_active_management(actor) OR public.can_manage_project(actor, _project)%'
  AS management_or_existing_project_manager_can_assign;

SELECT pg_get_functiondef('public.project_assign_engagement_lead(uuid,uuid)'::regprocedure)
  ILIKE '%AND NOT public.has_role(a.user_id, ''management'')%'
  AND pg_get_functiondef('public.portal_identity_guard()'::regprocedure)
  ILIKE '%FA Management cannot hold an engagement role%'
  AS management_only_accounts_remain_ineligible;

SELECT EXISTS (
  SELECT 1 FROM pg_policies
  WHERE schemaname='public' AND tablename='project_members'
    AND policyname='FA Management cannot write' AND cmd='ALL' AND permissive='RESTRICTIVE'
) AS management_has_no_direct_team_administration;
