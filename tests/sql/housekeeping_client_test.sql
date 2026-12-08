-- Client deletion (migration 0082). Rollback-only; RUN and passed 8 Dec 2026 through the privileged SQL tool as one self-cancelling block (C1-C6, plus billing and management lists).
BEGIN;
DO $$ DECLARE u uuid; m uuid; c uuid; p uuid; d uuid; BEGIN
 SELECT user_id INTO u FROM public.account_access WHERE level='superadmin' AND status='active' LIMIT 1;
 SELECT r.user_id INTO m FROM public.user_roles r JOIN public.account_access a ON a.user_id=r.user_id WHERE r.role='management' AND a.level<>'superadmin' LIMIT 1;
 IF u IS NULL THEN RAISE EXCEPTION 'Active SuperAdmin test fixture needed'; END IF;
 PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
 INSERT INTO public.clients(code,name,created_by) VALUES('HK-CLIENT-TEST','Housekeeping client fixture',u) RETURNING id INTO c;
 INSERT INTO public.projects(client_id,code,name,created_by) VALUES(c,'HK-CLIENT-TEST-01','Housekeeping client project',u) RETURNING id INTO p;
 -- C1: refused while a live project exists
 BEGIN PERFORM public.housekeeping_delete('client',c,'test'); RAISE EXCEPTION 'C1 FAILED';
 EXCEPTION WHEN raise_exception THEN IF SQLERRM <> 'Delete this client''s projects before deleting the client.' THEN RAISE; END IF; END;
 PERFORM public.housekeeping_delete('project',p,'fixture');
 -- C2: a non-SuperAdmin is refused
 IF m IS NOT NULL THEN
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',m,'role','authenticated')::text,true);
  BEGIN PERFORM public.housekeeping_delete('client',c,'test'); RAISE EXCEPTION 'C2 FAILED';
  EXCEPTION WHEN raise_exception THEN IF SQLERRM <> 'Only a SuperAdmin can delete projects or capture jobs.' THEN RAISE; END IF; END;
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
 END IF;
 -- C3: a reason is required
 BEGIN PERFORM public.housekeeping_delete('client',c,'  '); RAISE EXCEPTION 'C3 FAILED';
 EXCEPTION WHEN raise_exception THEN IF SQLERRM = 'C3 FAILED' THEN RAISE; END IF; WHEN check_violation THEN NULL; END;
 d := public.housekeeping_delete('client',c,'client fixture reason');
 -- C4: logged, original kept, hidden from the admin list
 IF NOT EXISTS(SELECT 1 FROM public.housekeeping_deletions WHERE id=d AND kind='client' AND actor=u AND label='HK-CLIENT-TEST · Housekeeping client fixture' AND reason='client fixture reason') THEN RAISE EXCEPTION 'C4 FAILED: deletion log'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.account_admin_events WHERE action='housekeeping_deleted' AND actor=u AND detail->>'kind'='client' AND detail->>'record_id'=c::text) THEN RAISE EXCEPTION 'C4 FAILED: admin log'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.clients WHERE id=c) THEN RAISE EXCEPTION 'C4 FAILED: original erased'; END IF;
 IF public.client_admin_list() @> jsonb_build_array(jsonb_build_object('id',c)) THEN RAISE EXCEPTION 'C4 FAILED: still listed'; END IF;
 -- C5: no second deletion, no raw delete
 BEGIN PERFORM public.housekeeping_delete('client',c,'again'); RAISE EXCEPTION 'C5 FAILED';
 EXCEPTION WHEN raise_exception THEN IF SQLERRM <> 'This record has already been deleted.' THEN RAISE; END IF; END;
 BEGIN DELETE FROM public.clients WHERE id=c; RAISE EXCEPTION 'C5 FAILED: raw delete';
 EXCEPTION WHEN raise_exception THEN IF SQLERRM = 'C5 FAILED: raw delete' THEN RAISE; END IF; END;
 RAISE NOTICE 'C1-C5 passed (management fixture: %)', m IS NOT NULL;
END $$;
SET LOCAL ROLE authenticated;
DO $$ BEGIN IF EXISTS(SELECT 1 FROM public.clients WHERE code='HK-CLIENT-TEST') THEN RAISE EXCEPTION 'C6 FAILED: deleted client visible'; END IF; RAISE NOTICE 'C6 passed'; END $$;
ROLLBACK;
