-- Solo proyecto Directorio (también aloja Caja). Requiere campaign_comments.
BEGIN;
DO $$ BEGIN
  IF NOT EXISTS (SELECT FROM pg_class WHERE oid='public.campaign_comments'::regclass AND relrowsecurity)
  THEN RAISE EXCEPTION 'Revisar RLS de campaign_comments antes de instalar'; END IF;
END $$;
CREATE OR REPLACE FUNCTION public.ficoesa_comment_counts_v1(requested_ids jsonb)
RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
  SELECT coalesce(jsonb_object_agg(campaign_id::text,n),'{}'::jsonb)
  FROM (
    SELECT c.campaign_id, count(*) AS n
    FROM public.campaign_comments c
    WHERE c.campaign_id IN (
      SELECT r.campaign_id FROM jsonb_populate_recordset(NULL::public.campaign_comments,requested_ids) r
    )
    GROUP BY c.campaign_id
  ) counts;
$$;
REVOKE ALL ON FUNCTION public.ficoesa_comment_counts_v1(jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.ficoesa_comment_counts_v1(jsonb) TO authenticated;
COMMIT;
-- Índice candidato, ejecutar por separado tras revisar 01 (ver informe):
-- CREATE INDEX CONCURRENTLY IF NOT EXISTS ficoesa_comments_campaign_date_v1 ON public.campaign_comments (campaign_id, created_at);
