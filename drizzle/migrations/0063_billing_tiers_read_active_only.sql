DROP POLICY IF EXISTS "billing_tiers_read" ON public.billing_tiers;
CREATE POLICY "billing_tiers_read" ON public.billing_tiers FOR SELECT TO authenticated USING ((select public.access_active((select auth.uid()))));
REVOKE ALL ON public.billing_tiers FROM anon;