REVOKE ALL ON public.engagement_defaults FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.engagement_defaults TO authenticated;
GRANT ALL ON public.engagement_defaults TO service_role;