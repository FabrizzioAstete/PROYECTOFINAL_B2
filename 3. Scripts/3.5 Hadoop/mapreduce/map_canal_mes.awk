# Mapper BD-1: clave = canal_AAAA-MM, valor = subtotal      (columnas: 3=fe_venta 4=canal 7=subtotal)
$1 != "id_venta" { split($3, d, "-"); print $4 "_" d[1] "-" d[2] "\t" $7 }
