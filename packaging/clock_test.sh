#!/bin/sh
# Tests runs by the clock with the real program, in a home folder of its own: packaging/clock_test.sh PROGRAM
# macOS starts it once, under a name that no real one has, and lets go of it again however this ends.
set -eu
cd "$(dirname "$0")/.."
program=$(cd "$(dirname "$1")" && pwd -P)/$(basename "$1")
. tools/env.sh
t=$(cd "$(mktemp -d)" && pwd -P)
label=io.github.k11q.bloodtable.test-$$
trap 'launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true; hdiutil detach -force "$t/disk" >/dev/null 2>&1 || true; HOME="$t" security delete-keychain "$t/Library/Keychains/test.keychain-db" 2>/dev/null || true; rm -rf "$t"' EXIT
trap 'exit 130' INT TERM
app=$t/Applications/bloodtable.app
mkdir -p "$app/Contents/MacOS" "$t/out" "$t/away"
cp "$program" "$app/Contents/MacOS/bloodtable"
cp packaging/Info.plist "$app/Contents/Info.plist"
codesign --force --sign - "$app" 2>/dev/null
program=$app/Contents/MacOS/bloodtable
sqlite3 "$t/shop.sqlite" "create table orders (id integer primary key, note text); insert into orders values (1, 'a'), (2, 'it''s')"

# files PLACE PASSWORD: the connections, queries and schedules, all of them due since 1970.
python3 - "$t" "${BLOODTABLE_TEST_POSTGRES:-}" <<'PY'
import json, os, sys, urllib.parse
t, url = sys.argv[1:]
d = t + "/Library/Application Support/bloodtable"
os.makedirs(d)
def put(name, value): json.dump(value, open(f"{d}/{name}", "w"))
places = [{"id": "lite", "name": "Shop", "engine": "Sqlite", "place": {"File": {"0": t + "/shop.sqlite"}}}, {"id": "ask", "engine": "Postgres", "place": {"Host": {"host": "127.0.0.1", "port": 1}}, "password": "Ask"}, {"id": "keys", "engine": "Postgres", "place": {"Host": {"host": "127.0.0.1", "port": 1}}, "user": "me"}]
queries = [("read", "select * from orders order by id;"), ("write", "delete from orders"), ("two", "select 1; select 2")]
def due(id, work, connection="lite", **more): return dict({"id": id, "name": id, "connection": connection, "work": work, "when": {"Daily": {"at": 0}}, "folder": t + "/out", "keep": 2, "since": 1}, **more)
def query(id, format="Csv"): return {"Query": {"id": id, "format": format}}
def backup(names): return {"Backup": {"databases": names, "content": "Both", "drops": False}}
all = [due("rows", query("read")), due("json", query("read", "Json")), due("excel", query("read", "Excel")), due("copy", backup([""])), due("change", query("write")), due("several", query("two")), due("asks", query("read"), "ask"), due("keys", query("read"), "keys"), due("nowhere", query("read"), folder=t + "/none"), due("paused", query("read"), paused=True), due("full", query("read"), folder=t + "/disk", keep=1, paused=True)]
if url:
    u = urllib.parse.urlparse(url)
    open(t + "/pw", "w").write(u.password)
    os.chmod(t + "/pw", 0o600)
    places.append({"id": "pg", "name": "Server", "engine": "Postgres", "place": {"Host": {"host": u.hostname, "port": u.port}}, "database": "postgres", "user": u.username, "password": {"File": {"0": t + "/pw"}}, "tls": "Off"})
    queries += [("pg", "select n, 'x' || n as name from generate_series(1, 20000) n"), ("sly", "select setval('clock_test', 9)")]
    all += [due("server", query("pg"), "pg"), due("server copy", backup(["postgres", "clock_other"]), "pg"), due("sly", query("sly"), "pg")]
put("connections.json", {"version": 1, "connections": places})
put("queries.json", {"version": 1, "queries": [{"id": i, "name": i, "sql": s} for i, s in queries]})
put("clock.json", {"version": 1, "schedules": all})
PY
data="$t/Library/Application Support/bloodtable"
fail() { echo "clock: $1"; ls -la "$t/out"; cat "$data/clock_runs.json" 2>/dev/null; exit 1; }
# last NAME FIELD: what the last run of a schedule says.
last() { python3 -c 'import json, sys; r = [r for r in json.load(open(sys.argv[1]))["runs"] if r["schedule"] == sys.argv[2]]; print(r[-1].get(sys.argv[3]) if r else "none")' "$data/clock_runs.json" "$1" "$2"; }
says() { case $(last "$1" error) in *"$2"*) ;; *) fail "$1 said \"$(last "$1" error)\", not \"$2\"";; esac; [ "$(last "$1" state)" = Failed ] || fail "$1 did not fail"; }
run() { HOME="$t" "$program" --scheduled "$@" || fail "the program failed"; }
if [ -n "${BLOODTABLE_TEST_POSTGRES:-}" ]; then
    printf 'create sequence clock_test;\ncreate table t (id int primary key);\ninsert into t values (1);\ncreate database clock_other;\n\\c clock_other\ncreate table u (id int);\n' | ${PSQL:-/opt/homebrew/opt/postgresql@15/bin/psql} -q "$BLOODTABLE_TEST_POSTGRES"
fi

