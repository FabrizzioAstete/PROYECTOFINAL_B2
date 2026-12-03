-- MypeInventario | Hadoop | Paso 1: exportar el histórico desde PostgreSQL (ejecutar con psql en la base mypeinventario)
-- Uso:  psql -U postgres -d mypeinventario -f "1. Exportar_datos.sql"   -> genera ventas.csv en el directorio actual
\copy (SELECT v.id_venta, v.id_comerciante, v.fe_venta::date AS fe_venta, v.canal, d.id_sku, d.cantidad, d.subtotal FROM mype.venta_punto v JOIN mype.detalle_venta d ON d.id_venta = v.id_venta WHERE v.estado = 'REGISTRADA' ORDER BY v.fe_venta) TO 'ventas.csv' WITH (FORMAT csv, HEADER true)
