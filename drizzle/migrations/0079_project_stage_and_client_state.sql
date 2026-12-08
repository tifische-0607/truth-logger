ALTER TABLE public.projects ADD COLUMN stage text NOT NULL DEFAULT 'brief';
ALTER TABLE public.projects ALTER COLUMN stage SET DEFAULT 'concept';
ALTER TABLE public.projects ADD CONSTRAINT projects_stage_valid CHECK (stage IN ('concept','proposal','brief'));
COMMENT ON COLUMN public.projects.stage IS 'Pre-engagement stage ahead of numbered phase 0: concept -> proposal -> brief. Numbered phases 0-10 and gates apply only at brief.';

ALTER TABLE public.clients ADD COLUMN client_state text;
ALTER TABLE public.clients ADD CONSTRAINT clients_client_state_valid CHECK (client_state IS NULL OR client_state IN ('Lead','Prospect','Engaged','Secured','Lost','Deferred'));
COMMENT ON COLUMN public.clients.client_state IS 'Relationship state of the client (Lead, Prospect, Engaged, Secured, Lost, Deferred); NULL means not yet set.';

CREATE OR REPLACE FUNCTION public.project_stage_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
BEGIN
  IF NEW.stage IS DISTINCT FROM OLD.stage AND NEW.stage <> 'brief'
     AND EXISTS (SELECT 1 FROM public.project_gates g WHERE g.project_id = NEW.id) THEN
    RAISE EXCEPTION 'A gate is already signed; the project stays at Brief';
  END IF;
  RETURN NEW;
END $function$;
CREATE TRIGGER projects_stage_guard BEFORE UPDATE OF stage ON public.projects FOR EACH ROW EXECUTE FUNCTION public.project_stage_guard();

CREATE OR REPLACE FUNCTION public.project_gate_stage_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF EXISTS (SELECT 1 FROM public.projects p WHERE p.id = NEW.project_id AND p.stage <> 'brief') THEN
    RAISE EXCEPTION 'Move the project to Brief before signing a gate';
  END IF;
  RETURN NEW;
END $function$;
CREATE TRIGGER project_gates_stage_guard BEFORE INSERT ON public.project_gates FOR EACH ROW EXECUTE FUNCTION public.project_gate_stage_guard();

CREATE OR REPLACE FUNCTION public.sla_sync(_project uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE cur record; open_c public.phase_clocks; sop uuid; pstatus text; pstage text;
BEGIN
  SELECT status, stage INTO pstatus, pstage FROM public.projects WHERE id=_project;
  IF NOT FOUND THEN RETURN; END IF;
  SELECT * INTO cur FROM public.sla_project_phase(_project);
  SELECT * INTO open_c FROM public.phase_clocks WHERE project_id=_project AND completed_at IS NULL FOR UPDATE;
  IF FOUND AND (pstatus = 'closed' OR pstage <> 'brief' OR open_c.phase <> cur.phase OR open_c.cycle_no IS DISTINCT FROM cur.cycle_no) THEN
    UPDATE public.clock_pauses SET resumed_at=now() WHERE clock_id=open_c.id AND resumed_at IS NULL;
    UPDATE public.phase_clocks SET completed_at=now() WHERE id=open_c.id;
    INSERT INTO public.sla_events(project_id, clock_id, kind, detail)
      VALUES (_project, open_c.id, 'clock_stopped', public.sla_clock_status(open_c.id) || jsonb_build_object('phase', open_c.phase, 'cycle_no', open_c.cycle_no));
    open_c := NULL;
  END IF;
  IF open_c.id IS NULL AND pstatus <> 'closed' AND pstage = 'brief' THEN
    SELECT id INTO sop FROM public.sop_definitions WHERE phase=cur.phase ORDER BY version DESC LIMIT 1;
    INSERT INTO public.phase_clocks(project_id, phase, cycle_no, sop_id) VALUES (_project, cur.phase, cur.cycle_no, sop)
      RETURNING * INTO open_c;
    INSERT INTO public.sla_events(project_id, clock_id, kind, detail)
      VALUES (_project, open_c.id, 'clock_started', jsonb_build_object('phase', cur.phase, 'cycle_no', cur.cycle_no));
  ELSIF open_c.id IS NOT NULL THEN
    PERFORM public.sla_check_alerts(open_c.id);
  END IF;
END $function$;

DROP TRIGGER sla_sync_projects ON public.projects;
CREATE TRIGGER sla_sync_projects AFTER INSERT OR UPDATE OF status, design_stale, stage ON public.projects FOR EACH ROW EXECUTE FUNCTION public.sla_sync_trigger();

CREATE OR REPLACE FUNCTION public.client_admin_save(_client uuid, _details jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
 IF NOT (public.access_is_superadmin(auth.uid()) OR public.is_active_management(auth.uid())) THEN RAISE EXCEPTION 'Only an active SuperAdmin or Management can edit client details and database links.'; END IF;
 IF nullif(trim(_details->>'name'),'') IS NULL THEN RAISE EXCEPTION 'Client name is required.'; END IF;
 IF coalesce(_details->>'kind','organization') NOT IN ('organization','individual') THEN RAISE EXCEPTION 'Invalid client type.'; END IF;
 UPDATE public.clients SET name=trim(_details->>'name'),display_name=coalesce(nullif(trim(_details->>'display_name'),''),trim(_details->>'name')),kind=coalesce(_details->>'kind','organization'),legal_name=nullif(trim(_details->>'legal_name'),''),sector=nullif(trim(_details->>'sector'),''),contact_name=nullif(trim(_details->>'contact_name'),''),contact_email=nullif(trim(_details->>'contact_email'),''),phone=nullif(trim(_details->>'phone'),''),time_zone=nullif(trim(_details->>'time_zone'),''),notes=nullif(trim(_details->>'notes'),''),database_name=nullif(trim(_details->>'database_name'),''),database_schema=nullif(trim(_details->>'database_schema'),''),database_url=nullif(trim(_details->>'database_url'),''),classification=CASE WHEN _details ? 'classification' THEN nullif(_details->>'classification','') ELSE classification END,client_state=CASE WHEN _details ? 'client_state' THEN nullif(_details->>'client_state','') ELSE client_state END WHERE id=_client;
 IF NOT FOUND THEN RAISE EXCEPTION 'Client not found.'; END IF;
END $function$;