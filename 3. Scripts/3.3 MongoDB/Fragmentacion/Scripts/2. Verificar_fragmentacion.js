// Evidencias de fragmentación (ejecutar contra mongos después de cargar 6. Data.js). Capturar cada salida.
use('mypeinventario');
// 1) Estado del clúster, shards y chunks
sh.status();
// 2) Distribución de documentos por shard (esperado: reparto parecido entre rsShard1 y rsShard2)
db.catalogo_producto.getShardDistribution();
db.promocion.getShardDistribution();
// 3) Consulta dirigida: filtra por la shard key -> el plan muestra SINGLE_SHARD (un solo shard)
const p = db.perfil_comerciante.findOne({ id_comerciante_pg:1 });
db.catalogo_producto.find({ perfil_id:p._id }).explain('executionStats').queryPlanner.winningPlan.stage;
// 4) Consulta sin shard key -> SHARD_MERGE (se consulta a todos los shards: scatter-gather)
db.catalogo_producto.find({ categoria:'Ropa' }).explain('executionStats').queryPlanner.winningPlan.stage;
// 5) Balanceador
sh.getBalancerState();
