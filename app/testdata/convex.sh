#!/bin/sh
# Runs a command with a Convex of its own, which ends with it: app/testdata/convex.sh sh -c "blood test bloodtable.convex_server_tests"
# It needs the program of Convex for servers of your own, from https://github.com/get-convex/convex-backend/releases. Tested with
# precompiled-2026-12-30-498db5e, convex-local-backend-aarch64-apple-darwin.zip, SHA-256 968c002cf2f9fb82a971fc2017b1e9b263a62ca8ae2eecb486f839d301ddb51a.
set -eu
program=${CONVEX_SERVER:-${TMPDIR:-/tmp}/convex-server/convex-local-backend}
[ -x "$program" ] || { echo "There is no Convex at $program."; exit 1; }
here=$(mktemp -d)
trap 'kill ${server:-} 2>/dev/null || true; wait ${server:-} 2>/dev/null || true; rm -rf "$here"' EXIT
trap 'exit 130' INT TERM
free() { python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])'; }
port=$(free)
secret=$(openssl rand -hex 32)
key=$("$program" keygen admin-key --instance-name bloodtable-test --instance-secret "$secret")
# Without these options it listens to the whole network, and tells its makers that it runs.
(cd "$here" && exec "$program" --interface 127.0.0.1 --port "$port" --site-proxy-port "$(free)" --disable-beacon \
    --instance-name bloodtable-test --instance-secret "$secret" > "$here/log" 2>&1) &
server=$!
api="http://127.0.0.1:$port"
n=0
until curl -sf "$api/version" > /dev/null; do n=$((n + 1)); [ $n -lt 150 ] || { cat "$here/log"; exit 1; }; sleep 0.2; done

# The documents come as a snapshot, whose form https://docs.convex.dev/database/import-export/export describes. In it, a number without a point has 64 bits.
mkdir -p "$here/data/users" "$here/data/things" "$here/data/many" "$here/data/large"
cat > "$here/data/users/documents.jsonl" <<'END'
{"_creationTime":1000.5,"name":"Ann","age":30.0,"big":9223372036854775807}
{"_creationTime":2000.0,"name":"Bob","age":30}
{"_creationTime":3000.0,"name":"Cleo","age":"30","address":{"city":"Oslo"}}
{"_creationTime":4000.0,"name":"","age":null}
END
cat > "$here/data/things/documents.jsonl" <<'END'
{"n":null,"i":-9223372036854775808,"f":1.5,"nan":{"$float":"AAAAAAAA+H8="},"inf":{"$float":"AAAAAAAA8H8="},"ninf":{"$float":"AAAAAAAA8P8="},"nz":-0.0,"t":true,"s":"a\u0000é\"$","b":{"$bytes":"AAH+/w=="},"a":[1.0,2,"x",{"$bytes":"AAE="}],"o":{"x":1.0,"y":{"z":2}},"whole":5.0,"tiny":5e-324,"wide":1e300}
END
awk 'BEGIN { for (i = 0; i < 9001; i++) printf "{\"_creationTime\":%d.0,\"n\":%d.0}\n", i + 1, i }' > "$here/data/many/documents.jsonl"
# More than one query may read.
awk 'BEGIN { s = "abcdefghij"; while (length(s) < 900000) s = s s; s = substr(s, 1, 900000); for (i = 0; i < 20; i++) printf "{\"n\":%d.0,\"text\":\"%s\"}\n", i, s }' > "$here/data/large/documents.jsonl"
for table in users things many large; do echo '"uniform"' > "$here/data/$table/generated_schema.jsonl"; done
(cd "$here/data" && zip -qr ../data.zip .)
ask() { curl -sS -H "Authorization: Convex $key" "$@"; }
import=$(ask -F format=zip -F mode=append -F "file=@$here/data.zip" "$api/api/v1/imports")
id=$(echo "$import" | sed -n 's/.*"importId":"\([^"]*\)".*/\1/p')
[ -n "$id" ] || { echo "$import"; exit 1; }
reaches() {
    n=0
    until ask "$api/api/v1/imports/$id" > "$here/state"; grep -q "\"$1\"" "$here/state"; do n=$((n + 1)); [ $n -lt 150 ] && ! grep -q '"failed"' "$here/state" || { cat "$here/state"; exit 1; }; sleep 0.2; done
}
reaches awaiting_confirmation
ask -X POST "$api/api/v1/imports/$id/confirm" > /dev/null
reaches completed
# A key has signs that an address cannot have.
BLOODTABLE_TEST_CONVEX="convex://:$(python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1], safe=""))' "$key")@127.0.0.1:$port"
export BLOODTABLE_TEST_CONVEX
"$@"
