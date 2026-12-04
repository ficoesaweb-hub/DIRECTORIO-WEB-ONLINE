-- FICOESA Creative Hub: nombres visibles de divisiones y tipos de ficha.
-- Ejecutar en el proyecto Directorio / Caja de Herramientas, no en Connect.
-- No cambia IDs, categorias, rutas, recursos ni el orden existente.
BEGIN;
CREATE TABLE IF NOT EXISTS public.marketing_toolbox_display_names (
  kind text NOT NULL,
  code text NOT NULL,
  name text NOT NULL CHECK (char_length(btrim(name)) BETWEEN 2 AND 80 AND name = btrim(name)),
  PRIMARY KEY (kind, code),
  CHECK ((kind = 'category' AND code IN ('fichas','merchandising','plv','recursos','catalogos','ferias','novedades'))
      OR (kind = 'type' AND code IN ('tecnicas','comerciales','argumentarios','clientes')))
);
CREATE UNIQUE INDEX IF NOT EXISTS marketing_toolbox_display_names_unique
  ON public.marketing_toolbox_display_names (kind, lower(btrim(name)));
INSERT INTO public.marketing_toolbox_display_names (kind,code,name) VALUES
 ('category','fichas','Fichas'),
 ('category','merchandising','Merchandising'),
 ('category','plv','PLV Y MOBILIARIO'),
 ('category','recursos','Recursos'),
 ('category','catalogos','Catálogos y folletos'),
 ('category','ferias','FERIAS Y EXPOSICIONES'),
 ('category','novedades','Novedades'),
 ('type','tecnicas','Fichas técnicas'),
 ('type','comerciales','Fichas comerciales'),
 ('type','argumentarios','Argumentarios'),
 ('type','clientes','Fichas clientes')
ON CONFLICT (kind,code) DO NOTHING;
ALTER TABLE public.marketing_toolbox_display_names ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Toolbox names read" ON public.marketing_toolbox_display_names;
DROP POLICY IF EXISTS "Toolbox names admin update" ON public.marketing_toolbox_display_names;
CREATE POLICY "Toolbox names read" ON public.marketing_toolbox_display_names
 FOR SELECT TO authenticated USING (public.ficoesa_my_role() IN ('admin','worker','boss'));
CREATE POLICY "Toolbox names admin update" ON public.marketing_toolbox_display_names
 FOR UPDATE TO authenticated USING (public.ficoesa_my_role() = 'admin')
 WITH CHECK (public.ficoesa_my_role() = 'admin');
REVOKE ALL ON public.marketing_toolbox_display_names FROM PUBLIC, anon, authenticated;
GRANT SELECT, UPDATE(name) ON public.marketing_toolbox_display_names TO authenticated;
-- Las subdivisiones existentes conservan sus politicas V3.3; refuerzo restrictivo
-- para impedir UPDATE por no administradores incluso si hay otra politica permisiva.
ALTER TABLE public.marketing_toolbox_sections ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Toolbox sections rename admin guard" ON public.marketing_toolbox_sections;
CREATE POLICY "Toolbox sections rename admin guard" ON public.marketing_toolbox_sections
 AS RESTRICTIVE FOR UPDATE TO authenticated
 USING (public.ficoesa_my_role() = 'admin') WITH CHECK (public.ficoesa_my_role() = 'admin');
COMMIT;
NOTIFY pgrst, 'reload schema';
