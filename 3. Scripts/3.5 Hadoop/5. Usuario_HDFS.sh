#!/bin/bash
# MypeInventario | Hadoop | Paso 5: usuarios y permisos en HDFS (dfs.permissions.enabled=true, autenticación simple)
#  operador : propietario del área raw y de resultados (lectura/escritura)
#  analista : solo lectura sobre resultados; sin acceso a raw
set -e
BASE=/mypeinventario
H="docker exec namenode hdfs dfs"
$H -mkdir -p /user/operador /user/analista
$H -chown -R operador:mype $BASE /user/operador
$H -chown analista:mype /user/analista
$H -chmod 750 $BASE/raw          # dueño rwx, grupo r-x, otros ---
$H -chmod 755 $BASE/resultados   # otros pueden leer resultados
$H -ls -d $BASE $BASE/raw $BASE/resultados
echo "== analista lee resultados (permitido) =="
docker exec -e HADOOP_USER_NAME=analista namenode hdfs dfs -ls $BASE/resultados
echo "== analista lee raw (DENEGADO) =="
docker exec -e HADOOP_USER_NAME=analista namenode hdfs dfs -cat $BASE/raw/ventas/*/*/ventas.csv || true
echo "== analista intenta borrar resultados (DENEGADO) =="
docker exec -e HADOOP_USER_NAME=analista namenode hdfs dfs -rm -r $BASE/resultados/ventas_canal_mes || true
echo "== operador escribe en raw (permitido) =="
docker exec -e HADOOP_USER_NAME=operador namenode hdfs dfs -touchz $BASE/raw/prueba_operador && echo OK
