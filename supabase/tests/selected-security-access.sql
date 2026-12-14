-- Read-only regression tests: each assertion raises division-by-zero on failure.
-- Run against the connected database using the read_query tool.
WITH assertions AS (
  SELECT 'subscription_records_are_private' AS rule,
    NOT has_table_privilege('anon', 'public.subscriptions', 'SELECT')
    AND NOT EXISTS (
      SELECT 1 FROM pg_policies
      WHERE schemaname = 'public' AND tablename = 'subscriptions'
        AND (qual = 'true' OR roles && ARRAY['anon','public']::name[])
    ) AS passed
  UNION ALL
  SELECT 'logo_uploads_are_account_scoped', EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'storage' AND tablename = 'objects'
      AND policyname = 'Usuários autenticados podem fazer upload'
      AND cmd = 'INSERT' AND roles = ARRAY['authenticated']::name[]
      AND with_check LIKE '%bucket_id%distributor-logos%'
      AND with_check LIKE '%foldername(name)%auth.uid()%'
  )
)
SELECT rule, 1 / passed::integer AS passed FROM assertions;