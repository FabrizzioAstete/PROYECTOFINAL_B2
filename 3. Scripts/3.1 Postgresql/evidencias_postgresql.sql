-- EVIDENCIAS PostgreSQL (ejecutar con psql DESPUÉS de 1..6 y de la fragmentación):
--   psql -U postgres -d mypeinventario -f evidencias_postgresql.sql
-- Cada bloque guarda su salida en salidas\pg_*.txt (texto = evidencia) Y ADEMÁS conviene tomar captura de pantalla de la consola.
\set ON_ERROR_STOP off
\timing on
SET search_path TO mype, public;
\o salidas/pg_E01_conteos.txt
SELECT 'COMERCIANTE' t,COUNT(*) FROM comerciante UNION ALL SELECT 'CATEGORIA',COUNT(*) FROM categoria UNION ALL SELECT 'PROVEEDOR',COUNT(*) FROM proveedor UNION ALL SELECT 'PRODUCTO_ITEM',COUNT(*) FROM producto_item UNION ALL SELECT 'VARIANTE_SKU',COUNT(*) FROM variante_sku UNION ALL SELECT 'VENTA_PUNTO',COUNT(*) FROM venta_punto UNION ALL SELECT 'DETALLE_VENTA',COUNT(*) FROM detalle_venta;
\o salidas/pg_E02_funciones.txt
SELECT * FROM fn_stock_bajo(10) LIMIT 10;
SELECT * FROM fn_ventas_por_canal(1,'2026-01-01','2027-01-01');
SELECT fn_ticket_promedio(1) AS ticket_promedio;
CALL sp_registrar_venta(1,'YAPE','TIENDA','[{"id_sku":1,"cantidad":1}]'::jsonb);
SELECT id_sku, stock_actual FROM variante_sku WHERE id_sku=1;
SELECT * FROM venta_punto ORDER BY id_venta DESC LIMIT 1;
CALL sp_anular_venta((SELECT MAX(id_venta) FROM venta_punto));
SELECT id_venta, estado FROM venta_punto ORDER BY id_venta DESC LIMIT 1;
SELECT id_sku, stock_actual FROM variante_sku WHERE id_sku=1;
-- ---- ÍNDICES: antes (sin índice) y después (con índice) ----
\o salidas/pg_E03_indice_stock_bajo.txt
DROP INDEX IF EXISTS ix_sku_stock_bajo;   ANALYZE variante_sku;
\echo === SIN INDICE ===
EXPLAIN (ANALYZE, BUFFERS) SELECT id_sku, stock_actual FROM variante_sku WHERE estado='ACTIVO' AND stock_actual <= stock_minimo;
CREATE INDEX ix_sku_stock_bajo ON variante_sku (id_producto, stock_actual) WHERE estado='ACTIVO' AND stock_actual <= stock_minimo;  ANALYZE variante_sku;
\echo === CON INDICE ===
EXPLAIN (ANALYZE, BUFFERS) SELECT id_sku, stock_actual FROM variante_sku WHERE estado='ACTIVO' AND stock_actual <= stock_minimo;
\o salidas/pg_E04_indice_barras.txt
DROP INDEX IF EXISTS ix_sku_barras_activo;  ANALYZE variante_sku;
\echo === SIN INDICE ===
EXPLAIN (ANALYZE) SELECT id_sku, precio_venta FROM variante_sku WHERE codigo_barras='7750000000010' AND estado='ACTIVO';
CREATE INDEX ix_sku_barras_activo ON variante_sku (codigo_barras) WHERE estado='ACTIVO' AND codigo_barras IS NOT NULL;  ANALYZE variante_sku;
\echo === CON INDICE ===
EXPLAIN (ANALYZE) SELECT id_sku, precio_venta FROM variante_sku WHERE codigo_barras='7750000000010' AND estado='ACTIVO';
\o salidas/pg_E05_indice_include.txt
DROP INDEX IF EXISTS ix_venta_com_fecha;  ANALYZE venta_punto;
\echo === SIN INDICE ===
EXPLAIN (ANALYZE) SELECT id_venta, fe_venta, total, canal, estado FROM venta_punto WHERE id_comerciante=1 ORDER BY fe_venta DESC LIMIT 20;
CREATE INDEX ix_venta_com_fecha ON venta_punto (id_comerciante, fe_venta DESC) INCLUDE (total, canal, estado);  VACUUM ANALYZE venta_punto;
\echo === CON INDICE (esperado: Index Only Scan) ===
EXPLAIN (ANALYZE) SELECT id_venta, fe_venta, total, canal, estado FROM venta_punto WHERE id_comerciante=1 ORDER BY fe_venta DESC LIMIT 20;
\o salidas/pg_E06_indice_brin.txt
\echo === TAMAÑO BRIN vs B-tree ===
CREATE INDEX IF NOT EXISTS tmp_btree_fecha ON venta_punto (fe_venta);
SELECT indexrelname, pg_size_pretty(pg_relation_size(indexrelid)) AS tamano FROM pg_stat_user_indexes WHERE indexrelname IN ('brin_venta_fecha','tmp_btree_fecha');
DROP INDEX tmp_btree_fecha;
EXPLAIN (ANALYZE) SELECT COUNT(*), SUM(total) FROM venta_punto WHERE fe_venta >= '2026-06-01' AND fe_venta < '2026-07-01';
\o salidas/pg_E07_indice_categoria.txt
EXPLAIN (ANALYZE) SELECT p.nombre, v.precio_venta FROM producto_item p JOIN variante_sku v ON v.id_producto=p.id_producto WHERE p.id_categoria=3 AND p.estado='ACTIVO';
-- ---- FRAGMENTACIÓN ----
\o salidas/pg_E08_fragmentacion.txt
SELECT tableoid::regclass AS fragmento, COUNT(*) FROM venta_punto_frag GROUP BY 1 ORDER BY 1;
EXPLAIN SELECT * FROM venta_punto_frag WHERE fe_venta >= '2026-10-01' AND fe_venta < '2027-01-01';
-- ---- USUARIOS ----
\o salidas/pg_E09_usuarios.txt
\du
SELECT grantee, table_name, privilege_type FROM information_schema.table_privileges WHERE table_schema='mype' AND grantee LIKE 'rol_%' ORDER BY 1,2,3;
SELECT grantee, table_name, column_name, privilege_type FROM information_schema.column_privileges WHERE table_schema='mype' AND grantee='rol_soporte' AND privilege_type='UPDATE';
\o
