CREATE OR REPLACE FUNCTION public.access_users()
 RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $function$
DECLARE me uuid := auth.uid(); sa boolean := public.access_is_superadmin(auth.uid()); mg boolean := public.has_role(auth.uid(),'management'); cid uuid;
BEGIN
 IF me IS NULL THEN RAISE EXCEPTION 'Sign in to continue.'; END IF;
 SELECT client_id INTO cid FROM public.client_users WHERE user_id=me AND role='client_admin' AND status='active';
 IF NOT (sa OR mg OR (cid IS NOT NULL AND public.portal_is_admin(me,cid))) THEN RAISE EXCEPTION 'You cannot open Users and access.'; END IF;
 RETURN jsonb_build_object('scope',CASE WHEN sa THEN 'all' WHEN mg THEN 'members' ELSE 'client' END,
  'users',COALESCE((SELECT jsonb_agg(jsonb_build_object('user_id',a.user_id,'name',COALESCE(p.display_name,p.email),'full_name',p.full_name,'email',p.email,'level',a.level,'status',a.status,
     'roles',(SELECT COALESCE(jsonb_agg(role::text ORDER BY role::text),'[]') FROM public.user_roles r WHERE r.user_id=a.user_id),
     'client',(SELECT COALESCE(c.display_name,c.name) FROM public.client_users x JOIN public.clients c ON c.id=x.client_id WHERE x.user_id=a.user_id),
     'member_tier',(SELECT name FROM public.billing_tiers WHERE id=a.member_tier_id),
     'last_sign_in',(SELECT last_sign_in_at FROM auth.users au WHERE au.id=a.user_id),
     'is_me',a.user_id=me,'can_manage',public.access_can_manage(me,a.user_id))
    ORDER BY array_position(ARRAY['superadmin','fa_staff','client_admin','client_staff','member'],a.level), COALESCE(p.display_name,p.email))
   FROM public.account_access a LEFT JOIN public.profiles p ON p.id=a.user_id
   WHERE sa OR (mg AND NOT sa AND a.level IN ('client_admin','client_staff','member')) OR (NOT sa AND NOT mg AND a.level='client_staff' AND EXISTS (SELECT 1 FROM public.client_users x WHERE x.user_id=a.user_id AND x.client_id=cid))),'[]'::jsonb),
  'member_invitations',CASE WHEN sa OR mg THEN COALESCE((SELECT jsonb_agg(jsonb_build_object('id',id,'name',name,'email',email,'status',status,'expires',invite_expires_at,'tier',(SELECT name FROM public.billing_tiers WHERE id=tier_id)) ORDER BY created_at DESC) FROM public.member_invitations WHERE status='pending'),'[]'::jsonb) ELSE '[]'::jsonb END);
END $function$;