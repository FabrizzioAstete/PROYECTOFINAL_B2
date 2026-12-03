@echo off
REM 1) nodos de datos y config  2) iniciar sus réplica sets  3) mongos + addShard  4) crear colecciones/índices y fragmentar
docker compose up -d cfg1 shard1 shard2
timeout /t 10 >nul
docker exec cfg1 mongosh --port 27019 --quiet --eval "rs.initiate({_id:'rsCfg',configsvr:true,members:[{_id:0,host:'cfg1:27019'}]})"
docker exec shard1 mongosh --port 27018 --quiet --eval "rs.initiate({_id:'rsShard1',members:[{_id:0,host:'shard1:27018'}]})"
docker exec shard2 mongosh --port 27018 --quiet --eval "rs.initiate({_id:'rsShard2',members:[{_id:0,host:'shard2:27018'}]})"
timeout /t 10 >nul
docker compose up -d mongos
timeout /t 8 >nul
docker exec mongos mongosh --quiet --eval "sh.addShard('rsShard1/shard1:27018'); sh.addShard('rsShard2/shard2:27018')"
REM Cargar esquema, índices, fragmentar y cargar datos a través de mongos (el orden importa):
docker cp "..\..\1. Base_datos.js" mongos:/tmp/1.js
docker cp "..\..\2. Indices.js" mongos:/tmp/2.js
docker cp "1. Fragmentacion.js" mongos:/tmp/3.js
docker cp "..\..\6. Data.js" mongos:/tmp/4.js
docker cp "2. Verificar_fragmentacion.js" mongos:/tmp/5.js
for %%f in (1 2 3 4 5) do docker exec mongos mongosh --quiet --file /tmp/%%f.js
