// EVIDENCIAS MongoDB. Ejecutar con mongosh (replica set o mongos) DESPUÉS de 1, 2 y 6:  mongosh --file evidencias_mongodb.js > salidas/mongo_E01_indices.txt
use('mypeinventario');
print('=== CONTEOS ==='); printjson({ perfil:db.perfil_comerciante.countDocuments(), catalogo:db.catalogo_producto.countDocuments(), promocion:db.promocion.countDocuments() });
print('=== EJEMPLO DE DOCUMENTO (se ve _id generado por MongoDB y documentos embebidos) ==='); printjson(db.catalogo_producto.findOne());
print('=== ÍNDICES ==='); printjson(db.catalogo_producto.getIndexes().map(i => i.name)); printjson(db.promocion.getIndexes().map(i => ({ name:i.name, ttl:i.expireAfterSeconds }))); printjson(db.perfil_comerciante.getIndexes().map(i => i.name));
function cmp(titulo, col, filtro, hint, proj) {
  const sin = db[col].find(filtro, proj).hint({ $natural:1 }).explain('executionStats').executionStats;
  const con = db[col].find(filtro, proj).hint(hint).explain('executionStats').executionStats;
  print('--- ' + titulo); printjson({ SIN_INDICE:{ ms:sin.executionTimeMillis, examinados:sin.totalDocsExamined, devueltos:sin.nReturned }, CON_INDICE:{ ms:con.executionTimeMillis, examinados:con.totalKeysExamined + '/' + con.totalDocsExamined, devueltos:con.nReturned } });
}
print('=== ANTES / DESPUÉS DE CADA ÍNDICE ===');
cmp('I2 estado+categoria+precio', 'catalogo_producto', { estado:'ACTIVO', categoria:'Ropa', 'variantes.precio_venta':{ $gte:20, $lte:35 } }, 'ix_catalogo_estado_cat_precio');
cmp('I3 stock bajo parcial', 'catalogo_producto', { estado:'ACTIVO', 'variantes.stock_actual':{ $lte:5 }, categoria:'Calzado' }, 'ix_catalogo_stock_bajo');
cmp('I4 código de barras', 'catalogo_producto', { 'variantes.codigo_barras':'7750000000010' }, 'ix_catalogo_barras');
cmp('I5 promociones vigentes', 'promocion', { estado:'ACTIVA', 'vigencia.hasta':{ $gte:new Date() }, canales:'WHATSAPP' }, 'ix_promo_vigentes_canal');
cmp('I7 segmento de perfiles', 'perfil_comerciante', { plan:'PRO', 'notificaciones.canales':'WHATSAPP' }, 'ix_perfil_segmento');
print('--- I1 texto (usa el índice de texto)'); printjson(db.catalogo_producto.find({ $text:{ $search:'negro algodón' } }).explain('executionStats').queryPlanner.winningPlan.inputStage.stage);
print('--- I6 TTL'); printjson(db.promocion.getIndexes().filter(i => i.expireAfterSeconds !== undefined));
print('=== CONSULTAS DE NEGOCIO: ejecutar 3. Consultas_Negocio.js y capturar cada resultado ===');
