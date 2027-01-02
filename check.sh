#!/bin/sh
# Everything that must pass before a commit. The server tests need Docker, and are skipped without it.
set -eu
cd "$(dirname "$0")"
. tools/env.sh
if git grep -nE '^(<{7} |={7}$|>{7} )'; then echo "A merge is not finished."; exit 1; fi
# Icons are macOS symbols, never characters. Only the keys in menus are written with arrows, and hidden values with dots.
if grep -rnE '[▲▼▴▾▸◂↑↓→←●◆☐☑✓✔✕✖⋯⋮⚠•＋]' app packages --include='*.blood' | grep -vE '^[^:]*(_tests|passwordfield|masks|session/roles|menubar|keysets|linuxkeys)\.blood:|^[^:]*:[0-9]+: *//'; then echo "Draw these with an icon."; exit 1; fi
logged() { docker logs "$1" 2>&1 | grep -q "$2"; }
# Tries a command until it works, or the container is gone.
wait_for() {
    container=$1; shift
    until "$@" >/dev/null 2>&1; do
        [ "$(docker inspect -f '{{.State.Running}}' "$container" 2>/dev/null)" = true ] || { echo "A test server stopped: $container"; exit 1; }
        sleep 0.3
    done
}
# SQL Server does not start in every Docker for Apple silicon, so it is not started here. `tools/mssql.sh` can do that.
if [ -z "${BLOODTABLE_TEST_MSSQL:-}" ] && nc -z 127.0.0.1 21433 2>/dev/null; then export BLOODTABLE_TEST_MSSQL='sqlserver://sa:Test-1234@127.0.0.1:21433/master'; fi
# Convex needs no Docker. This script starts one, and runs this one again with it.
convex=${CONVEX_SERVER:-${TMPDIR:-/tmp}/convex-server/convex-local-backend}
if [ -z "${BLOODTABLE_TEST_CONVEX:-}" ]; then
    if [ -x "$convex" ]; then CONVEX_SERVER=$convex exec app/testdata/convex.sh ./check.sh "$@"; fi
    echo "There is no Convex at $convex, so its tests are skipped. app/testdata/convex.sh says where to get it."
