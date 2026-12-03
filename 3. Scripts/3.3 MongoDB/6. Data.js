// MypeInventario | MongoDB | Paso 6: datos sintéticos — 100 por participante x 5 = 500 por colección (AJUSTAR N si cambia el grupo)
// Los _id los genera MongoDB; las referencias entre colecciones se construyen con los ObjectId devueltos por insertMany.
use('mypeinventario');
const N = 500, TIENDAS_CON_CATALOGO = 100;
const cats = ['Ropa','Calzado','Bazar','Accesorios','Hogar'], tallas = ['S','M','L','XL'], colores = ['Negro','Blanco','Azul','Rojo'];
const distritos = ['Lima','Comas','San Juan de Lurigancho','Villa El Salvador','Ate'];

// 1) Perfiles (500 tiendas). id_comerciante_pg = id en PostgreSQL
const perfiles = [];
for (let g = 1; g <= N; g++) perfiles.push({
  id_comerciante_pg: NumberInt(g), nombre_negocio: 'Tienda Demo ' + g, plan: ['PRUEBA','BASICO','ESTANDAR','PRO'][g % 4], meta_mensual: 3000 + (g % 10) * 500,
  notificaciones: { canales: g % 2 ? ['PUSH','WHATSAPP'] : ['PUSH','EMAIL'], hora_resumen: '08:00' },
  horario_atencion: [ { dia:'LUN-SAB', desde:'09:00', hasta:'20:00' } ],
  sucursales: [ { nombre:'Principal', distrito: distritos[g % 5], direccion:'Av. Demo ' + g } ] });
const pid = db.perfil_comerciante.insertMany(perfiles).insertedIds;           // { '0': ObjectId(...), ... }

// 2) Catálogo (500 productos; 5 por tienda en las primeras 100 tiendas) referenciando perfil_id
const prods = [];
for (let g = 1; g <= N; g++) prods.push({
  perfil_id: pid[(g - 1) % TIENDAS_CON_CATALOGO], id_producto_pg: NumberInt(g), nombre: 'Producto Demo ' + g, categoria: cats[g % 5], marca: 'Marca ' + (g % 10),
  estado: 'ACTIVO', etiquetas: ['demo', cats[g % 5].toLowerCase(), colores[g % 4].toLowerCase()],
  atributos: { material: g % 2 ? 'algodón' : 'poliéster', temporada: g % 3 ? 'verano' : 'invierno' },
  proveedor: { id_proveedor_pg: NumberInt(g), razon_social: 'Proveedor Demo ' + g, telefono: '910' + String(g).padStart(6, '0') },
  variantes: [ { sku: 'SKU-' + String(g).padStart(4, '0'), codigo_barras: '775' + String(g).padStart(10, '0'), talla: tallas[g % 4], color: colores[g % 4],
                 precio_venta: 15 + (g % 30), stock_actual: NumberInt(g % 12), stock_minimo: NumberInt(5) } ],
  fe_creacion: new Date() });
const prid = db.catalogo_producto.insertMany(prods).insertedIds;

// 3) Promociones (500) referenciando perfil_id y productos[] (ObjectId de catalogo_producto de la MISMA tienda)
const promos = [];
for (let g = 1; g <= N; g++) {
  const ini = new Date(Date.now() - (g % 20) * 86400000), fin = new Date(Date.now() + ((g % 30) + 1) * 86400000);
  promos.push({ perfil_id: pid[(g - 1) % TIENDAS_CON_CATALOGO], productos: [ prid[g - 1], prid[(g + 99) % N] ],
    nombre: 'Promo ' + g, tipo: ['PORCENTAJE','MONTO','2X1'][g % 3], valor: 5 + (g % 15), vigencia: { desde: ini, hasta: fin },
    canales: g % 2 ? ['TIENDA','WHATSAPP'] : ['ECOMMERCE'], estado: g % 10 === 0 ? 'PAUSADA' : 'ACTIVA', expira_en: fin });
}
db.promocion.insertMany(promos);
print('perfil_comerciante:', db.perfil_comerciante.countDocuments(), ' catalogo_producto:', db.catalogo_producto.countDocuments(), ' promocion:', db.promocion.countDocuments());
