#!/bin/sh
# Starts a SQL Server for the tests at 127.0.0.1:21433, in a virtual machine of its own: `brew install lima`.
# This accepts Microsoft's licence for the free edition that is for development and tests.
# `limactl stop bloodsql` stops it, and `limactl delete -f bloodsql` removes it.
set -eu
cd "$(dirname "$0")/.."
if [ -d ~/.lima/bloodsql ]; then limactl start bloodsql; else limactl start --tty=false --name=bloodsql --vm-type=vz --rosetta --mount-none --memory=3 --disk=14 template:docker; fi
export DOCKER_HOST="unix://$HOME/.lima/bloodsql/sock/docker.sock"
if ! docker start s1 2>/dev/null; then
    docker create --name s1 --platform linux/amd64 -e ACCEPT_EULA=Y -e MSSQL_PID=Developer -e MSSQL_SA_PASSWORD=Test-1234 \
        -p 127.0.0.1:21433:1433 mcr.microsoft.com/mssql/server:2025-latest
    certs=$(mktemp -d)
    mkdir "$certs/tls"
    cp app/testdata/server.pem app/testdata/server.key "$certs/tls"
    chmod 755 "$certs/tls" && chmod 644 "$certs/tls/"*
    printf '[network]\ntlscert = /var/opt/mssql/tls/server.pem\ntlskey = /var/opt/mssql/tls/server.key\nforceencryption = 0\n' > "$certs/mssql.conf"
    docker cp -q "$certs/tls" s1:/var/opt/mssql/tls
    docker cp -q "$certs/mssql.conf" s1:/var/opt/mssql/mssql.conf
    rm -r "$certs"
    docker start s1
fi
until docker exec s1 /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P Test-1234 -C -Q 'select 1' >/dev/null 2>&1; do
    [ "$(docker inspect -f '{{.State.Running}}' s1)" = true ] || { docker logs s1 2>&1 | tail -5; exit 1; }
    sleep 1
done
