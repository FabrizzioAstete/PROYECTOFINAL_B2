// MypeInventario | MongoDB | Paso 3: consultas de negocio SOBRE EL ESQUEMA LÓGICO (referencias por ObjectId + documentos embebidos)
// Ejecutar después de 6. Data.js. Cada consulta indica qué relación del diagrama usa.
use('mypeinventario');

// M1 ¿Qué variantes de la "Tienda Demo 1" están por agotarse y cuánto falta para el mínimo?
//    Usa: REFERENCIA perfil_comerciante._id <- catalogo_producto.perfil_id  +  EMBEBIDO variantes[]
db.perfil_comerciante.aggregate([
 { $match: { id_comerciante_pg: 1 } },
 { $lookup: { from:'catalogo_producto', localField:'_id', foreignField:'perfil_id', as:'prod' } }, { $unwind:'$prod' },
 { $match: { 'prod.estado':'ACTIVO' } }, { $unwind:'$prod.variantes' },
 { $match: { $expr: { $lte:['$prod.variantes.stock_actual','$prod.variantes.stock_minimo'] } } },
 { $project: { _id:0, tienda:'$nombre_negocio', producto:'$prod.nombre', sku:'$prod.variantes.sku', stock:'$prod.variantes.stock_actual',
               faltante:{ $subtract:['$prod.variantes.stock_minimo','$prod.variantes.stock_actual'] } } } ]);

// M2 ¿Qué categorías concentran más capital inmovilizado (precio de venta x stock)?   Usa: EMBEBIDO variantes[]
db.catalogo_producto.aggregate([ { $match:{ estado:'ACTIVO' } }, { $unwind:'$variantes' },
 { $group: { _id:'$categoria', valor_inventario:{ $sum:{ $multiply:['$variantes.precio_venta','$variantes.stock_actual'] } }, unidades:{ $sum:'$variantes.stock_actual' } } },
 { $sort: { valor_inventario:-1 } } ]);

// M3 ¿Qué promociones vigentes tiene la "Tienda Demo 1" en WhatsApp y qué productos incluyen?
//    Usa: REFERENCIA promocion.perfil_id -> perfil_comerciante, REFERENCIAS promocion.productos[] -> catalogo_producto, EMBEBIDO vigencia
db.perfil_comerciante.aggregate([
 { $match: { id_comerciante_pg: 1 } },
 { $lookup: { from:'promocion', localField:'_id', foreignField:'perfil_id', as:'promo' } }, { $unwind:'$promo' },
 { $match: { 'promo.estado':'ACTIVA', 'promo.canales':'WHATSAPP', 'promo.vigencia.desde':{ $lte:new Date() }, 'promo.vigencia.hasta':{ $gte:new Date() } } },
 { $lookup: { from:'catalogo_producto', localField:'promo.productos', foreignField:'_id', as:'items' } },
 { $project: { _id:0, tienda:'$nombre_negocio', promocion:'$promo.nombre', tipo:'$promo.tipo', valor:'$promo.valor', productos:'$items.nombre' } } ]);

// M4 ¿Qué productos en promoción ACTIVA están en riesgo de quedarse sin stock?   Usa: REFERENCIAS productos[] + EMBEBIDO variantes[]
db.promocion.aggregate([ { $match:{ estado:'ACTIVA' } }, { $unwind:'$productos' },
 { $lookup: { from:'catalogo_producto', localField:'productos', foreignField:'_id', as:'prod' } }, { $unwind:'$prod' }, { $unwind:'$prod.variantes' },
 { $match: { $expr:{ $lte:['$prod.variantes.stock_actual','$prod.variantes.stock_minimo'] } } },
 { $project: { _id:0, promocion:'$nombre', producto:'$prod.nombre', sku:'$prod.variantes.sku', stock:'$prod.variantes.stock_actual' } }, { $limit:20 } ]);

// M5 ¿Cuántos comerciantes por plan aceptan alertas por WhatsApp y cuál es su meta promedio?   Usa: EMBEBIDO notificaciones.canales
db.perfil_comerciante.aggregate([ { $match:{ 'notificaciones.canales':'WHATSAPP' } },
 { $group:{ _id:'$plan', comerciantes:{ $sum:1 }, meta_promedio:{ $avg:'$meta_mensual' } } }, { $sort:{ comerciantes:-1 } } ]);

// M6 Búsqueda libre en el catálogo (usa el índice de texto): productos de "polo negro" ordenados por relevancia
db.catalogo_producto.find({ $text:{ $search:'negro algodón' }, estado:'ACTIVO' }, { _id:0, nombre:1, categoria:1, score:{ $meta:'textScore' } }).sort({ score:{ $meta:'textScore' } }).limit(10);

// Evidencia de índices: añadir .explain('executionStats') a find() de M6 y comprobar IXSCAN / TEXT en winningPlan.