# Another version of the app saved this password, in a Keychain that is only for this test. macOS would ask, and nobody is there.
mkdir -p "$t/Library/Keychains" "$t/Library/Preferences"
keys=$t/Library/Keychains/test.keychain-db
(
    export HOME="$t"
    security create-keychain -p test "$keys"
    security default-keychain -s "$keys"
    security list-keychains -s "$keys"
    case $(security default-keychain) in *"$t"*) ;; *) echo "This Mac did not make another Keychain."; exit 1;; esac
    security unlock-keychain -p test "$keys"
    ${BLOOD_CC:-cc} -std=c23 -fobjc-arc '-DVERSION="old"' tools/keychain.m -framework AppKit -framework Security -framework UserNotifications -o "$t/old"
    codesign --force --sign - "$t/old" 2>/dev/null
    "$t/old" set keys secret
)

run
says keys "read the saved password"; [ "$(last keys asks)" = True ] || fail "it does not say that macOS has to ask"
for f in rows:csv json:json excel:xlsx copy:sql; do [ -s "$(ls "$t"/out/"${f%:*}"\ 2*."${f#*:}")" ] || fail "$f is not there"; done
grep -q "it's" "$t"/out/rows*.csv && grep -q "it''s" "$t"/out/copy*.sql || fail "rows are missing"
[ -z "$(find "$t/out" "$data" -type f ! -perm 600 ! -name 'connections.json' ! -name 'queries.json' ! -name clock.json)" ] || fail "others can read a file"
says change "does not only read"; says several "several statements"; says asks "asks for its password"; says nowhere "is not there"
[ "$(sqlite3 "$t/shop.sqlite" "select count(*) from orders")" = 2 ] || fail "rows are gone"
[ "$(last paused state)" = none ] || fail "a paused one ran"
if [ -n "${BLOODTABLE_TEST_POSTGRES:-}" ]; then
    [ "$(last server rows)" = 20000 ] || fail "the server gave other rows"
    [ "$(ls "$t"/out/server\ copy*.sql | wc -l | tr -d ' ')" = 2 ] || fail "two databases are not two files"
    says sly "read-only"
fi

# Nothing is due again, and what is started by hand runs anyway. The two newest files stay.
before=$(ls "$t/out" | wc -l); run; [ "$(ls "$t/out" | wc -l)" = "$before" ] || fail "something ran twice"
echo mine > "$t/out/rows 2000-01-01 00-00-00.csv"
for _ in 1 2 3; do sleep 1; run rows; done
[ "$(ls "$t"/out/rows\ 2*.csv | wc -l | tr -d ' ')" = 3 ] && [ -f "$t/out/rows 2000-01-01 00-00-00.csv" ] || fail "the wrong files were deleted"

# A full disk fails, and what was there stays.
hdiutil create -quiet -size 4m -fs HFS+ -volname clock "$t/disk.dmg"
mkdir "$t/disk"; hdiutil attach -quiet -nobrowse -mountpoint "$t/disk" "$t/disk.dmg"
run full; [ "$(last full state)" = Done ] || fail "the small disk did not work"
kept=$(ls "$t/disk" | grep full)

# Of two at once, one runs. One that is killed leaves nothing behind, and says so the next time.
sqlite3 "$t/shop.sqlite" "with recursive n(i) as (select 3 union all select i + 1 from n where i < 3000000) insert into orders select i, 'long' from n"
sleep 1; run full
[ "$(last full state)" = Failed ] && [ "$(ls -A "$t/disk" | grep -e full -e tmp)" = "$kept" ] || { ls -A "$t/disk"; fail "a full disk lost the old file or left something"; }
# As the button in the app starts it.
rm -f "$t"/out/json*; HOME="$t" /bin/sh -c '"$0" --scheduled "$1" >/dev/null 2>&1 &' "$program" json
for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30; do [ "$(last json state)" = Done ] && ls "$t"/out/json* >/dev/null 2>&1 && break; sleep 1; done
ls "$t"/out/json* >/dev/null 2>&1 || fail "the button started nothing"
count=$(grep -o '"schedule":"rows"' "$data/clock_runs.json" | wc -l)
run rows & one=$!; run rows & two=$!; wait $one; wait $two
[ "$(grep -o '"schedule":"rows"' "$data/clock_runs.json" | wc -l)" -eq $((count + 1)) ] || fail "two ran at once"
HOME="$t" "$program" --scheduled copy & one=$!
for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do ls -A "$t/out" | grep -q blood-tmp && break; sleep 0.1; done
kill -9 $one; wait $one 2>/dev/null || true
ls -A "$t/out" | grep -q blood-tmp || fail "nothing was cut off"
run copy
ls -A "$t/out" | grep -q blood-tmp && fail "something was left behind"
grep -q '"state":"Cut"' "$data/clock_runs.json" || fail "the cut run is not in the list"

# macOS starts it.
rm -rf "$t/out"; mkdir "$t/out"; rm "$data/clock_runs.json"
BLOODTABLE_TEST_AGENT=$label BLOODTABLE_TEST_HOME=$t BLOODTABLE_TEST_PROGRAM=$program blood test bloodtable.agent_tests > "$t/log" 2>&1 || { cat "$t/log"; fail "macOS did not run it"; }
echo "Runs by the clock work, also when macOS starts them."
