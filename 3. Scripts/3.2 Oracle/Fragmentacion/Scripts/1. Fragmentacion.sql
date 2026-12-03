-- MypeInventario | Oracle 19c/21c | FRAGMENTACIÓN HORIZONTAL (particionamiento) — conectado como MYPE_OWNER, DESPUÉS de 6. Data.sql
-- Los fragmentos YA están definidos en 2. Tablas.sql; este script los documenta, los valida y muestra su mantenimiento.
--
-- CRITERIOS
--  F1  MOVIMIENTO_INVENTARIO : RANGE(fe_movimiento) + INTERVAL 1 mes  -> tabla de mayor crecimiento; consultas y depuración por periodo.
--  F2  ORDEN_COMPRA          : RANGE(fe_orden)       + INTERVAL 1 mes  -> compras por periodo contable.
--      DETALLE_ORDEN_COMPRA  : REFERENCE(fk_doc_orden)                 -> cada línea queda en la partición de su orden (join "partition-wise", sin columna de fecha duplicada).
--  F3  PAGO_VENTA            : HASH(id_comerciante) 4 particiones      -> reparte la escritura de cobros entre tiendas de forma uniforme.
-- Tablas NO fragmentadas (volumen bajo/medio): COMPROBANTE_VENTA, ALERTA_REABASTECIMIENTO, AUDITORIA_PRECIO.

-- 1) Definición de fragmentos
SELECT TABLE_NAME, PARTITIONING_TYPE, SUBPARTITIONING_TYPE, PARTITION_COUNT, INTERVAL FROM USER_PART_TABLES ORDER BY 1;
SELECT TABLE_NAME, PARTITION_NAME, HIGH_VALUE FROM USER_TAB_PARTITIONS WHERE TABLE_NAME IN ('MOVIMIENTO_INVENTARIO','ORDEN_COMPRA') ORDER BY TABLE_NAME, PARTITION_POSITION;
SELECT TABLE_NAME, PARTITION_NAME FROM USER_TAB_PARTITIONS WHERE TABLE_NAME IN ('PAGO_VENTA','DETALLE_ORDEN_COMPRA') ORDER BY TABLE_NAME, PARTITION_POSITION;

-- 2) Distribución de filas por fragmento (estadísticas frescas)
EXEC DBMS_STATS.GATHER_SCHEMA_STATS('MYPE_OWNER');
SELECT TABLE_NAME, PARTITION_NAME, NUM_ROWS FROM USER_TAB_PARTITIONS WHERE NUM_ROWS > 0 ORDER BY TABLE_NAME, PARTITION_POSITION;
-- Conteo explícito por partición HASH (equilibrio):
SELECT 'HASH_P' || (ORA_HASH(ID_COMERCIANTE, 3) + 1) AS FRAGMENTO_APROX, COUNT(*) FROM PAGO_VENTA GROUP BY ORA_HASH(ID_COMERCIANTE, 3) ORDER BY 1;

-- 3) Poda de particiones (partition pruning): el plan debe mostrar PARTITION RANGE SINGLE / ITERATOR, no ALL
EXPLAIN PLAN FOR SELECT * FROM MOVIMIENTO_INVENTARIO WHERE FE_MOVIMIENTO >= TIMESTAMP '2026-10-01 00:00:00' AND FE_MOVIMIENTO < TIMESTAMP '2026-11-01 00:00:00';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, NULL, 'BASIC +PARTITION'));
EXPLAIN PLAN FOR SELECT * FROM PAGO_VENTA WHERE ID_COMERCIANTE = 25;      -- HASH: debe leer 1 sola partición (PARTITION HASH SINGLE)
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, NULL, 'BASIC +PARTITION'));

-- 4) Join fragmento a fragmento (reference partitioning): orden + detalle
EXPLAIN PLAN FOR SELECT O.ID_ORDEN, D.ID_SKU, D.CANTIDAD FROM ORDEN_COMPRA O JOIN DETALLE_ORDEN_COMPRA D ON D.ID_ORDEN = O.ID_ORDEN
 WHERE O.FE_ORDEN >= TIMESTAMP '2026-11-01 00:00:00';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, NULL, 'BASIC +PARTITION'));

-- 5) Consulta de un fragmento concreto
SELECT COUNT(*) FROM MOVIMIENTO_INVENTARIO PARTITION FOR (TIMESTAMP '2026-10-15 00:00:00');

-- 6) Mantenimiento (ejemplos; ejecutar solo en pruebas)
-- Archivar/depurar un mes antiguo sin tocar el resto:
--   ALTER TABLE MOVIMIENTO_INVENTARIO DROP PARTITION FOR (TIMESTAMP '2026-01-15 00:00:00') UPDATE INDEXES;
-- Separar el histórico en dos fragmentos:
--   ALTER TABLE MOVIMIENTO_INVENTARIO SPLIT PARTITION p_mov_inicial AT (TIMESTAMP '2025-07-01 00:00:00') INTO (PARTITION p_mov_2025h1, PARTITION p_mov_2025h2);
-- Verificar índices LOCALES sin invalidar: SELECT INDEX_NAME, STATUS FROM USER_IND_PARTITIONS;
