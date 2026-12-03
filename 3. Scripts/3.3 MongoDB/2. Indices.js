// MypeInventario | MongoDB | Paso 2: índices de RENDIMIENTO con justificación técnica
// Se indexan los CAMPOS que usan las consultas de negocio (texto, categoría, precio, stock, vigencia, plan, canales). El índice sobre _id lo crea MongoDB solo.
// (El índice hashed de perfil_id lo exige el sharding y se crea en Fragmentacion/Scripts/1. Fragmentacion.js.)
use('mypeinventario');

// I1. TEXTO sobre nombre, marca y etiquetas (pesos 10/5/2, español).
// Justificación: el buscador de la PWA recibe palabras libres ("polo negro"); sin índice de texto sería un COLLSCAN con regex. $text ordena por relevancia.
db.catalogo_producto.createIndex({ nombre:'text', marca:'text', etiquetas:'text' }, { name:'ix_catalogo_texto', weights:{ nombre:10, marca:5, etiquetas:2 }, default_language:'spanish' });

// I2. COMPUESTO regla ESR: estado (igualdad) -> categoria (igualdad) -> variantes.precio_venta (rango/orden).
// Justificación: la vista de catálogo filtra por categoría y rango de precio y ordena por precio; el orden de los campos evita el SORT en memoria.
db.catalogo_producto.createIndex({ estado:1, categoria:1, 'variantes.precio_venta':1 }, { name:'ix_catalogo_estado_cat_precio' });

// I3. PARCIAL: stock bajo de productos ACTIVOS por categoría.
// Justificación: el tablero de reposición solo mira variantes con poco stock de productos activos; el filtro parcial descarta inactivos y reduce RAM/escrituras en WiredTiger.
db.catalogo_producto.createIndex({ 'variantes.stock_actual':1, categoria:1 }, { name:'ix_catalogo_stock_bajo', partialFilterExpression:{ estado:'ACTIVO' } });

// I4. MULTIKEY sobre variantes.codigo_barras (arreglo embebido) con filtro de existencia (sparse por parcial).
// Justificación: el escáner de caja busca el producto padre a partir del código de barras de UNA variante embebida.
db.catalogo_producto.createIndex({ 'variantes.codigo_barras':1 }, { name:'ix_catalogo_barras', partialFilterExpression:{ 'variantes.codigo_barras':{ $exists:true } } });

// I5. COMPUESTO: estado + vigencia.hasta + canales (multikey).
// Justificación: "promociones vigentes hoy en el canal X" filtra por estado=ACTIVA, vigencia y canal; es la consulta más frecuente de la PWA.
db.promocion.createIndex({ estado:1, 'vigencia.hasta':1, canales:1 }, { name:'ix_promo_vigentes_canal' });

// I6. TTL sobre expira_en: borra automáticamente promociones 90 días después de vencer (7 776 000 s). Justificación: depuración desatendida, sin job externo.
db.promocion.createIndex({ expira_en:1 }, { name:'ix_promo_ttl', expireAfterSeconds:7776000 });

// I7. COMPUESTO en perfil: plan + notificaciones.canales + meta_mensual DESC.
// Justificación: segmentación de campañas ("comerciantes PRO que aceptan WhatsApp con mayor meta").
db.perfil_comerciante.createIndex({ plan:1, 'notificaciones.canales':1, meta_mensual:-1 }, { name:'ix_perfil_segmento' });

// I8. Sobre sucursales.distrito (arreglo embebido): reporte de cobertura por distrito.
db.perfil_comerciante.createIndex({ 'sucursales.distrito':1 }, { name:'ix_perfil_distrito' });

// Verificación (capturar): db.catalogo_producto.getIndexes(); db.promocion.getIndexes(); y explain('executionStats') de cada consulta (ver 3. Consultas_Negocio.js).
