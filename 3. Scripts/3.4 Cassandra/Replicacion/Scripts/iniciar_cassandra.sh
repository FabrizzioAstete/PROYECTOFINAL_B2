#!/usr/bin/env bash
set -e
docker compose up -d
until [ "$(docker exec cass1 nodetool status 2>/dev/null | grep -c '^UN')" = "3" ]; do echo "esperando 3 nodos UN..."; sleep 20; done
for f in "1. Base_datos.cql" "2. Tablas.cql" "3. Indices.cql" "6. Data.cql" "5. Usuario.cql"; do
  docker cp "../../$f" cass1:/tmp/script.cql
  docker exec cass1 cqlsh -u cassandra -p cassandra -f /tmp/script.cql || docker exec cass1 cqlsh -u cassandra -p 'Cambiar_SuperUser#2026' -f /tmp/script.cql
done
docker exec cass1 nodetool status
