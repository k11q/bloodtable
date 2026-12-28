#!/bin/sh
# Everything that must pass before a commit. The PostgreSQL tests need Docker, and are skipped
# without it.
set -eu
cd "$(dirname "$0")"
. tools/env.sh
if docker info >/dev/null 2>&1; then
    # PostgreSQL wants to own its key file.
    server=$(docker run -d --rm -e POSTGRES_PASSWORD=test -p 127.0.0.1::5432 -v "$PWD/app/testdata:/certs:ro" \
        --entrypoint sh postgres:16-alpine -c 'install -o postgres -m 600 /certs/server.key /tmp/server.key &&
        exec docker-entrypoint.sh postgres -c ssl=on -c ssl_cert_file=/certs/server.pem -c ssl_key_file=/tmp/server.key')
    trap 'docker stop "$server" >/dev/null' EXIT
    # The image starts a temporary server first, which listens only on its own socket.
    until docker exec "$server" pg_isready -q -h 127.0.0.1; do sleep 0.2; done
    address=$(docker port "$server" 5432/tcp)
    export BLOODTABLE_TEST_POSTGRES="postgres://postgres:test@$address/postgres?sslmode=disable"
else
    echo "Docker is not running, so the PostgreSQL tests are skipped."
fi
blood check
blood lint
blood test "$@"
