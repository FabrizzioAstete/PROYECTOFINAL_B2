#!/usr/bin/env bash
# Demuestra que la replicación es asíncrona y que el nodo caído se pone al día (hinted handoff / repair). Guardar la salida como evidencia.
Q="-u cassandra -p Cambiar_SuperUser#2026"
echo "== 1) Nodos:";                      docker exec cass1 nodetool status
echo "== 2) Se cae cass3";                docker stop cass3; sleep 20; docker exec cass1 nodetool status
echo "== 3) Escritura CL=ONE con cass3 caído (se acepta; la réplica ausente queda pendiente = asíncrono)"
docker exec cass1 cqlsh $Q -e "CONSISTENCY ONE; INSERT INTO mypeinventario.alertas_por_comerciante_estado (id_comerciante,estado,fe_generacion,id_alerta,id_sku,stock_actual,stock_minimo,canal_notificacion) VALUES (777,'PENDIENTE',toTimestamp(now()),now(),7,1,5,'WHATSAPP');"
echo "== 4) Lectura QUORUM con 2 nodos vivos";  docker exec cass1 cqlsh $Q -e "CONSISTENCY QUORUM; SELECT id_comerciante,estado,id_sku FROM mypeinventario.alertas_por_comerciante_estado WHERE id_comerciante=777 AND estado='PENDIENTE';"
echo "== 5) Vuelve cass3";                docker start cass3; sleep 60
echo "== 6) Lectura LOCAL en cass3 (CL=ONE): el dato llega por hinted handoff";  docker exec cass3 cqlsh $Q -e "CONSISTENCY ONE; SELECT id_comerciante,estado,id_sku FROM mypeinventario.alertas_por_comerciante_estado WHERE id_comerciante=777 AND estado='PENDIENTE';"
echo "== 7) Reparación completa (anti-entropía)"; docker exec cass3 nodetool repair mypeinventario
