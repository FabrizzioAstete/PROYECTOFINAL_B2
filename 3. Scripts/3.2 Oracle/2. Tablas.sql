-- MypeInventario | Oracle 19c/21c | Paso 2: tablas (dominio ABASTECIMIENTO, FACTURACIÓN/PAGOS, KARDEX, ALERTAS, AUDITORÍA)
-- Complementa a PostgreSQL (catálogo y ventas): NO repite sus tablas.
-- Relaciones DENTRO de Oracle (FK físicas): DETALLE_ORDEN_COMPRA->ORDEN_COMPRA, PAGO_VENTA->COMPROBANTE_VENTA,
--   MOVIMIENTO_INVENTARIO->ORDEN_COMPRA/COMPROBANTE_VENTA, ALERTA_REABASTECIMIENTO->ORDEN_COMPRA, AUDITORIA_PRECIO->ORDEN_COMPRA.
-- Columnas 'ref. lógica' apuntan a ids de PostgreSQL (arquitectura distribuida: no hay FK entre motores; la consistencia la garantiza
-- la aplicación / carga ETL). Fragmentación: ORDEN_COMPRA y MOVIMIENTO_INVENTARIO por mes (INTERVAL), DETALLE_ORDEN_COMPRA por referencia,
-- PAGO_VENTA por HASH(id_comerciante). Conectado como MYPE_OWNER.

-- ORDEN_COMPRA: Orden de compra a proveedores (abastecimiento). Fragmentada por mes (INTERVAL).
CREATE TABLE ORDEN_COMPRA (
  id_orden             NUMBER(10) GENERATED ALWAYS AS IDENTITY NOT NULL,
  id_comerciante       NUMBER(10) NOT NULL,
  id_proveedor         NUMBER(10) NOT NULL,
  fe_orden             TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
  fe_recepcion         TIMESTAMP,
  total                NUMBER(12,2) DEFAULT 0 NOT NULL,
  estado               VARCHAR2(10) DEFAULT 'BORRADOR' NOT NULL,
  CONSTRAINT pk_orden_compra PRIMARY KEY (id_orden),
  CONSTRAINT ck_oc_estado CHECK (estado IN ('BORRADOR','ENVIADA','RECIBIDA','ANULADA')),
  CONSTRAINT ck_oc_total CHECK (total >= 0)
) PARTITION BY RANGE (fe_orden) INTERVAL (NUMTOYMINTERVAL(1,'MONTH'))
(PARTITION p_oc_inicial VALUES LESS THAN (TIMESTAMP '2026-01-01 00:00:00'));

-- DETALLE_ORDEN_COMPRA: Líneas de la orden de compra (partición por referencia: sigue a su orden).
CREATE TABLE DETALLE_ORDEN_COMPRA (
  id_detalle_oc        NUMBER(10) GENERATED ALWAYS AS IDENTITY NOT NULL,
  id_orden             NUMBER(10) NOT NULL,
  id_sku               NUMBER(10) NOT NULL,
  cantidad             NUMBER(10) NOT NULL,
  costo_unitario       NUMBER(10,2) NOT NULL,
  subtotal             NUMBER(12,2) NOT NULL,
  CONSTRAINT pk_detalle_orden_compra PRIMARY KEY (id_detalle_oc),
  CONSTRAINT fk_doc_orden FOREIGN KEY (id_orden) REFERENCES ORDEN_COMPRA (id_orden),
  CONSTRAINT ck_doc_cant CHECK (cantidad > 0),
  CONSTRAINT ck_doc_costo CHECK (costo_unitario >= 0)
) PARTITION BY REFERENCE (fk_doc_orden);

-- COMPROBANTE_VENTA: Comprobante de pago electrónico emitido por cada venta (boleta, factura o nota de venta).
CREATE TABLE COMPROBANTE_VENTA (
  id_comprobante       NUMBER(10) GENERATED ALWAYS AS IDENTITY NOT NULL,
  id_venta             NUMBER(10) NOT NULL,
  id_comerciante       NUMBER(10) NOT NULL,
  tipo_comprobante     VARCHAR2(12) DEFAULT 'BOLETA' NOT NULL,
  serie                VARCHAR2(4) NOT NULL,
  numero               NUMBER(10) NOT NULL,
  tipo_doc_cliente     VARCHAR2(8) DEFAULT 'SIN_DOC' NOT NULL,
  nro_doc_cliente      VARCHAR2(11),
  subtotal             NUMBER(12,2) NOT NULL,
  igv                  NUMBER(12,2) NOT NULL,
  total                NUMBER(12,2) NOT NULL,
  fe_emision           TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
  estado               VARCHAR2(10) DEFAULT 'EMITIDO' NOT NULL,
  CONSTRAINT pk_comprobante_venta PRIMARY KEY (id_comprobante),
  CONSTRAINT uk_comprobante_id_venta UNIQUE (id_venta),
  CONSTRAINT uk_comp_serie_num UNIQUE (serie, numero),
  CONSTRAINT ck_comp_tipo CHECK (tipo_comprobante IN ('BOLETA','FACTURA','NOTA_VENTA')),
  CONSTRAINT ck_comp_doc CHECK (tipo_doc_cliente IN ('DNI','RUC','SIN_DOC')),
  CONSTRAINT ck_comp_estado CHECK (estado IN ('EMITIDO','ANULADO')),
  CONSTRAINT ck_comp_total CHECK (total >= 0)
);

