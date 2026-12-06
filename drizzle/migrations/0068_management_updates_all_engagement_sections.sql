-- Management edits engagement details and parameters, not workflow approvals.
-- All existing validation, versioning, custody and append-only triggers remain enabled.

CREATE OR REPLACE FUNCTION public.research_register_editor(_project uuid) RETURNS void
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF NOT (
    public.is_active_management(auth.uid())
    OR public.has_project_role(auth.uid(), _project, ARRAY['owner','curator','engagement_lead','lead_analyst'])
  ) THEN
    RAISE EXCEPTION 'Only Management, the engagement lead, lead analyst or Curator can change the requirements register';
  END IF;
END; $$;

DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY[
    'project_cycles','project_cases','project_items','project_captures',
    'project_item_tiers','project_load_reports','project_closeouts',
    'project_scenario_events','project_report_entries'
  ] LOOP
    EXECUTE format('DROP POLICY IF EXISTS "FA Management cannot write" ON public.%I', t);
    EXECUTE format('DROP POLICY IF EXISTS "FA Management cannot update" ON public.%I', t);
    EXECUTE format('CREATE POLICY "FA Management cannot update" ON public.%I AS RESTRICTIVE FOR UPDATE TO authenticated USING (true) WITH CHECK (NOT public.has_role(auth.uid(), ''management''::app_role))', t);
    EXECUTE format('CREATE POLICY "Management records section details" ON public.%I FOR INSERT TO authenticated WITH CHECK ((select public.is_active_management((select auth.uid()))))', t);
  END LOOP;
END $$;

-- Draft research plans are editable parameters. Start/pause/resume/stop functions still refuse Management.
DROP POLICY IF EXISTS "Management drafts research parameters" ON public.research_plans;
CREATE POLICY "Management drafts research parameters" ON public.research_plans
  FOR INSERT TO authenticated WITH CHECK ((select public.is_active_management((select auth.uid()))));
DROP POLICY IF EXISTS "Management edits draft research parameters" ON public.research_plans;
CREATE POLICY "Management edits draft research parameters" ON public.research_plans
  FOR UPDATE TO authenticated
  USING ((select public.is_active_management((select auth.uid()))) AND status = 'draft')
  WITH CHECK ((select public.is_active_management((select auth.uid()))) AND status = 'draft');

CREATE OR REPLACE FUNCTION public.research_plan_guard()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE why text; d record; via text := coalesce(current_setting('research.via', true), '');
BEGIN
  IF TG_OP = 'INSERT' THEN
    why := public.research_block_reason(NEW.engagement_id, NEW.cycle);
    IF why IS NOT NULL THEN RAISE EXCEPTION '%', why; END IF;
    SELECT version, lexicon_version INTO d FROM public.project_design_sheets
      WHERE project_id = NEW.engagement_id ORDER BY version DESC LIMIT 1;
    IF NOT FOUND THEN RAISE EXCEPTION 'Research needs a design sheet'; END IF;
    NEW.design_version := d.version; NEW.lexicon_version := d.lexicon_version;
    NEW.brief_version := (SELECT version FROM public.project_briefs WHERE id = public.project_current_brief_id(NEW.engagement_id));
    IF NEW.brief_version IS NULL THEN RAISE EXCEPTION 'Research needs a brief in force'; END IF;
    NEW.status := 'draft'; NEW.status_reason := NULL; NEW.plan_sha256 := NULL;
    NEW.locked_at := NULL; NEW.locked_by := NULL; NEW.created_by := auth.uid();
    RETURN NEW;
  END IF;
  IF OLD.locked_at IS NOT NULL AND public.research_plan_facts(NEW) IS DISTINCT FROM public.research_plan_facts(OLD) THEN
    RAISE EXCEPTION 'This plan is locked: it was started and cannot be edited'; END IF;
  IF OLD.locked_at IS NOT NULL AND (NEW.plan_sha256 IS DISTINCT FROM OLD.plan_sha256
      OR NEW.locked_at IS DISTINCT FROM OLD.locked_at OR NEW.locked_by IS DISTINCT FROM OLD.locked_by) THEN
    RAISE EXCEPTION 'This plan is locked: its hash and lock cannot change'; END IF;
  IF NEW.created_by IS DISTINCT FROM OLD.created_by OR NEW.created_at <> OLD.created_at THEN
    RAISE EXCEPTION 'Plan authorship cannot change'; END IF;
  IF OLD.locked_at IS NULL THEN
    IF NEW.design_version <> OLD.design_version OR NEW.lexicon_version <> OLD.lexicon_version OR NEW.brief_version <> OLD.brief_version THEN
      RAISE EXCEPTION 'Design, lexicon and brief versions are fixed by the database'; END IF;
  END IF;
  IF NEW.status IS DISTINCT FROM OLD.status THEN
    IF auth.uid() IS NOT NULL AND via <> 'status' THEN
      RAISE EXCEPTION 'Research status changes only through Start, Pause, Resume or Stop'; END IF;
    IF NOT ((OLD.status = 'draft' AND NEW.status = 'locked')
         OR (OLD.status = 'locked' AND NEW.status IN ('queued','stopped'))
         OR (OLD.status = 'queued' AND NEW.status IN ('running','paused','stopped','failed'))
         OR (OLD.status = 'running' AND NEW.status IN ('paused','stopped','failed','delivered'))
         OR (OLD.status = 'paused' AND NEW.status IN ('running','queued','stopped'))
         OR (OLD.status = 'delivered' AND NEW.status = 'loaded')) THEN
      RAISE EXCEPTION 'A research plan cannot move from % to %', OLD.status, NEW.status; END IF;
    IF NEW.status = 'stopped' AND length(trim(coalesce(NEW.status_reason, ''))) = 0 THEN
      RAISE EXCEPTION 'Stopping research needs a reason'; END IF;
    IF NEW.status = 'delivered' AND (NOT EXISTS (SELECT 1 FROM public.research_runs r WHERE r.plan_id = NEW.id)
        OR EXISTS (SELECT 1 FROM public.research_runs r WHERE r.plan_id = NEW.id AND r.status NOT IN ('delivered','stopped'))) THEN
      RAISE EXCEPTION 'A plan is delivered only when every run is delivered'; END IF;
    IF NEW.status = 'loaded' AND coalesce(current_setting('research.via', true), '') <> 'load' THEN
      RAISE EXCEPTION 'A plan is loaded only by a reconciled load'; END IF;
  ELSIF auth.uid() IS NOT NULL AND OLD.locked_at IS NOT NULL AND via = '' THEN
    RAISE EXCEPTION 'This plan is locked: it was started and cannot be edited';
  END IF;
  NEW.updated_at := now();
  RETURN NEW;
