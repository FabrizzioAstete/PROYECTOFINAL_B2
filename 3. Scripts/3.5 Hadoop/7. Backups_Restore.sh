#!/bin/bash
# MypeInventario | Hadoop | Paso 7: respaldo y restauración en HDFS
#  1) Snapshot de HDFS (copia puntual inmutable)   2) Copia fuera del clúster con hdfs dfs -get
set -e
BASE=/mypeinventario
STAMP=$(date +%Y%m%d_%H%M%S)
H="docker exec namenode hdfs"
$H dfsadmin -allowSnapshot $BASE/raw
$H dfs -createSnapshot $BASE/raw snap_$STAMP
$H dfs -ls $BASE/raw/.snapshot
mkdir -p backup_hdfs
docker exec namenode bash -c "rm -rf /tmp/bk && mkdir /tmp/bk && hdfs dfs -get $BASE/raw /tmp/bk/raw && hdfs dfs -get $BASE/resultados /tmp/bk/resultados && tar czf /tmp/bk_$STAMP.tgz -C /tmp/bk ."
docker cp namenode:/tmp/bk_$STAMP.tgz backup_hdfs/
ls -lh backup_hdfs

if [ "$1" = "probar_restore" ]; then
  echo "== Simulación de pérdida y restauración desde snapshot =="
  $H dfs -rm -r -skipTrash $BASE/raw/ventas
  $H dfs -ls $BASE/raw
  $H dfs -cp $BASE/raw/.snapshot/snap_$STAMP/ventas $BASE/raw/ventas
  $H dfs -ls -R $BASE/raw/ventas
fi
