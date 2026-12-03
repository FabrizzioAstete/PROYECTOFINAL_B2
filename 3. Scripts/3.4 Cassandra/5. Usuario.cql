-- MypeInventario | Cassandra 4.1 | Paso 5: administración de usuarios y roles (RBAC)
-- REQUISITO: autenticación y autorización habilitadas en cassandra.yaml (el docker-compose de Replicacion/Scripts lo hace con cassandra-auth.sh):
--     authenticator: PasswordAuthenticator      authorizer: CassandraAuthorizer
-- Primer ingreso con el superusuario por defecto:   cqlsh -u cassandra -p cassandra
-- 1) Replicar la información de seguridad en los 3 nodos (por defecto system_auth tiene RF=1; si cae un nodo nadie podría autenticarse)
ALTER KEYSPACE system_auth WITH replication = {'class':'NetworkTopologyStrategy','datacenter1':3};
--    luego, en cada nodo:  nodetool repair system_auth
-- 2) Roles de grupo (sin login) con mínimo privilegio
CREATE ROLE IF NOT EXISTS rol_operador WITH LOGIN = false;
CREATE ROLE IF NOT EXISTS rol_analista WITH LOGIN = false;
CREATE ROLE IF NOT EXISTS rol_soporte  WITH LOGIN = false;
GRANT SELECT ON KEYSPACE mypeinventario TO rol_operador;
GRANT MODIFY ON KEYSPACE mypeinventario TO rol_operador;
GRANT SELECT ON KEYSPACE mypeinventario TO rol_analista;
GRANT SELECT ON TABLE mypeinventario.alertas_por_comerciante_estado TO rol_soporte;
GRANT MODIFY ON TABLE mypeinventario.alertas_por_comerciante_estado TO rol_soporte;
GRANT SELECT ON TABLE mypeinventario.sync_eventos_por_dispositivo TO rol_soporte;
-- 3) Cuentas de usuario (LOGIN = true) — cambiar las contraseñas de ejemplo
CREATE ROLE IF NOT EXISTS usr_operador WITH PASSWORD = 'Cambiar_Operador#2026' AND LOGIN = true;
CREATE ROLE IF NOT EXISTS usr_analista WITH PASSWORD = 'Cambiar_Analista#2026' AND LOGIN = true;
CREATE ROLE IF NOT EXISTS usr_soporte  WITH PASSWORD = 'Cambiar_Soporte#2026'  AND LOGIN = true;
CREATE ROLE IF NOT EXISTS usr_backup   WITH PASSWORD = 'Cambiar_Backup#2026'   AND LOGIN = true;
GRANT rol_operador TO usr_operador;
GRANT rol_analista TO usr_analista;
GRANT rol_soporte  TO usr_soporte;
GRANT SELECT ON KEYSPACE mypeinventario TO usr_backup;      -- los snapshots se ejecutan en el SO con nodetool (no requieren permiso CQL)
-- 4) Seguridad del superusuario: sustituir la clave por defecto y quitar el superusuario de uso diario
ALTER ROLE cassandra WITH PASSWORD = 'Cambiar_SuperUser#2026';
-- 5) VERIFICACIÓN (capturar)
LIST ROLES;
LIST ALL PERMISSIONS OF rol_operador;
LIST ALL PERMISSIONS OF rol_analista;
LIST ALL PERMISSIONS OF rol_soporte;
-- 6) PRUEBA DE PERMISOS (en otra sesión con cada usuario)
--    cqlsh -u usr_analista -p "Cambiar_Analista#2026"  ->  SELECT * FROM mypeinventario.kardex_por_sku LIMIT 1;   (OK)
--                                                      ->  DELETE FROM mypeinventario.kardex_por_sku WHERE id_comerciante=1 AND id_sku=1;   (Unauthorized: User usr_analista has no MODIFY permission)
--    cqlsh -u usr_soporte  -p "Cambiar_Soporte#2026"   ->  SELECT * FROM mypeinventario.kardex_por_sku LIMIT 1;   (Unauthorized: no SELECT en esa tabla)