-- PAGO_VENTA: Cobros que cancelan un comprobante (conciliación financiera). Fragmentada por HASH(id_comerciante).
CREATE TABLE PAGO_VENTA (
  id_pago              NUMBER(10) GENERATED ALWAYS AS IDENTITY NOT NULL,
  id_comprobante       NUMBER(10) NOT NULL,
  id_comerciante       NUMBER(10) NOT NULL,
  metodo_pago          VARCHAR2(15) NOT NULL,
  monto                NUMBER(12,2) NOT NULL,
  nro_operacion        VARCHAR2(30),
  fe_pago              TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
  estado               VARCHAR2(12) DEFAULT 'CONFIRMADO' NOT NULL,
  CONSTRAINT pk_pago_venta PRIMARY KEY (id_pago),
  CONSTRAINT fk_pago_venta_comprobant FOREIGN KEY (id_comprobante) REFERENCES COMPROBANTE_VENTA (id_comprobante),
  CONSTRAINT ck_pago_estado CHECK (estado IN ('CONFIRMADO','PENDIENTE','RECHAZADO')),
  CONSTRAINT ck_pago_monto CHECK (monto >= 0)
) PARTITION BY HASH (id_comerciante) PARTITIONS 4;

-- MOVIMIENTO_INVENTARIO: Kardex de entradas/salidas/ajustes. Fragmentada por mes (INTERVAL).
CREATE TABLE MOVIMIENTO_INVENTARIO (
  id_movimiento        NUMBER(10) GENERATED ALWAYS AS IDENTITY NOT NULL,
  id_sku               NUMBER(10) NOT NULL,
  id_orden             NUMBER(10),
  id_comprobante       NUMBER(10),
  tipo_movimiento      VARCHAR2(10) NOT NULL,
  motivo               VARCHAR2(15) NOT NULL,
  cantidad             NUMBER(10) NOT NULL,
  fe_movimiento        TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
  observacion          VARCHAR2(200),
  CONSTRAINT pk_movimiento_inventario PRIMARY KEY (id_movimiento),
  CONSTRAINT fk_movimiento_orden FOREIGN KEY (id_orden) REFERENCES ORDEN_COMPRA (id_orden),
  CONSTRAINT fk_movimiento_comprobant FOREIGN KEY (id_comprobante) REFERENCES COMPROBANTE_VENTA (id_comprobante),
  CONSTRAINT ck_mov_tipo CHECK (tipo_movimiento IN ('ENTRADA','SALIDA','AJUSTE')),
  CONSTRAINT ck_mov_motivo CHECK (motivo IN ('COMPRA','VENTA','DEVOLUCION','MERMA','AJUSTE')),
  CONSTRAINT ck_mov_cantidad CHECK (cantidad > 0)
) PARTITION BY RANGE (fe_movimiento) INTERVAL (NUMTOYMINTERVAL(1,'MONTH'))
(PARTITION p_mov_inicial VALUES LESS THAN (TIMESTAMP '2026-01-01 00:00:00'));

-- ALERTA_REABASTECIMIENTO: Alertas de stock bajo; pueden originar una orden de compra.
CREATE TABLE ALERTA_REABASTECIMIENTO (
  id_alerta            NUMBER(10) GENERATED ALWAYS AS IDENTITY NOT NULL,
  id_sku               NUMBER(10) NOT NULL,
  id_comerciante       NUMBER(10) NOT NULL,
  id_orden_generada    NUMBER(10),
  fe_generacion        TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
  stock_al_generar     NUMBER(10) NOT NULL,
  stock_minimo         NUMBER(10) NOT NULL,
  canal_notificacion   VARCHAR2(10) DEFAULT 'PUSH' NOT NULL,
  estado               VARCHAR2(10) DEFAULT 'PENDIENTE' NOT NULL,
  fe_atencion          TIMESTAMP,
  CONSTRAINT pk_alerta_reabastecimiento PRIMARY KEY (id_alerta),
  CONSTRAINT fk_alerta_rea_orden_gene FOREIGN KEY (id_orden_generada) REFERENCES ORDEN_COMPRA (id_orden),
  CONSTRAINT ck_alerta_canal CHECK (canal_notificacion IN ('PUSH','WHATSAPP','EMAIL')),
  CONSTRAINT ck_alerta_estado CHECK (estado IN ('PENDIENTE','ENVIADA','ATENDIDA'))
);

-- AUDITORIA_PRECIO: Historial de cambios de precio; registra la orden de compra que motivó el cambio de costo.
CREATE TABLE AUDITORIA_PRECIO (
  id_auditoria         NUMBER(10) GENERATED ALWAYS AS IDENTITY NOT NULL,
  id_sku               NUMBER(10) NOT NULL,
  id_orden_origen      NUMBER(10),
  precio_anterior      NUMBER(10,2) NOT NULL,
  precio_nuevo         NUMBER(10,2) NOT NULL,
  usuario_bd           VARCHAR2(30) DEFAULT USER NOT NULL,
  fe_cambio            TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
  motivo               VARCHAR2(100),
  CONSTRAINT pk_auditoria_precio PRIMARY KEY (id_auditoria),
  CONSTRAINT fk_auditoria__orden_orig FOREIGN KEY (id_orden_origen) REFERENCES ORDEN_COMPRA (id_orden),
  CONSTRAINT ck_aud_precios CHECK (precio_anterior >= 0 AND precio_nuevo >= 0)
);
