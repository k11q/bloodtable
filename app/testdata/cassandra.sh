# Runs in the container: Cassandra with the user `cassandra` and the password `cassandra`, which it comes with. The same port takes
# connections with TLS and without. Its own settings are for a large cluster.
cat /testdata/server.key /testdata/server.pem > /tmp/server.pem
chmod 644 /tmp/server.pem
tls='{ enabled: true, optional: true, ssl_context_factory: { class_name: org.apache.cassandra.security.PEMBasedSslContextFactory }, keystore: /tmp/server.pem }'
sed -i -e 's/^num_tokens:.*/num_tokens: 1/' -e 's/^materialized_views_enabled:.*/materialized_views_enabled: true/' \
    -e 's/^authenticator:.*/authenticator: PasswordAuthenticator/' -e '/^client_encryption_options:/,/^[a-z]/{/^ /d}' \
    -e "s|^client_encryption_options:.*|client_encryption_options: $tls|" /etc/cassandra/cassandra.yaml
export MAX_HEAP_SIZE=512M HEAP_NEWSIZE=128M
export JVM_EXTRA_OPTS='-Dcassandra.skip_wait_for_gossip_to_settle=0 -Dcassandra.ring_delay_ms=0 -Dcassandra.superuser_setup_delay_ms=0 -XX:MaxDirectMemorySize=256M'
exec docker-entrypoint.sh cassandra -f
