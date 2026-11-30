-- Solo proyecto Connect. Requiere connect_rooms y connect_messages.
BEGIN;
DO $$ BEGIN
  IF (SELECT count(*) FROM pg_class WHERE oid IN ('public.connect_rooms'::regclass,'public.connect_messages'::regclass) AND relrowsecurity) <> 2
  THEN RAISE EXCEPTION 'Revisar RLS de salas y mensajes antes de instalar'; END IF;
END $$;
CREATE OR REPLACE FUNCTION public.ficoesa_room_activity_v1(others_only boolean)
RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
  SELECT coalesce(jsonb_object_agg(r.id::text,m.created_at),'{}'::jsonb)
  FROM public.connect_rooms r
  CROSS JOIN LATERAL (
    SELECT msg.created_at FROM public.connect_messages msg
    WHERE msg.room_id=r.id AND msg.expires_at>now()
      AND (NOT others_only OR msg.user_id <> (SELECT auth.uid()))
    ORDER BY msg.created_at DESC LIMIT 1
  ) m;
$$;
REVOKE ALL ON FUNCTION public.ficoesa_room_activity_v1(boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.ficoesa_room_activity_v1(boolean) TO authenticated;
COMMIT;
-- Índice candidato, ejecutar por separado tras revisar 01 (ver informe):
-- CREATE INDEX CONCURRENTLY IF NOT EXISTS ficoesa_messages_room_date_v1 ON public.connect_messages (room_id, created_at DESC);
