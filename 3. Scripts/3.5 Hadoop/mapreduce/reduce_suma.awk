# Reducer común: suma los valores por clave (la entrada llega ordenada por clave tras el shuffle)
BEGIN { FS = "\t" }
{ if ($1 != k && NR > 1) { printf "%s\t%.2f\n", k, s; s = 0 } k = $1; s += $2 }
END { if (NR > 0) printf "%s\t%.2f\n", k, s }
