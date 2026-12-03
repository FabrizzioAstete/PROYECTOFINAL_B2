#!/bin/bash
# Habilita autenticación y autorización antes de arrancar Cassandra (necesario para los usuarios/roles).
sed -i 's/^authenticator:.*/authenticator: PasswordAuthenticator/' /etc/cassandra/cassandra.yaml
sed -i 's/^authorizer:.*/authorizer: CassandraAuthorizer/' /etc/cassandra/cassandra.yaml
exec docker-entrypoint.sh cassandra -f
