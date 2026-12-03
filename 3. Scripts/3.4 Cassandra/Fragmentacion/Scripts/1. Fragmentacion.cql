-- MypeInventario | Cassandra | FRAGMENTACIÓN (particionamiento por token). En Cassandra la fragmentación es NATIVA: la PARTITION KEY decide el fragmento.
-- CRITERIO: cada fila se asigna por hash murmur3(partition key) a un rango de tokens del anillo; con 16 vnodes por nodo los rangos se reparten
--           entre cass1, cass2 y cass3 y se replican (RF=3). Las claves se diseñaron para repartir uniformemente y acotar el tamaño de cada partición:
--   kardex_por_sku                 ((id_comerciante, id_sku))             -> un fragmento por SKU y tienda
--   ventas_por_comerciante_dia     ((id_comerciante, fecha_dia))          -> bucket DIARIO: evita particiones que crecen sin límite
--   ventas_por_canal_mes           ((id_comerciante, anio_mes, canal))    -> bucket mensual por canal
--   alertas_por_comerciante_estado ((id_comerciante, estado))
--   sync_eventos_por_dispositivo   ((id_dispositivo, fecha_dia))          -> bucket diario por dispositivo
USE mypeinventario;
-- 1) Token de cada partición (a qué fragmento va): filas distintas -> tokens distintos
SELECT id_comerciante, id_sku, token(id_comerciante, id_sku) AS token FROM kardex_por_sku LIMIT 10;
SELECT id_comerciante, fecha_dia, token(id_comerciante, fecha_dia) AS token FROM ventas_por_comerciante_dia LIMIT 10;
-- 2) Consultas dirigidas: filtran por la partition key completa -> 1 solo fragmento (rápido). Una consulta sin la clave exige ALLOW FILTERING (se evita).
SELECT COUNT(*) FROM ventas_por_canal_mes WHERE id_comerciante=1 AND anio_mes='2026-10' AND canal='WHATSAPP';
-- 3) Evidencias en terminal (capturar):
--    docker exec cass1 nodetool describering mypeinventario                 (rangos de tokens y réplicas)
--    docker exec cass1 nodetool ring | head -40                             (anillo con vnodes)
--    docker exec cass1 nodetool status mypeinventario                       (Owns % efectivo por nodo)
--    docker exec cass1 nodetool getendpoints mypeinventario kardex_por_sku '1:1'
--    docker exec cass1 nodetool tablestats mypeinventario.kardex_por_sku    (tamaño y nº de particiones por nodo)
--    docker exec cass1 nodetool tablehistograms mypeinventario kardex_por_sku (distribución del tamaño de partición)
