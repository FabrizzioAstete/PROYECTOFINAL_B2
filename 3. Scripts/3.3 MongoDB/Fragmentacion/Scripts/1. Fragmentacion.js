// MypeInventario | MongoDB 7 | FRAGMENTACIÓN (sharding). Ejecutar contra mongos DESPUÉS de crear colecciones e índices y ANTES de cargar los datos.
// CRITERIO
//  catalogo_producto : clave HASHED(perfil_id). Reparte las tiendas de modo uniforme (sin shard caliente); las consultas por tienda
//                      incluyen perfil_id y se dirigen a UN solo shard (targeted query). Es la mayor colección y la más consultada.
//  promocion         : clave por rango compuesta { perfil_id:1, _id:1 }. Agrupa las promociones de una tienda y permite zonas por tienda.
//  perfil_comerciante: NO se fragmenta (1 documento por tienda, volumen bajo; se mantiene en el shard primario y se lee por $lookup).
use('mypeinventario');
sh.enableSharding('mypeinventario');
db.catalogo_producto.createIndex({ perfil_id:'hashed' }, { name:'ix_shardkey_catalogo' });          // índice de la shard key (lo exige el sharding)
sh.shardCollection('mypeinventario.catalogo_producto', { perfil_id:'hashed' }, false, { numInitialChunks:4 });
db.promocion.createIndex({ perfil_id:1, _id:1 }, { name:'ix_shardkey_promocion' });
sh.shardCollection('mypeinventario.promocion', { perfil_id:1, _id:1 });
sh.status();
