#!/usr/bin/env bash
set -e
docker compose up -d; sleep 8
docker cp "1. Iniciar_replica.js" mongo1:/tmp/iniciar.js
docker exec mongo1 mongosh --quiet --file /tmp/iniciar.js
