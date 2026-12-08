ALTER TABLE public.clients ADD COLUMN classification text;
ALTER TABLE public.clients ADD CONSTRAINT clients_classification_valid CHECK (classification IS NULL OR classification IN ('Clients','Civil partners','Academic partners','Others','None'));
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
 UPDATE public.clients SET name=trim(_details->>'name'),display_name=coalesce(nullif(trim(_details->>'display_name'),''),trim(_details->>'name')),kind=coalesce(_details->>'kind','organization'),legal_name=nullif(trim(_details->>'legal_name'),''),sector=nullif(trim(_details->>'sector'),''),contact_name=nullif(trim(_details->>'contact_name'),''),contact_email=nullif(trim(_details->>'contact_email'),''),phone=nullif(trim(_details->>'phone'),''),time_zone=nullif(trim(_details->>'time_zone'),''),notes=nullif(trim(_details->>'notes'),''),database_name=nullif(trim(_details->>'database_name'),''),database_schema=nullif(trim(_details->>'database_schema'),''),database_url=nullif(trim(_details->>'database_url'),''),classification=CASE WHEN _details ? 'classification' THEN nullif(_details->>'classification','') ELSE classification END WHERE id=_client;
 IF NOT FOUND THEN RAISE EXCEPTION 'Client not found.'; END IF;
END $function$;
COMMENT ON COLUMN public.clients.classification IS 'User-selected relationship classification, separate from organisation/individual identity and billing tier; NULL means not yet selected.';