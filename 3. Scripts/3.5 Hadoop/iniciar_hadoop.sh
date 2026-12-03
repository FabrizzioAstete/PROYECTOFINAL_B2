#!/bin/bash
# Levanta el clúster y espera a que HDFS salga del modo seguro.
cd "$(dirname "$0")"
docker compose up -d
echo "Esperando HDFS..."
until docker exec namenode hdfs dfsadmin -safemode get 2>/dev/null | grep -q OFF; do sleep 5; done
docker exec namenode hdfs dfsadmin -report | head -25
