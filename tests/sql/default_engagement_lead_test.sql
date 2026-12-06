-- Read-only checks after the requested default has been set; each result must be true.
SELECT EXISTS (
 SELECT 1 FROM public.engagement_defaults d JOIN public.profiles p ON p.id=d.lead_user_id
 WHERE d.singleton AND lower(p.email)='hafidz@fridayanalytics.org'
) AS hafidz_is_default_lead;

SELECT NOT EXISTS (
 SELECT 1 FROM public.projects p
 WHERE NOT EXISTS (SELECT 1 FROM public.housekeeping_deletions h WHERE h.kind='project' AND h.record_id=p.id)
 AND NOT EXISTS (SELECT 1 FROM public.project_members m WHERE m.project_id=p.id AND m.role='engagement_lead')
) AS existing_unassigned_engagements_filled;

SELECT EXISTS (
 SELECT 1 FROM public.project_members m JOIN public.profiles p ON p.id=m.user_id
 WHERE m.project_id='4c9663a6-efaa-4129-91a9-59a0445105e2' AND m.role='engagement_lead'
 AND lower(p.email)='hafidz@fridayanalytics.org' AND m.added_at='2026-12-06T06:49:52.708054+00:00'::timestamptz
) AS existing_sample_lead_unchanged;

SELECT NOT has_function_privilege('anon','public.engagement_set_default_lead(uuid,boolean)','EXECUTE')
 AND NOT has_table_privilege('authenticated','public.engagement_defaults','UPDATE')
 AS default_cannot_be_changed_without_guarded_function;

SELECT EXISTS (
 SELECT 1 FROM public.projects p JOIN public.project_members m ON m.project_id=p.id
 JOIN public.profiles u ON u.id=m.user_id
 WHERE p.name='Sample Default Lead Verification' AND m.role='engagement_lead'
 AND lower(u.email)='hafidz@fridayanalytics.org'
) AS new_engagement_uses_hafidz;