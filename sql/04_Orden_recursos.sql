-- Proyecto Directorio / Caja. Requiere la instalación de subdivisiones V3.3.
BEGIN;
ALTER TABLE public.marketing_toolbox_items ADD COLUMN IF NOT EXISTS section_position integer;

CREATE OR REPLACE FUNCTION public.ficoesa_item_position_guard_v1()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
BEGIN
  IF TG_OP='INSERT' THEN
    NEW.section_position := NULL;
  ELSIF NEW.section_id IS DISTINCT FROM OLD.section_id OR NEW.category IS DISTINCT FROM OLD.category THEN
    NEW.section_position := NULL;
  ELSIF NEW.section_position IS DISTINCT FROM OLD.section_position
    AND public.ficoesa_my_role() IS DISTINCT FROM 'admin' THEN
    RAISE EXCEPTION 'Solo administradores' USING ERRCODE='42501';
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS ficoesa_item_position_guard_v1 ON public.marketing_toolbox_items;
CREATE TRIGGER ficoesa_item_position_guard_v1 BEFORE INSERT OR UPDATE ON public.marketing_toolbox_items
FOR EACH ROW EXECUTE FUNCTION public.ficoesa_item_position_guard_v1();

CREATE OR REPLACE FUNCTION public.ficoesa_move_section_item_v1(
 p_section uuid, p_category text, p_item text, p_neighbor text, p_direction integer
) RETURNS void LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE
  ordered_ids text[];
  pos integer;
  changed integer;
  expected integer;
BEGIN
  IF public.ficoesa_my_role() IS DISTINCT FROM 'admin' THEN
    RAISE EXCEPTION 'Solo administradores' USING ERRCODE='42501';
  END IF;
  IF p_direction IS NULL OR p_direction NOT IN (-1,1) OR p_section IS NULL THEN
    RAISE EXCEPTION 'Movimiento no válido';
  END IF;
  LOCK TABLE public.marketing_toolbox_items IN SHARE ROW EXCLUSIVE MODE;
  SELECT array_agg(id::text ORDER BY section_position NULLS LAST,created_at DESC NULLS LAST,id)
  INTO ordered_ids FROM public.marketing_toolbox_items WHERE section_id=p_section AND category=p_category;
  pos := array_position(ordered_ids,p_item);
  IF pos IS NULL OR p_neighbor IS NULL OR ordered_ids[pos+p_direction] IS DISTINCT FROM p_neighbor THEN
    RAISE EXCEPTION 'El orden ha cambiado. Revisa las posiciones y vuelve a intentarlo.';
  END IF;
  ordered_ids[pos] := p_neighbor;
  ordered_ids[pos+p_direction] := p_item;
  SELECT count(*) INTO expected FROM unnest(ordered_ids) WITH ORDINALITY AS u(item_id,rank)
  JOIN public.marketing_toolbox_items i ON i.id::text=u.item_id WHERE i.section_position IS DISTINCT FROM u.rank;
  UPDATE public.marketing_toolbox_items i SET section_position=u.rank::integer
  FROM unnest(ordered_ids) WITH ORDINALITY AS u(item_id,rank)
  WHERE i.id::text=u.item_id AND i.section_id=p_section AND i.category=p_category AND i.section_position IS DISTINCT FROM u.rank;
  GET DIAGNOSTICS changed=ROW_COUNT;
  IF changed <> expected THEN RAISE EXCEPTION 'No se pudo guardar el orden completo'; END IF;
END $$;
REVOKE ALL ON FUNCTION public.ficoesa_move_section_item_v1(uuid,text,text,text,integer) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.ficoesa_move_section_item_v1(uuid,text,text,text,integer) TO authenticated;
NOTIFY pgrst,'reload schema';
COMMIT;
