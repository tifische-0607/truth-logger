CREATE OR REPLACE FUNCTION public.client_admin_save(_client uuid, _details jsonb)
 RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
BEGIN
 IF NOT (public.access_is_superadmin(auth.uid()) OR public.is_active_management(auth.uid())) THEN RAISE EXCEPTION 'Only an active SuperAdmin or Management can edit client details and database links.'; END IF;
 IF nullif(trim(_details->>'name'),'') IS NULL THEN RAISE EXCEPTION 'Client name is required.'; END IF;
 IF coalesce(_details->>'kind','organization') NOT IN ('organization','individual') THEN RAISE EXCEPTION 'Invalid client type.'; END IF;
 UPDATE public.clients SET name=trim(_details->>'name'),display_name=coalesce(nullif(trim(_details->>'display_name'),''),trim(_details->>'name')),kind=coalesce(_details->>'kind','organization'),legal_name=nullif(trim(_details->>'legal_name'),''),sector=nullif(trim(_details->>'sector'),''),contact_name=nullif(trim(_details->>'contact_name'),''),contact_email=nullif(trim(_details->>'contact_email'),''),phone=nullif(trim(_details->>'phone'),''),time_zone=nullif(trim(_details->>'time_zone'),''),notes=nullif(trim(_details->>'notes'),''),database_name=nullif(trim(_details->>'database_name'),''),database_schema=nullif(trim(_details->>'database_schema'),''),database_url=nullif(trim(_details->>'database_url'),'') WHERE id=_client;
 IF NOT FOUND THEN RAISE EXCEPTION 'Client not found.'; END IF;
END $function$;
CREATE OR REPLACE FUNCTION public.client_details_guard()
 RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
BEGIN
 IF (to_jsonb(NEW)-ARRAY['updated_at','tier_id','portal_enabled']) IS DISTINCT FROM (to_jsonb(OLD)-ARRAY['updated_at','tier_id','portal_enabled']) THEN
  IF NOT (public.access_is_superadmin(auth.uid()) OR public.is_active_management(auth.uid())) THEN RAISE EXCEPTION 'Only an active SuperAdmin or Management can edit client details and database links.'; END IF;
  IF NEW.database_url IS NOT NULL AND (NEW.database_url !~ '^https://[^/@?#[:space:]]+([/?#]|$)' OR NEW.database_url ~ '[?#]') THEN RAISE EXCEPTION 'Database link must be HTTPS without credentials, query parameters or fragments.'; END IF;
  IF NEW.database_schema IS NOT NULL AND NEW.database_schema !~ '^[a-z_][a-z0-9_]{0,62}$' THEN RAISE EXCEPTION 'Use a valid lowercase schema name.'; END IF;
  INSERT INTO public.client_detail_events(client_id,actor,before_details,after_details) VALUES (OLD.id,auth.uid(),to_jsonb(OLD)-ARRAY['updated_at'],to_jsonb(NEW)-ARRAY['updated_at']);
 END IF;
 RETURN NEW;
END $function$;
CREATE OR REPLACE FUNCTION public.access_can_manage(actor uuid, target uuid)
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $function$
 SELECT actor IS NOT NULL AND target IS NOT NULL AND actor<>target AND public.access_active(actor) AND (
   public.access_is_superadmin(actor)
   OR (public.is_active_management(actor) AND public.access_level_of(target) IN ('client_admin','client_staff','member'))
   OR EXISTS (SELECT 1 FROM public.client_users t WHERE t.user_id=target AND t.role='client_user' AND public.portal_is_admin(actor,t.client_id))); $function$;