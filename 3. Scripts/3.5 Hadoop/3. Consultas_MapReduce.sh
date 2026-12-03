#!/bin/bash
# MypeInventario | Hadoop | Paso 3: trabajos MapReduce (Hadoop Streaming con awk)
#  BD-1: ventas totales por canal y mes      BD-2: unidades vendidas por SKU (rotación)
set -e
BASE=/mypeinventario
cd "$(dirname "$0")"
docker exec namenode mkdir -p /tmp/mr
docker cp mapreduce/. namenode:/tmp/mr/
JAR='$(find $HADOOP_HOME/share/hadoop/tools/lib -name "hadoop-streaming-*.jar" | head -1)'

run_job () {   # $1 = nombre, $2 = mapper awk, $3 = separador de columnas del mapper
  docker exec namenode bash -c "
    hdfs dfs -rm -r -f -skipTrash $BASE/resultados/$1 >/dev/null 2>&1
    hadoop jar $JAR \
      -D mapreduce.job.name=mype_$1 \
      -files /tmp/mr/$2,/tmp/mr/reduce_suma.awk \
      -mapper 'awk -F, -f $2' -reducer 'awk -f reduce_suma.awk' \
      -input '$BASE/raw/ventas/*/*/ventas.csv' -output $BASE/resultados/$1"
  echo "== Resultado $1 =="
  docker exec namenode bash -c "hdfs dfs -cat $BASE/resultados/$1/part-* | sort | head -30"
}
run_job ventas_canal_mes map_canal_mes.awk
run_job rotacion_sku     map_rotacion_sku.awk
echo "== Top 10 SKU más vendidos =="
docker exec namenode bash -c "hdfs dfs -cat $BASE/resultados/rotacion_sku/part-* | sort -t\$'\t' -k2 -nr | head -10"
