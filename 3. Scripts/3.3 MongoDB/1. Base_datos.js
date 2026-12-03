// MypeInventario | MongoDB 7 | Paso 1: base y colecciones con validación $jsonSchema (mongosh)
// Dominio COMPLEMENTARIO a PostgreSQL/Oracle/Cassandra: documentos flexibles (catálogo con variantes embebidas, perfil de negocio, promociones).
// IDENTIFICADORES: el _id de cada documento lo GENERA MongoDB (ObjectId); no se asigna a mano.
//   - Referencia entre colecciones = ObjectId (perfil_id, productos[]).
//   - Referencia a otro motor = id entero de PostgreSQL con sufijo _pg (id_comerciante_pg, id_producto_pg); es un dato, no la clave del documento.
// DOCUMENTOS EMBEBIDOS (viven dentro del documento padre, sin colección propia):
//   catalogo_producto : proveedor {1:1}, variantes[] {1:N}, atributos {1:1}
//   perfil_comerciante: notificaciones {1:1}, horario_atencion[] {1:N}, sucursales[] {1:N}
//   promocion         : vigencia {1:1}
use('mypeinventario');
db.createCollection('catalogo_producto', { validator: { $jsonSchema: {
  bsonType:'object', required:['perfil_id','id_producto_pg','nombre','categoria','estado','variantes'],
  properties:{
    perfil_id:{bsonType:'objectId', description:'REFERENCIA a perfil_comerciante._id'},
    id_producto_pg:{bsonType:'int', description:'id del producto en PostgreSQL (referencia lógica entre motores)'},
    nombre:{bsonType:'string'}, categoria:{bsonType:'string'}, marca:{bsonType:'string'},
    estado:{enum:['ACTIVO','INACTIVO']}, etiquetas:{bsonType:'array', items:{bsonType:'string'}},
    atributos:{bsonType:'object', description:'EMBEBIDO 1:1, esquema libre (material, género, temporada...)'},
    proveedor:{bsonType:'object', required:['razon_social'], description:'EMBEBIDO 1:1',
      properties:{ id_proveedor_pg:{bsonType:'int'}, razon_social:{bsonType:'string'}, telefono:{bsonType:'string'} }},
    variantes:{bsonType:'array', minItems:1, description:'EMBEBIDO 1:N',
      items:{bsonType:'object', required:['sku','precio_venta','stock_actual','stock_minimo'],
        properties:{ sku:{bsonType:'string'}, codigo_barras:{bsonType:'string'}, talla:{bsonType:'string'}, color:{bsonType:'string'},
          precio_venta:{bsonType:['double','int','decimal'], minimum:0}, stock_actual:{bsonType:'int', minimum:0}, stock_minimo:{bsonType:'int', minimum:0} }}},
    fe_creacion:{bsonType:'date'} }}}});
db.createCollection('perfil_comerciante', { validator: { $jsonSchema: {
  bsonType:'object', required:['id_comerciante_pg','nombre_negocio','plan'],
  properties:{
    id_comerciante_pg:{bsonType:'int', description:'id del comerciante en PostgreSQL (referencia lógica entre motores)'},
    nombre_negocio:{bsonType:'string'}, plan:{enum:['PRUEBA','BASICO','ESTANDAR','PRO']}, meta_mensual:{bsonType:['double','int','decimal']},
    notificaciones:{bsonType:'object', description:'EMBEBIDO 1:1', properties:{ canales:{bsonType:'array', items:{enum:['PUSH','WHATSAPP','EMAIL']}}, hora_resumen:{bsonType:'string'} }},
    horario_atencion:{bsonType:'array', description:'EMBEBIDO 1:N', items:{bsonType:'object', required:['dia','desde','hasta']}},
    sucursales:{bsonType:'array', description:'EMBEBIDO 1:N', items:{bsonType:'object', required:['nombre','distrito']}} }}}});
db.createCollection('promocion', { validator: { $jsonSchema: {
  bsonType:'object', required:['perfil_id','nombre','tipo','valor','vigencia','estado','productos'],
  properties:{
    perfil_id:{bsonType:'objectId', description:'REFERENCIA a perfil_comerciante._id'},
    productos:{bsonType:'array', minItems:1, items:{bsonType:'objectId'}, description:'REFERENCIAS a catalogo_producto._id'},
    nombre:{bsonType:'string'}, tipo:{enum:['PORCENTAJE','MONTO','2X1']}, valor:{bsonType:['double','int']},
    vigencia:{bsonType:'object', required:['desde','hasta'], description:'EMBEBIDO 1:1', properties:{ desde:{bsonType:'date'}, hasta:{bsonType:'date'} }},
    canales:{bsonType:'array', items:{enum:['TIENDA','ECOMMERCE','WHATSAPP']}}, estado:{enum:['ACTIVA','PAUSADA','VENCIDA']}, expira_en:{bsonType:'date'} }}}});
print(db.getCollectionNames());
