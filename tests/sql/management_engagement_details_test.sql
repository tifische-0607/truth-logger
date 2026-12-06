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

-- The versioned records still cannot be updated by Management. The two screening
-- records that admins and the engagement lead may revise are checked separately.
WITH required(t) AS (VALUES
  ('project_cycles'),('project_captures'),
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
  )
) AS management_cannot_rewrite_versioned_details;

-- None of the newly opened records can be deleted by Management.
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
      AND p.policyname='FA Management cannot delete' AND p.cmd='DELETE'
      AND p.permissive='RESTRICTIVE'
  )
) AS management_cannot_delete_details;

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

-- Management on its own stays out of the lead picker: it holds no operational FA
-- role, and the identity guard still refuses it an engagement role.
SELECT pg_get_functiondef('public.project_assign_engagement_lead(uuid,uuid)'::regprocedure)
  ILIKE '%AND public.is_investigator(a.user_id)%'
  AND pg_get_functiondef('public.project_assign_engagement_lead(uuid,uuid)'::regprocedure)
  NOT ILIKE '%AND NOT public.has_role(a.user_id, ''management'')%'
  AND pg_get_functiondef('public.portal_identity_guard()'::regprocedure)
  ILIKE '%FA Management on its own cannot hold an engagement role%'
  AS management_only_accounts_remain_ineligible;

SELECT EXISTS (
  SELECT 1 FROM pg_policies
  WHERE schemaname='public' AND tablename='project_members'
    AND policyname='FA Management cannot write' AND cmd='ALL' AND permissive='RESTRICTIVE'
) AS management_has_no_direct_team_administration;

-- Admins and the engagement lead can revise recorded screening details, and only
-- the two records whose triggers allow it.
SELECT NOT has_function_privilege('anon', 'public.can_edit_engagement_details(uuid,uuid)', 'EXECUTE')
  AND EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public' AND tablename='project_items'
      AND policyname='Admins and leads edit item details' AND cmd='UPDATE'
      AND permissive='PERMISSIVE' AND with_check ILIKE '%can_edit_engagement_details%'
  )
  AND EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public' AND tablename='project_cases'
      AND policyname='Admins and leads edit case link details' AND cmd='UPDATE'
      AND permissive='PERMISSIVE' AND with_check ILIKE '%can_edit_engagement_details%'
  )
  AND NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public' AND tablename IN ('project_items','project_cases')
      AND policyname='FA Management cannot update'
  )
  AS admins_and_leads_can_edit_recorded_details;

SELECT pg_get_functiondef('public.project_require_roles()'::regprocedure)
  ILIKE '%TG_OP = ''UPDATE'' AND TG_TABLE_NAME = ANY (ARRAY[''project_items'',''project_cases''])%'
  AND pg_get_functiondef('public.project_require_roles()'::regprocedure)
  ILIKE '%public.can_edit_engagement_details(auth.uid(), pid)%'
  AS role_trigger_allows_the_same_revision;

-- Every versioned section record still refuses an in-place change.
WITH required(t) AS (VALUES
  ('project_briefs'),('project_captures'),('project_closeouts'),('project_cycles'),
  ('project_design_sheets'),('project_intake_items'),('project_interviews'),
  ('project_item_tiers'),('project_load_reports'),('project_report_entries'),
  ('project_research_questions'),('project_scenario_events'),('project_scenarios'),
  ('project_scope_sheets'),('project_success_measures'),('project_targets')
)
SELECT NOT EXISTS (
  SELECT 1 FROM required r
  WHERE NOT EXISTS (
    SELECT 1 FROM pg_trigger t
    JOIN pg_class c ON c.oid = t.tgrelid
    JOIN pg_proc p ON p.oid = t.tgfoid
    WHERE c.relname = r.t AND p.proname = 'block_mutation' AND (t.tgtype & 16) <> 0
  )
) AS versioned_sections_stay_append_only;

-- 0073: the older void-only guards must explicitly admit the new detail edits.
SELECT pg_get_functiondef('public.project_case_check()'::regprocedure)
  ILIKE '%public.can_edit_engagement_details(auth.uid(), NEW.project_id)%'
  AND pg_get_functiondef('public.project_case_check()'::regprocedure)
  ILIKE '%to_jsonb(NEW) - ''note''%'
  AND pg_get_functiondef('public.project_case_check()'::regprocedure)
  ILIKE '%Voiding a case link needs a note%'
  AS case_guard_allows_note_only_and_retains_void_rule;

SELECT pg_get_functiondef('public.project_item_check()'::regprocedure)
  ILIKE '%public.can_edit_engagement_details(auth.uid(), NEW.project_id)%'
  AND pg_get_functiondef('public.project_item_check()'::regprocedure)
  ILIKE '%- ''screen_score'' - ''matched_terms'' - ''source_line'' - ''chunk_no'' - ''note''%'
  AND pg_get_functiondef('public.project_item_check()'::regprocedure)
  ILIKE '%Voiding a candidate needs a note%'
  AS item_guard_allows_screening_details_only_and_retains_void_rule;
