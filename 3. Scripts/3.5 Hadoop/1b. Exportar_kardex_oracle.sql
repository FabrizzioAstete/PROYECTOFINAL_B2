-- MypeInventario | Hadoop | Paso 1b: exportar el kardex desde Oracle (SQL*Plus, conectado como MYPE_OWNER)
-- Uso:  sqlplus MYPE_OWNER/<clave>@<pdb> @"1b. Exportar_kardex_oracle.sql"   -> genera kardex.csv
SET MARKUP CSV ON QUOTE OFF
SET FEEDBACK OFF
SET TERMOUT OFF
SPOOL kardex.csv
SELECT ID_MOVIMIENTO, ID_SKU, TIPO_MOVIMIENTO, CANTIDAD, TO_CHAR(FE_MOVIMIENTO,'YYYY-MM-DD') AS FE_MOVIMIENTO FROM MOVIMIENTO_INVENTARIO ORDER BY FE_MOVIMIENTO;
SPOOL OFF
EXIT
