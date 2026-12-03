@echo off
cd /d "%~dp0"
docker compose up -d
echo Esperando a que HDFS este listo (60 s)...
timeout /t 60 /nobreak >nul
docker exec namenode hdfs dfsadmin -report