END; $$;

-- Management may create and populate drafts, but cannot submit/pass QA, withdraw, share or release.
DROP POLICY IF EXISTS "FA Management cannot write" ON public.project_outputs;
DROP POLICY IF EXISTS "Management creates draft outputs" ON public.project_outputs;
CREATE POLICY "Management creates draft outputs" ON public.project_outputs
  FOR INSERT TO authenticated WITH CHECK ((select public.is_active_management((select auth.uid()))));
DROP POLICY IF EXISTS "Management edits draft outputs" ON public.project_outputs;
CREATE POLICY "Management edits draft outputs" ON public.project_outputs
  FOR UPDATE TO authenticated
  USING ((select public.is_active_management((select auth.uid()))) AND status IN ('draft','qa_review'))
  WITH CHECK ((select public.is_active_management((select auth.uid()))) AND status IN ('draft','qa_review'));

CREATE OR REPLACE FUNCTION public.project_output_guard()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE uid uuid := auth.uid(); lacking text[];
  releasing boolean := coalesce(current_setting('fa.releasing', true), '') = NEW.id::text;
  doc boolean := NEW.kind IN ('executive_brief', 'findings_tables', 'network_map', 'limits_statement', 'release_pack');
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NEW.brief_id IS DISTINCT FROM public.project_current_brief_id(NEW.project_id) THEN
      RAISE EXCEPTION 'An output answers the brief in force';
    END IF;
    IF NOT public.design_ready(NEW.project_id) THEN
      RAISE EXCEPTION 'No outputs until the design is approved and current (G2)';
    END IF;
    IF uid IS NOT NULL AND NOT public.is_active_management(uid) AND NOT public.has_project_role(uid, NEW.project_id,
        ARRAY['owner', 'engagement_lead', 'lead_analyst', 'data_steward']) THEN
      RAISE EXCEPTION 'Only Management, the lead analyst, engagement lead or data steward create outputs';
    END IF;
    NEW.status := 'draft'; NEW.shared_with_client := false; NEW.attribution_checked := false;
    NEW.qa_by := NULL; NEW.qa_at := NULL; NEW.released_at := NULL;
    RETURN NEW;
  END IF;

  IF NEW.project_id <> OLD.project_id OR NEW.kind <> OLD.kind OR NEW.created_by IS DISTINCT FROM OLD.created_by
     OR NEW.created_at <> OLD.created_at THEN
    RAISE EXCEPTION 'Project, kind and author of an output cannot change';
  END IF;
  IF uid IS NOT NULL AND public.is_active_management(uid) AND (
       NEW.status IS DISTINCT FROM OLD.status
       OR NEW.shared_with_client IS DISTINCT FROM OLD.shared_with_client
       OR NEW.qa_by IS DISTINCT FROM OLD.qa_by OR NEW.qa_at IS DISTINCT FROM OLD.qa_at
       OR NEW.released_at IS DISTINCT FROM OLD.released_at) THEN
    RAISE EXCEPTION 'FA Management edits draft details only; QA, sharing, withdrawal and release need an authorised workflow role';
  END IF;
  IF OLD.status IN ('held', 'released', 'withdrawn')
     AND (NEW.brief_id <> OLD.brief_id OR NEW.params IS DISTINCT FROM OLD.params OR NEW.sha256 IS DISTINCT FROM OLD.sha256
          OR NEW.file_name IS DISTINCT FROM OLD.file_name OR NEW.size_bytes IS DISTINCT FROM OLD.size_bytes
          OR NEW.item_count IS DISTINCT FROM OLD.item_count OR NEW.title <> OLD.title
          OR NEW.cycle_nos IS DISTINCT FROM OLD.cycle_nos OR NEW.attribution_checked <> OLD.attribution_checked
          OR NEW.location IS DISTINCT FROM OLD.location) THEN
    RAISE EXCEPTION 'An output that has passed QA is fixed; create a new output instead';
  END IF;
  IF OLD.status = 'withdrawn' AND NEW.status <> 'withdrawn' THEN RAISE EXCEPTION 'A withdrawn output cannot be reinstated'; END IF;

  IF NEW.status <> OLD.status THEN
    IF NEW.status = 'released' THEN
      IF NOT releasing THEN RAISE EXCEPTION 'Release only happens through gate G5 (written Curator approval)'; END IF;
    ELSIF NEW.status = 'withdrawn' THEN
      IF uid IS NOT NULL AND NOT public.has_project_role(uid, NEW.project_id, ARRAY['owner', 'engagement_lead', 'curator']) THEN
        RAISE EXCEPTION 'Only the engagement lead or the Curator withdraws an output';
      END IF;
      NEW.shared_with_client := false;
    ELSIF OLD.status = 'draft' AND NEW.status = 'qa_review' THEN
      IF doc AND NOT NEW.attribution_checked THEN
        RAISE EXCEPTION 'Check the attribution line on every page: Produced by FridayAnalytics.org';
      END IF;
      IF NEW.kind <> 'dashboard' AND NEW.sha256 IS NULL THEN RAISE EXCEPTION 'Add the output file (and its hash) before QA'; END IF;
      IF NEW.kind = 'executive_brief' THEN
        lacking := public.report_incomplete(NEW.id);
        IF cardinality(lacking) > 0 THEN
          RAISE EXCEPTION 'The executive brief does not yet report against the brief: %', array_to_string(lacking, ', ');
        END IF;
      END IF;
      IF NEW.kind = 'release_pack' AND (
          NOT EXISTS (SELECT 1 FROM public.project_outputs x WHERE x.project_id = NEW.project_id AND x.kind = 'executive_brief' AND x.status IN ('held', 'released'))
       OR NOT EXISTS (SELECT 1 FROM public.project_outputs x WHERE x.project_id = NEW.project_id AND x.kind = 'limits_statement' AND x.status IN ('held', 'released'))) THEN
        RAISE EXCEPTION 'A release pack needs a passed executive brief and a passed limits statement';
      END IF;
    ELSIF OLD.status = 'qa_review' AND NEW.status = 'draft' THEN
      NULL;
    ELSIF OLD.status = 'qa_review' AND NEW.status = 'held' THEN
      IF uid IS NOT NULL AND (NOT public.has_project_role(uid, NEW.project_id, ARRAY['owner', 'engagement_lead', 'lead_analyst'])
                              OR uid = OLD.created_by) THEN
        RAISE EXCEPTION 'QA is passed by the lead analyst or engagement lead, and not by the author';
      END IF;
      NEW.qa_by := uid; NEW.qa_at := now();
    ELSE
      RAISE EXCEPTION 'Output status cannot go from % to %', OLD.status, NEW.status;
    END IF;
  END IF;
  IF NEW.shared_with_client IS DISTINCT FROM OLD.shared_with_client AND uid IS NOT NULL
     AND NOT public.has_project_role(uid, NEW.project_id, ARRAY['owner', 'engagement_lead']) THEN
    RAISE EXCEPTION 'Only the engagement lead shares an output with the client';
  END IF;
  IF NEW.status <> 'released' THEN NEW.released_at := OLD.released_at; END IF;
  RETURN NEW;
END; $$;