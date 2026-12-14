CREATE OR REPLACE FUNCTION public.get_orderable_distributor_ids(p_city_id uuid DEFAULT NULL, p_slug text DEFAULT NULL)
RETURNS TABLE (distributor_id uuid)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT d.id
  FROM public.distributors d
  WHERE d.is_active = true
    AND (p_city_id IS NOT NULL OR p_slug IS NOT NULL)
    AND (p_city_id IS NULL OR d.city_id = p_city_id)
    AND (p_slug IS NULL OR d.slug = p_slug)
    AND EXISTS (
      SELECT 1 FROM public.subscriptions s
      WHERE s.distributor_id = d.id
        AND s.status = 'active'
        AND (s.expires_at IS NULL OR s.expires_at > now())
    );
$$;
REVOKE ALL ON FUNCTION public.get_orderable_distributor_ids(uuid, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_orderable_distributor_ids(uuid, text) TO anon, authenticated, service_role;
COMMENT ON FUNCTION public.get_orderable_distributor_ids(uuid, text) IS 'Public availability lookup returns distributor IDs only, scoped to a city or slug, without exposing subscription records.';
DROP POLICY IF EXISTS "Public can view subscription status" ON public.subscriptions;
REVOKE SELECT ON TABLE public.subscriptions FROM anon;
ALTER POLICY "Usuários autenticados podem fazer upload" ON storage.objects
TO authenticated
WITH CHECK (
  bucket_id = 'distributor-logos'
  AND (storage.foldername(name))[1] = (SELECT auth.uid()::text)
);