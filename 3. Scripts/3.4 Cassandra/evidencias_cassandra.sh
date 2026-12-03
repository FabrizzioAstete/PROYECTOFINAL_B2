#!/usr/bin/env bash
# EVIDENCIAS Cassandra (clúster levantado con Replicacion/Scripts/iniciar_cassandra.*). Salidas en salidas/cass_*.txt
Q="-u cassandra -p Cambiar_SuperUser#2026"; mkdir -p salidas
docker exec cass1 nodetool status                                         | tee salidas/cass_E01_nodetool_status.txt
docker exec cass1 cqlsh $Q -e "DESCRIBE KEYSPACE mypeinventario"          | tee salidas/cass_E02_keyspace_tablas.txt
for f in "../3. Scripts/3.4 Cassandra/4. Consultas_Negocio.cql"; do docker cp "$f" cass1:/tmp/q.cql; done
docker exec cass1 cqlsh $Q -f /tmp/q.cql                                  | tee salidas/cass_E03_consultas_negocio.txt
docker exec cass1 cqlsh $Q -e "LIST ROLES; LIST ALL PERMISSIONS OF rol_operador; LIST ALL PERMISSIONS OF rol_analista; LIST ALL PERMISSIONS OF rol_soporte;" | tee salidas/cass_E04_usuarios.txt
echo "--- usr_analista intenta borrar (debe fallar con Unauthorized)" | tee salidas/cass_E05_permiso_denegado.txt
docker exec cass1 cqlsh -u usr_analista -p 'Cambiar_Analista#2026' -e "DELETE FROM mypeinventario.kardex_por_sku WHERE id_comerciante=1 AND id_sku=1;" 2>&1 | tee -a salidas/cass_E05_permiso_denegado.txt
docker exec cass1 nodetool getendpoints mypeinventario kardex_por_sku '1:1' | tee salidas/cass_E06_getendpoints.txt
docker exec cass1 nodetool describering mypeinventario | head -30        | tee salidas/cass_E07_describering.txt
docker exec cass1 nodetool tablestats mypeinventario.kardex_por_sku       | tee salidas/cass_E08_tablestats.txt
echo "Para replicación: ejecutar 'Replicacion/Scripts/2. Prueba_asincronia.sh' y guardar su salida como salidas/cass_E09_asincronia.txt"
