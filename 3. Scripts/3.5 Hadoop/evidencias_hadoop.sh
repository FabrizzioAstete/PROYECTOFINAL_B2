#!/bin/bash
# MypeInventario | Hadoop | Genera las salidas usadas como evidencias E-HD-01 a E-HD-06 (carpeta salidas/)
cd "$(dirname "$0")"; mkdir -p salidas
docker exec namenode hdfs dfsadmin -report                    > salidas/hd_E01_report.txt
docker exec namenode hdfs dfs -ls -R -h /mypeinventario/raw   > salidas/hd_E02_ls.txt
docker exec namenode hdfs fsck /mypeinventario/raw -files -blocks -locations > salidas/hd_E03_fsck.txt
docker exec namenode bash -c 'hdfs dfs -cat /mypeinventario/resultados/ventas_canal_mes/part-* | sort' > salidas/hd_E04_ventas_canal_mes.txt
docker exec namenode bash -c 'hdfs dfs -cat /mypeinventario/resultados/rotacion_sku/part-* | sort -t"	" -k2 -nr | head -20' > salidas/hd_E05_rotacion_sku.txt
bash "5. Usuario_HDFS.sh" > salidas/hd_E06_usuarios.txt 2>&1
