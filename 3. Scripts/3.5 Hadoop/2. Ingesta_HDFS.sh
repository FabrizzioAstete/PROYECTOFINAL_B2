#!/bin/bash
# MypeInventario | Hadoop | Paso 2: ingesta de los CSV a HDFS (partición lógica por año/mes)
# Requiere ventas.csv (y opcionalmente kardex.csv) en el directorio actual y el clúster levantado.
set -e
BASE=/mypeinventario
docker exec namenode hdfs dfs -mkdir -p $BASE/raw/ventas $BASE/raw/kardex $BASE/resultados

# Se parte ventas.csv por año y mes (columna 3 = fe_venta AAAA-MM-DD) y se carga cada partición
mkdir -p _part && rm -f _part/*
awk -F, 'NR>1{split($3,d,"-"); f="_part/ventas_"d[1]"_"d[2]".csv"; if(!(f in h)){print "id_venta,id_comerciante,fe_venta,canal,id_sku,cantidad,subtotal" > f; h[f]=1} print >> f}' ventas.csv
for f in _part/ventas_*.csv; do
  y=$(echo "$f" | sed -E 's/.*ventas_([0-9]{4})_([0-9]{2}).*/\1/'); m=$(echo "$f" | sed -E 's/.*ventas_([0-9]{4})_([0-9]{2}).*/\2/')
  docker exec namenode hdfs dfs -mkdir -p $BASE/raw/ventas/anio=$y/mes=$m
  docker cp "$f" namenode:/tmp/ventas.csv
  docker exec namenode hdfs dfs -put -f /tmp/ventas.csv $BASE/raw/ventas/anio=$y/mes=$m/ventas.csv
done
if [ -f kardex.csv ]; then
  docker cp kardex.csv namenode:/tmp/kardex.csv
  docker exec namenode hdfs dfs -put -f /tmp/kardex.csv $BASE/raw/kardex/kardex.csv
fi

echo "== Archivos en HDFS =="; docker exec namenode hdfs dfs -ls -R -h $BASE/raw
echo "== Bloques y réplicas =="; docker exec namenode hdfs fsck $BASE/raw -files -blocks -locations
echo "== Registros cargados =="; docker exec namenode bash -c "hdfs dfs -cat $BASE/raw/ventas/*/*/ventas.csv | grep -vc id_venta"