fi
[ -n "${BLOODTABLE_TEST_MSSQL:-}" ] || echo "There is no SQL Server, so its tests are skipped."
# The image of PostgreSQL has no debugger. This needs a server with the package pldebugger and the extension pldbgapi.
[ -n "${BLOODTABLE_TEST_DEBUGGER:-}" ] || echo "There is no PostgreSQL with a debugger, so its tests are skipped."
# DuckDB's library is not downloaded here. The driver's own `check.sh` does that, in ../duckdb.
[ -n "${DUCKDB_LIBRARY:-}" ] || DUCKDB_LIBRARY="$(cd .. && pwd)/duckdb/.duckdb/libduckdb.dylib"
if [ -f "$DUCKDB_LIBRARY" ]; then export DUCKDB_LIBRARY; else unset DUCKDB_LIBRARY; echo "There is no DuckDB library, so its tests are skipped."; fi
if docker info >/dev/null 2>&1; then
    # PostgreSQL wants to own its key file.
    server=$(docker run -d --rm -e POSTGRES_PASSWORD=test -p 127.0.0.1::5432 -v "$PWD/app/testdata:/certs:ro" \
        --entrypoint sh postgres:16-alpine -c 'install -o postgres -m 600 /certs/server.key /tmp/server.key &&
        exec docker-entrypoint.sh postgres -c ssl=on -c ssl_cert_file=/certs/server.pem -c ssl_key_file=/tmp/server.key')
    keys=$(mktemp -d)
    trap 'kill ${relay:-} 2>/dev/null || true; docker stop "$server" ${mysql:-} ${mariadb:-} ${ssh:-} ${cockroach:-} ${tidb:-} ${redis:-} ${valkey:-} ${clickhouse:-} ${mongo:-} ${libsql:-} ${elastic:-} ${opensearch:-} ${trino:-} ${cassandra:-} ${scylla:-} ${oracle:-} ${neo4j:-} ${dynamo:-} ${etcd:-} ${etcd_old:-} ${influx1:-} ${influx2:-} ${influx3:-} ${spread:-} ${replicas:-} ${near:-} ${nearby:-} >/dev/null; rm -r "$keys"' EXIT
    # The image starts a temporary server first, which listens only on its own socket.
    wait_for "$server" docker exec "$server" pg_isready -q -h 127.0.0.1
    address=$(docker port "$server" 5432/tcp)
    export BLOODTABLE_TEST_POSTGRES="postgres://postgres:test@$address/postgres?sslmode=disable"

    mysql=$(docker run -d --rm -e MYSQL_ROOT_PASSWORD=test -e MYSQL_DATABASE=test -p 127.0.0.1::3306 mysql:8.4)
    mariadb=$(docker run -d --rm -e MYSQL_ROOT_PASSWORD=test -e MYSQL_DATABASE=test -p 127.0.0.1::3306 mariadb:11)
    wait_for "$mysql" docker exec "$mysql" mysql -h127.0.0.1 -uroot -ptest -e 'select 1'
    wait_for "$mariadb" docker exec "$mariadb" mariadb -h127.0.0.1 -uroot -ptest -e 'select 1'
    export BLOODTABLE_TEST_MYSQL="mysql://root:test@$(docker port "$mysql" 3306/tcp)/test?sslmode=disable"
    export BLOODTABLE_TEST_MARIADB="mysql://root:test@$(docker port "$mariadb" 3306/tcp)/test?sslmode=disable"

    # These copy the others, but not in everything.
    cockroach=$(docker run -d --rm -p 127.0.0.1::26257 cockroachdb/cockroach:latest-v24.3 start-single-node --insecure --store=type=mem,size=1GiB)
    tidb=$(docker run -d --rm -p 127.0.0.1::4000 pingcap/tidb:v8.5.0)
    wait_for "$cockroach" docker exec "$cockroach" cockroach sql --insecure -e 'select 1'
    wait_for "$tidb" logged "$tidb" 'server is running MySQL protocol'
    export BLOODTABLE_TEST_COCKROACH="postgres://root@$(docker port "$cockroach" 26257/tcp)/defaultdb?sslmode=disable"
    export BLOODTABLE_TEST_TIDB="mysql://root@$(docker port "$tidb" 4000/tcp)/test?sslmode=disable"

    redis=$(docker run -d --rm -p 127.0.0.1::6379 -p 127.0.0.1::6380 -v "$PWD/app/testdata:/certs:ro" --entrypoint sh redis:8-alpine -c 'install -m 644 /certs/server.key /tmp/server.key &&
        exec redis-server --requirepass test --save "" --tls-port 6380 --tls-cert-file /certs/server.pem --tls-key-file /tmp/server.key --tls-ca-cert-file /certs/server.pem --tls-auth-clients no')
    valkey=$(docker run -d --rm -p 127.0.0.1::6379 valkey/valkey:8-alpine valkey-server --save "")
    wait_for "$redis" docker exec "$redis" redis-cli -a test ping
    wait_for "$valkey" docker exec "$valkey" valkey-cli ping
    export BLOODTABLE_TEST_REDIS="redis://:test@$(docker port "$redis" 6379/tcp)" BLOODTABLE_TEST_VALKEY="redis://$(docker port "$valkey" 6379/tcp)"
    export BLOODTABLE_TEST_REDIS_TLS="rediss://:test@$(docker port "$redis" 6380/tcp)"

    clickhouse=$(docker run -d --rm -e CLICKHOUSE_PASSWORD=test -e CLICKHOUSE_DEFAULT_ACCESS_MANAGEMENT=1 -p 127.0.0.1::8123 -p 127.0.0.1::8443 \
        -v "$PWD/app/testdata:/certs:ro" -v "$PWD/app/testdata/clickhouse_tls.xml:/etc/clickhouse-server/config.d/tls.xml:ro" clickhouse/clickhouse-server:25.8-alpine)
    # Like PostgreSQL, it starts a temporary server first.
    wait_for "$clickhouse" curl -sf "http://$(docker port "$clickhouse" 8123/tcp)/ping"
    export BLOODTABLE_TEST_CLICKHOUSE="clickhouse://default:test@$(docker port "$clickhouse" 8123/tcp)"
    clickhouse_tls=$(docker port "$clickhouse" 8443/tcp)
    export BLOODTABLE_TEST_CLICKHOUSE_TLS="clickhouse://default:test@localhost:${clickhouse_tls##*:}"

    mongo=$(docker run -d --rm -p 127.0.0.1::27017 -p 127.0.0.1::27018 -v "$PWD/app/testdata:/certs:ro" --entrypoint bash mongo:8 /certs/mongo.sh)
    wait_for "$mongo" logged "$mongo" '^READY'
    export BLOODTABLE_TEST_MONGO="mongodb://root:te%3Ast%2F%40%C3%A9@$(docker port "$mongo" 27017/tcp)/?tls=false"
    export BLOODTABLE_TEST_MONGO_ALONE="mongodb://$(docker port "$mongo" 27018/tcp)/?tls=false"

    # Two servers, because a transaction that waits is taken away when another test writes. The key and the token are only for this.
    libsql=$(docker run -d --rm -e SQLD_AUTH_JWT_KEY=bwHRqrNa9h0zI9DaEAGWOEnknnCFVkQ9AinlWZszAC4 -p 127.0.0.1::8080 -p 127.0.0.1::8081 --entrypoint sh ghcr.io/tursodatabase/libsql-server:latest \
        -c '/bin/sqld -d /tmp/one --http-listen-addr 0.0.0.0:8080 & exec /bin/sqld -d /tmp/two --http-listen-addr 0.0.0.0:8081')
    libsql_token=eyJhbGciOiJFZERTQSIsInR5cCI6IkpXVCJ9.eyJhIjoicncifQ.J1rRa0rrqQbN0u3_OgIzEtTEDD-eQEaNMSQHVeVWxbOGWXmh6ecixFb60xKFz0mXK8RwR0LNCC6wpKfT9puKCw
    wait_for "$libsql" curl -sf "http://$(docker port "$libsql" 8080/tcp)/health"
    wait_for "$libsql" curl -sf "http://$(docker port "$libsql" 8081/tcp)/health"
    export BLOODTABLE_TEST_LIBSQL="libsql://:$libsql_token@$(docker port "$libsql" 8080/tcp)" BLOODTABLE_TEST_LIBSQL_ALONE="libsql://:$libsql_token@$(docker port "$libsql" 8081/tcp)"

    # Without a limit it takes half of the memory, and it stops writing if the disk of the Mac is nearly full.
    elastic=$(docker run -d --rm -m 1400m -p 127.0.0.1::9200 -e discovery.type=single-node -e ELASTIC_PASSWORD=test -e "ES_JAVA_OPTS=-Xms512m -Xmx512m" \
        -e xpack.security.http.ssl.enabled=false -e xpack.security.transport.ssl.enabled=false -e xpack.ml.enabled=false \
        -e ingest.geoip.downloader.enabled=false -e cluster.routing.allocation.disk.threshold_enabled=false docker.elastic.co/elasticsearch/elasticsearch:8.19.0)
    wait_for "$elastic" curl -sf -u elastic:test "http://$(docker port "$elastic" 9200/tcp)/_cluster/health?wait_for_status=yellow"
    export BLOODTABLE_TEST_ELASTIC="elasticsearch://elastic:test@$(docker port "$elastic" 9200/tcp)/?sslmode=disable"

    # The same for OpenSearch, which has no users without its security plugin.
    opensearch=$(docker run -d --rm -m 1400m -p 127.0.0.1::9200 -e discovery.type=single-node -e DISABLE_SECURITY_PLUGIN=true -e DISABLE_INSTALL_DEMO_CONFIG=true \
        -e "OPENSEARCH_JAVA_OPTS=-Xms512m -Xmx512m" -e cluster.routing.allocation.disk.threshold_enabled=false "opensearchproject/opensearch:${OPENSEARCH:-3}")
    wait_for "$opensearch" curl -sf "http://$(docker port "$opensearch" 9200/tcp)/_cluster/health?wait_for_status=yellow"
    export BLOODTABLE_TEST_OPENSEARCH="opensearch://$(docker port "$opensearch" 9200/tcp)/?sslmode=disable"

    # At 8080 everyone can come in, and at 8443 only with TLS and a password. With 2 GB, Linux ends it in the middle of the tests.
    trino=$(docker run -d --rm -m 3g -p 127.0.0.1::8080 -p 127.0.0.1::8443 -v "$PWD/app/testdata:/testdata:ro" --entrypoint bash trinodb/trino:484 /testdata/trino.sh)
    wait_for "$trino" logged "$trino" 'SERVER STARTED'
    export BLOODTABLE_TEST_TRINO="trino://ann@$(docker port "$trino" 8080/tcp)"
    export BLOODTABLE_TEST_TRINO_TLS="trino://ann:s3cret@localhost:$(docker port "$trino" 8443/tcp | cut -d : -f 2)"

    # One port for both, with TLS and without. With less memory, Linux ends it while it starts.
    cassandra=$(docker run -d --rm -m 1800m -p 127.0.0.1::9042 -v "$PWD/app/testdata:/testdata:ro" --entrypoint bash cassandra:5.0 /testdata/cassandra.sh)
    wait_for "$cassandra" logged "$cassandra" 'Created default superuser'
    export BLOODTABLE_TEST_CASSANDRA="cassandra://cassandra:cassandra@localhost:$(docker port "$cassandra" 9042/tcp | cut -d : -f 2)"

    # Everyone can come in, and at 9142 only with TLS.
    scylla=$(docker run -d --rm -m 1500m -p 127.0.0.1::9042 -p 127.0.0.1::9142 -v "$PWD/app/testdata:/testdata:ro" \
        --entrypoint bash scylladb/scylla:2026.4.2 /testdata/scylla.sh)
    wait_for "$scylla" logged "$scylla" 'serving'
    export BLOODTABLE_TEST_SCYLLA="scylla://localhost:$(docker port "$scylla" 9042/tcp | cut -d : -f 2)"
    export BLOODTABLE_TEST_SCYLLA_TLS="scylla://localhost:$(docker port "$scylla" 9142/tcp | cut -d : -f 2)"

    # Oracle allows its free edition for tests. Without TLS, because that would need a wallet of its own. It has all its memory from the start.
    oracle=$(docker run -d --rm -m 2500m -p 127.0.0.1::1521 -e ORACLE_PASSWORD=test -e APP_USER=ann -e APP_USER_PASSWORD=test gvenzl/oracle-free:23.26.4-slim)
    wait_for "$oracle" logged "$oracle" 'DATABASE IS READY TO USE'
    export BLOODTABLE_TEST_ORACLE="oracle://ann:test@localhost:$(docker port "$oracle" 1521/tcp | cut -d : -f 2)/FREEPDB1"

    # It takes any keys, and keeps everything in memory.
    dynamo=$(docker run -d --rm -m 700m -p 127.0.0.1::8000 amazon/dynamodb-local:3.3.2)
    wait_for "$dynamo" curl -s "http://$(docker port "$dynamo" 8000/tcp)"
    export BLOODTABLE_TEST_DYNAMO="dynamodb://$(docker port "$dynamo" 8000/tcp)"

    # One port for both, with TLS and without.
    neo4j=$(docker run -d --rm -m 1400m -p 127.0.0.1::7687 -e NEO4J_AUTH=neo4j/test-1234 -v "$PWD/app/testdata:/testdata:ro" --entrypoint bash neo4j:2026.11.0-community /testdata/neo4j.sh)
    wait_for "$neo4j" logged "$neo4j" 'Started\.'
    export BLOODTABLE_TEST_NEO4J="neo4j://neo4j:test-1234@localhost:$(docker port "$neo4j" 7687/tcp | cut -d : -f 2)"

    # The newest has logins and TLS, and a token that runs out after three seconds without a request. The oldest that works has neither.
    etcd_old=$(docker run -d --rm -m 200m -e ETCD_UNSUPPORTED_ARCH=arm64 -p 127.0.0.1::2379 "gcr.io/etcd-development/etcd:v3.4.45-$(docker version -f '{{.Server.Arch}}')" \
        /usr/local/bin/etcd --data-dir /tmp/d --listen-client-urls http://0.0.0.0:2379 --advertise-client-urls http://127.0.0.1:2379)
    etcd=$(docker run -d --rm -m 300m --user 0 -p 127.0.0.1::2379 -p 127.0.0.1::2381 -v "$PWD/app/testdata:/certs:ro" gcr.io/etcd-development/etcd:v3.7.5 \
        /usr/local/bin/etcd --data-dir /tmp/d --listen-client-urls http://0.0.0.0:2379,https://0.0.0.0:2381 --advertise-client-urls http://127.0.0.1:2379 \
        --cert-file /certs/server.pem --key-file /certs/server.key --auth-token simple --auth-token-ttl 3)
    wait_for "$etcd_old" docker exec "$etcd_old" /usr/local/bin/etcdctl endpoint health
    wait_for "$etcd" docker exec "$etcd" /usr/local/bin/etcdctl endpoint health
    for line in 'user add root:test' 'user grant-role root root' 'user add ann:test' 'role add part' 'role grant-permission part readwrite /own/ --prefix' \
        'user grant-role ann part' 'auth enable'; do docker exec "$etcd" /usr/local/bin/etcdctl $line >/dev/null; done
    export BLOODTABLE_TEST_ETCD_OLD="etcd://$(docker port "$etcd_old" 2379/tcp)"
    export BLOODTABLE_TEST_ETCD="etcd://root:test@$(docker port "$etcd" 2379/tcp)"
    export BLOODTABLE_TEST_ETCD_TLS="etcd://root:test@localhost:$(docker port "$etcd" 2381/tcp | cut -d : -f 2)"

    # Each version has a login of its own, and the third makes its token itself.
    influx1=$(docker run -d --rm -m 300m -p 127.0.0.1::8086 -e INFLUXDB_HTTP_AUTH_ENABLED=true -e INFLUXDB_ADMIN_USER=ann -e INFLUXDB_ADMIN_PASSWORD=s3cret \
        -e INFLUXDB_DB=metrics influxdb:1.13.2-alpine)
    influx2=$(docker run -d --rm -m 400m -p 127.0.0.1::8086 -e DOCKER_INFLUXDB_INIT_MODE=setup -e DOCKER_INFLUXDB_INIT_USERNAME=ann -e DOCKER_INFLUXDB_INIT_PASSWORD=s3cret-password \
        -e DOCKER_INFLUXDB_INIT_ORG=home -e DOCKER_INFLUXDB_INIT_BUCKET=metrics -e DOCKER_INFLUXDB_INIT_ADMIN_TOKEN=s3cret-token influxdb:2.10.3-alpine)
    influx3=$(docker run -d --rm -m 700m -p 127.0.0.1::8181 influxdb:3.12.4-core influxdb3 serve --node-id n --object-store memory)
    # The first two start for themselves before they have the login, and then again.
    wait_for "$influx1" curl -sf -u ann:s3cret "http://$(docker port "$influx1" 8086/tcp)/query?q=show%20databases"
    wait_for "$influx2" curl -sf -H 'Authorization: Token s3cret-token' "http://$(docker port "$influx2" 8086/tcp)/api/v2/buckets?org=home&name=metrics"
    wait_for "$influx3" curl -s "http://$(docker port "$influx3" 8181/tcp)/ping"
    influx3_token=$(docker exec "$influx3" influxdb3 create token --admin | grep -o 'apiv3_[A-Za-z0-9_-]*' | head -n 1)
    docker exec "$influx3" influxdb3 create database --token "$influx3_token" metrics >/dev/null
    export BLOODTABLE_TEST_INFLUX1="influxdb://ann:s3cret@$(docker port "$influx1" 8086/tcp)/metrics"
    export BLOODTABLE_TEST_INFLUX2="influxdb2://home:s3cret-token@$(docker port "$influx2" 8086/tcp)/metrics"
    export BLOODTABLE_TEST_INFLUX3="influxdb3://:$influx3_token@$(docker port "$influx3" 8181/tcp)/metrics"

    # Servers that belong together tell their addresses, so these have the same ports on this Mac as in the container.
    spread=$(docker run -d --rm -m 300m -p 127.0.0.1:27101-27103:27101-27103 -p 127.0.0.1:27111-27112:27111-27112 -p 127.0.0.1:27121-27122:27121-27122 -v "$PWD/app/testdata:/testdata:ro" --entrypoint sh redis:8-alpine /testdata/redis.sh)
    replicas=$(docker run -d --rm -m 900m -p 127.0.0.1:27131-27133:27131-27133 -v "$PWD/app/testdata:/testdata:ro" --entrypoint bash mongo:8 /testdata/replicas.sh)
    wait_for "$spread" logged "$spread" '^READY'
    wait_for "$replicas" logged "$replicas" '^READY'
    export BLOODTABLE_TEST_SPREAD=127.0.0.1 BLOODTABLE_TEST_REPLICAS=127.0.0.1

    # An SSH server that reaches the other containers by addresses that this Mac does not have.
    ssh=$(docker run -d --rm -p 127.0.0.1::22 -p 127.0.0.1::23 -p 127.0.0.1::1080 -v "$PWD/app/testdata:/testdata:ro" alpine:3 sh -c '
        apk add -q openssh-server openssh-server-pam google-authenticator dante-server python3 sqlite
        adduser -D me && echo me:secret | chpasswd 2>/dev/null
        mkdir -p ~me/.ssh && cp /testdata/ssh_key.pub ~me/.ssh/authorized_keys
        ssh-keygen -q -t ed25519 -N "" -f /host_key
        sh /testdata/files.sh
        # At this port, it also wants a code. Emergency codes do not change with the time.
        { printf "JBSWY3DPEHPK3PXP\n\" TOTP_AUTH\n"; yes 12345678 | head -n 200; } > ~me/.google_authenticator
        chown me ~me/.google_authenticator && chmod 600 ~me/.google_authenticator
        printf "account required pam_permit.so\nsession required pam_permit.so\nauth required pam_google_authenticator.so\n" > /etc/pam.d/code
        /usr/sbin/sshd.pam -h /host_key -p 23 -o AllowTcpForwarding=yes -o PerSourcePenalties=no -o UsePAM=yes -o PAMServiceName=code -o AuthenticationMethods=publickey,keyboard-interactive
        # And this is a proxy.
        printf "%s\n" "logoutput: stderr" "internal: 0.0.0.0 port = 1080" "external: eth0" "socksmethod: username" "user.privileged: root" \
            "user.unprivileged: nobody" "client pass { from: 0.0.0.0/0 to: 0.0.0.0/0 }" "socks pass { from: 0.0.0.0/0 to: 0.0.0.0/0 }" > /etc/sockd.conf
        sockd -D
        exec /usr/sbin/sshd -D -e -h /host_key -o AllowTcpForwarding=yes -o PerSourcePenalties=no')
    wait_for "$ssh" logged "$ssh" 'Server listening'
    inside() { docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$1"; }
    port=$(docker port "$ssh" 22/tcp)
    code_port=$(docker port "$ssh" 23/tcp)
    proxy_port=$(docker port "$ssh" 1080/tcp)
    export BLOODTABLE_TEST_PROXY="${proxy_port##*:}"
    export BLOODTABLE_TEST_SSH_CODE="${code_port##*:}"
    export BLOODTABLE_TEST_SSH="${port##*:}" BLOODTABLE_TEST_SSH_POSTGRES="$(inside "$server")" BLOODTABLE_TEST_SSH_MYSQL="$(inside "$mysql")" BLOODTABLE_TEST_SSH_CLICKHOUSE="$(inside "$clickhouse")" BLOODTABLE_TEST_SSH_MONGO="$(inside "$mongo")" BLOODTABLE_TEST_SSH_LIBSQL="$(inside "$libsql")"
    export BLOODTABLE_TEST_SSH_ETCD="$(inside "$etcd")"

    # The same servers again, where only the SSH server and the proxy get to.
    near=$(docker run -d --rm -m 300m -v "$PWD/app/testdata:/testdata:ro" --entrypoint sh redis:8-alpine /testdata/redis.sh inside)
    nearby=$(docker run -d --rm -m 900m -v "$PWD/app/testdata:/testdata:ro" --entrypoint bash mongo:8 /testdata/replicas.sh inside)
    wait_for "$near" logged "$near" '^READY'
    wait_for "$nearby" logged "$nearby" '^READY'
    export BLOODTABLE_TEST_SSH_SPREAD="$(inside "$near")" BLOODTABLE_TEST_SSH_REPLICAS="$(inside "$nearby")"

    # Docker cannot share a socket with a Mac, so `ssh` makes one.
    # Git does not keep who may read a file, and `ssh` refuses a key that others can read.
    chmod 600 app/testdata/ssh_key
    install -m 600 app/testdata/ssh_key "$keys/key"
    ssh -N -i "$keys/key" -p "$BLOODTABLE_TEST_SSH" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR \
        -L "$keys/postgres:$BLOODTABLE_TEST_SSH_POSTGRES:5432" -L "$keys/mysql:$BLOODTABLE_TEST_SSH_MYSQL:3306" me@127.0.0.1 2>/dev/null &
    relay=$!
    until [ -S "$keys/mysql" ]; do sleep 0.1; done
    export BLOODTABLE_TEST_SOCKETS="$keys"
else
    echo "Docker is not running, so the server tests are skipped."
fi
# With a command, runs that instead: ./check.sh sh -c "..."
if [ "${1:-}" = sh ]; then "$@"; exit; fi
# GitHub does the two halves on two Macs: ./check.sh build, and ./check.sh tests
half=all
case "${1:-}" in build | tests) half=$1; shift ;; esac
if [ "$half" != tests ]; then
    packaging/install_test.sh
    packaging/keychain_test.sh
    packaging/sign_test.sh
    tools/rules.sh
    python3 tools/flow_test.py
    blood check
    blood lint
    blood build bloodtable.main -o build/bloodtable
    BLOODTABLE_TEST_POSTGRES= packaging/clock_test.sh build/bloodtable
fi
if [ "$half" = build ]; then exit; fi
if [ $# -gt 0 ]; then blood test "$@"; exit; fi
mkdir -p build
# Two runs, because it takes ten times as long in one: Blood then compiles nearly the whole app again for every few tests.
blood test --skip-tag local > build/tests.log 2>&1 || { cat build/tests.log; exit 1; }
tail -n 1 build/tests.log
grep -q ' skipped=0 ' build/tests.log || { grep -B 1 'skip cases' build/tests.log; echo 'Tests that need a server or DuckDB begin with @tag("local").'; exit 1; }
# GitHub has no servers.
if [ -z "${CI:-}" ]; then blood test --tag local; fi
