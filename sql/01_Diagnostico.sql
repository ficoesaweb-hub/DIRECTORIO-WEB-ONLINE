-- Ejecutar en cada proyecto desde SQL Editor. Solo lectura.
SELECT current_database() AS base, now() AS instante, stats_reset
FROM pg_stat_database WHERE datname=current_database();

SELECT s.relname, s.n_live_tup AS filas_estimadas, s.seq_scan, s.idx_scan,
       pg_size_pretty(pg_total_relation_size(s.relid)) AS tamano, c.relrowsecurity AS rls
FROM pg_stat_user_tables s JOIN pg_class c ON c.oid=s.relid
WHERE s.schemaname='public' ORDER BY pg_total_relation_size(s.relid) DESC;

SELECT t.relname AS tabla, i.relname AS indice, ix.indisvalid AS valido,
       pg_get_indexdef(i.oid) AS definicion, u.idx_scan
FROM pg_index ix JOIN pg_class i ON i.oid=ix.indexrelid
JOIN pg_class t ON t.oid=ix.indrelid
LEFT JOIN pg_stat_user_indexes u ON u.indexrelid=i.oid
WHERE t.relnamespace='public'::regnamespace ORDER BY 1,2;

SELECT schemaname,tablename,policyname,roles,cmd FROM pg_policies
WHERE schemaname IN ('public','storage') ORDER BY 1,2,3;
