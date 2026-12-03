@echo off
REM Requiere Docker Desktop. Ejecutar dentro de la carpeta de este archivo.
docker compose up -d
timeout /t 8 >nul
docker cp "1. Iniciar_replica.js" mongo1:/tmp/iniciar.js
docker exec mongo1 mongosh --quiet --file /tmp/iniciar.js
