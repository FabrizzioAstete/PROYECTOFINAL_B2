# Mapper BD-2: clave = id_sku, valor = cantidad             (columnas: 5=id_sku 6=cantidad)
$1 != "id_venta" { print $5 "\t" $6 }
