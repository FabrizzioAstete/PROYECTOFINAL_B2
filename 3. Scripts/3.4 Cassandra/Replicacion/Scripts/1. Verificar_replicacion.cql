-- Evidencias de replicación ASÍNCRONA en Cassandra (cqlsh -u cassandra -p "Cambiar_SuperUser#2026" en cass1). Capturar cada salida.
-- 0) Topología (terminal):  docker exec cass1 nodetool status   -> 3 nodos UN en datacenter1
-- 1) Estrategia de replicación: NetworkTopologyStrategy, datacenter1: 3 (cada fila vive en 3 nodos)
DESCRIBE KEYSPACE mypeinventario;
-- 2) Escritura con CONSISTENCY ONE: se confirma cuando UNA réplica la guarda; las otras 2 se actualizan de forma asíncrona
CONSISTENCY ONE;
INSERT INTO mypeinventario.alertas_por_comerciante_estado (id_comerciante,estado,fe_generacion,id_alerta,id_sku,stock_actual,stock_minimo,canal_notificacion)
VALUES (999,'PENDIENTE',toTimestamp(now()),now(),1,2,5,'PUSH');
-- 3) Réplicas que almacenan esa partición (terminal):  docker exec cass1 nodetool getendpoints mypeinventario alertas_por_comerciante_estado '999:PENDIENTE'
-- 4) Lectura con QUORUM (2 de 3 réplicas): sigue funcionando con un nodo caído
CONSISTENCY QUORUM;
SELECT id_comerciante, estado, fe_generacion, id_sku FROM mypeinventario.alertas_por_comerciante_estado WHERE id_comerciante=999 AND estado='PENDIENTE';
-- 5) Prueba de asincronía y recuperación: ejecutar "2. Prueba_asincronia.sh" (detiene cass3, escribe, levanta cass3, lee y repara)
