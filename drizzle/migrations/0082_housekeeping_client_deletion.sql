ALTER TABLE public.housekeeping_deletions DROP CONSTRAINT housekeeping_deletions_kind_check;
ALTER TABLE public.housekeeping_deletions ADD CONSTRAINT housekeeping_deletions_kind_check CHECK (kind IN ('project','capture_job','client'));

CREATE OR REPLACE FUNCTION public.housekeeping_deletion_guard() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE _label text; _status text;
BEGIN
 IF auth.uid() IS NULL OR NOT public.access_is_superadmin(auth.uid()) THEN RAISE EXCEPTION 'Only a SuperAdmin can delete projects or capture jobs.'; END IF;
 NEW.actor := auth.uid(); NEW.deleted_at := now();
 IF NEW.kind='project' THEN
  SELECT code || ' · ' || name INTO _label FROM public.projects WHERE id=NEW.record_id FOR UPDATE;
 ELSIF NEW.kind='capture_job' THEN
  SELECT id::text, status INTO _label, _status FROM public.capture_jobs WHERE id=NEW.record_id FOR UPDATE;
  IF _status='running' THEN RAISE EXCEPTION 'Stop the running capture job before deleting it.'; END IF;
 ELSIF NEW.kind='client' THEN
  SELECT code || ' · ' || name INTO _label FROM public.clients WHERE id=NEW.record_id FOR UPDATE;
  IF _label IS NULL THEN RAISE EXCEPTION 'Client not found.'; END IF;
  IF EXISTS (SELECT 1 FROM public.projects p WHERE p.client_id=NEW.record_id AND NOT public.housekeeping_is_deleted('project',p.id)) THEN
   RAISE EXCEPTION 'Delete this client''s projects before deleting the client.'; END IF;
  IF EXISTS (SELECT 1 FROM public.client_users u WHERE u.client_id=NEW.record_id AND u.status IN ('pending','active')) THEN
   RAISE EXCEPTION 'Deactivate this client''s logins and cancel pending invitations before deleting the client.'; END IF;
 END IF;
 IF _label IS NULL THEN RAISE EXCEPTION 'Project or capture job not found.'; END IF;
 IF public.housekeeping_is_deleted(NEW.kind,NEW.record_id) THEN RAISE EXCEPTION 'This record has already been deleted.'; END IF;
 IF NEW.reason IS NULL OR length(btrim(NEW.reason)) NOT BETWEEN 1 AND 1000 THEN RAISE EXCEPTION 'Enter a deletion reason (1 to 1000 characters).'; END IF;
 NEW.reason := btrim(NEW.reason); NEW.label := _label;
 INSERT INTO public.account_admin_events(actor,target,action,detail) VALUES (NEW.actor,NEW.actor,'housekeeping_deleted',jsonb_build_object('kind',NEW.kind,'record_id',NEW.record_id,'label',NEW.label,'reason',NEW.reason,'deleted_at',NEW.deleted_at));
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.housekeeping_deletion_guard() FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.housekeeping_delete(_kind text,_id uuid,_reason text) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE _deletion uuid;
BEGIN
 IF auth.uid() IS NULL OR NOT public.access_is_superadmin(auth.uid()) THEN RAISE EXCEPTION 'Only a SuperAdmin can delete projects or capture jobs.'; END IF;
 IF _kind IS NULL OR _kind NOT IN ('project','capture_job','client') THEN RAISE EXCEPTION 'Only projects, capture jobs and clients can be deleted here.'; END IF;
 INSERT INTO public.housekeeping_deletions(kind,record_id,actor,label,reason) VALUES (_kind,_id,auth.uid(),'pending',_reason) RETURNING id INTO _deletion;
 RETURN _deletion;
END;
$$;
REVOKE ALL ON FUNCTION public.housekeeping_delete(text,uuid,text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.housekeeping_delete(text,uuid,text) TO authenticated;

CREATE POLICY "Hide deleted clients" ON public.clients AS RESTRICTIVE FOR SELECT TO authenticated USING (NOT public.housekeeping_is_deleted('client',id));
CREATE TRIGGER housekeeping_client_original_guard BEFORE DELETE ON public.clients FOR EACH ROW EXECUTE FUNCTION public.housekeeping_original_guard();

CREATE OR REPLACE FUNCTION public.client_admin_list() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO 'public' AS $function$
BEGIN
 IF NOT public.access_active(auth.uid()) OR NOT (public.access_is_superadmin(auth.uid()) OR public.has_role(auth.uid(),'management')) THEN RAISE EXCEPTION 'Client administration is for SuperAdmin and Management only.'; END IF;
 RETURN coalesce((SELECT jsonb_agg(to_jsonb(c) || jsonb_build_object('seats_used',public.billing_seats_used(c.id)) ORDER BY c.name) FROM public.clients c WHERE NOT public.housekeeping_is_deleted('client',c.id)),'[]'::jsonb);
END $function$;

CREATE OR REPLACE FUNCTION public.billing_clients() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO 'public' AS $function$
BEGIN
 IF NOT public.billing_is_finance(auth.uid()) THEN RAISE EXCEPTION 'Billing is open to the owner and Management only.'; END IF;
 RETURN coalesce((SELECT jsonb_agg(jsonb_build_object('id',c.id,'name',c.name,'code',c.code,'tier_id',c.tier_id,'seats_used',public.billing_seats_used(c.id)) ORDER BY c.name)
  FROM public.clients c WHERE c.status='active' AND NOT public.housekeeping_is_deleted('client',c.id)),'[]'::jsonb);
END $function$;

DO $$
DECLARE _def text; _new text;
BEGIN
 _def := pg_get_functiondef('public.mgmt_portfolio()'::regprocedure);
 _new := replace(_def, 'ORDER BY c.name) FROM public.clients c)', 'ORDER BY c.name) FROM public.clients c WHERE NOT public.housekeeping_is_deleted(''client'',c.id))');
 IF _new = _def THEN RAISE EXCEPTION 'mgmt_portfolio client list not found; update it by hand'; END IF;
 EXECUTE _new;
END $$;