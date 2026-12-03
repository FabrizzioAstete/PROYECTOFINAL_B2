@echo off
REM Levanta el clúster, crea keyspace/tablas/índices, carga datos y crea usuarios. Ejecutar en la carpeta de este archivo.
docker compose up -d
echo Esperando a que los 3 nodos esten UN (Up/Normal)... 
:espera
docker exec cass1 nodetool status | find /c "UN" > %TEMP%\un.txt
set /p UN=<%TEMP%\un.txt
if not "%UN%"=="3" (timeout /t 20 >nul & goto espera)
for %%f in ("1. Base_datos.cql" "2. Tablas.cql" "3. Indices.cql" "6. Data.cql" "5. Usuario.cql") do (
  docker cp "..\..\%%~f" cass1:/tmp/script.cql
  docker exec cass1 cqlsh -u cassandra -p cassandra -f /tmp/script.cql
)
docker exec cass1 nodetool status
