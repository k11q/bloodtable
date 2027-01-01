# Runs in the container: ScyllaDB without a login at 9042, and with TLS at 9142.
printf '%s\n' '' 'native_transport_port_ssl: 9142' 'client_encryption_options:' '    enabled: true' '    certificate: /testdata/server.pem' \
    '    keyfile: /testdata/server.key' >> /etc/scylla/scylla.yaml
exec /docker-entrypoint.py --smp 1 --memory 750M --reserve-memory 0M --overprovisioned 1 --developer-mode 1
