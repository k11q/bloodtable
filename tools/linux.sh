#!/bin/bash
# What is checked on Linux: `tools/linux.sh window`, `packages`, `app` or `tests`. What it finds goes to build/linux.
set -euo pipefail
cd "$(dirname "$0")/.."
out=$PWD/build/linux; mkdir -p "$out"
work=$(mktemp -d)
case "$1" in
window)
    mkdir "$work/src"
    printf 'Package {\n    name: "hello"\n    entry: "hello.main"\n    src: "src"\n    deps: [Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }]\n}\n' > "$work/package.blood"
    cat > "$work/src/main.blood" <<'B'
namespace hello

@derive(Copy, Eq) enum Msg { Noop }
@derive(Copy) struct State {}

fn draw(_s: State, mut v: ui.View<Msg>) { v.label("bloodtable says hello to Linux") }

fn on(mut _s: State, move _msg: Msg, move cmds: ui.Cmds<Msg>) -> ui.Cmds<Msg> { move cmds }

pub fn main() -> u8 { provide { ui.WindowHost } { ui.run("Hello", 480.0, 240.0, State {}, draw, on) } }
B
    cd "$work"
    blood pkg lock; blood pkg fetch; blood build hello.main -o hello
    Xvfb :9 -screen 0 800x600x24 > /dev/null 2>&1 & sleep 2
    DISPLAY=:9 ./hello > "$out/window.log" 2>&1 & p=$!
    sleep 10
    DISPLAY=:9 import -window root "$out/window.png"
    kill -0 $p || { wait $p || echo "The window ended with $?"; cat "$out/window.log"; exit 1; }
    kill $p;;
packages)
    # Tests of a package would also run those of the app that use it, so the app is empty here.
    cp -R packages package.lock workspace.blood "$work"
    mkdir "$work/app"; cp app/package.blood "$work/app"
    printf 'namespace bloodtable\n\npub fn main() -> u8 { 0 }\n' > "$work/app/main.blood"
    cd "$work"
    blood pkg fetch; blood check
    blood test --skip-tag local 2>&1 | tee "$out/packages.log" | tail -60;;
app)
    blood pkg fetch; blood check > /dev/null
    blood build bloodtable.main -o "$work/bloodtable" > "$out/app.log" 2>&1 || { grep -v advice "$out/app.log" | tail -80; exit 1; }
    Xvfb :9 -screen 0 1280x800x24 > /dev/null 2>&1 & sleep 2
    export DISPLAY=:9 HOME=$work/home XDG_CONFIG_HOME=$work/home/conf
    unset XDG_CACHE_HOME
    mkdir -p "$XDG_CONFIG_HOME/bloodtable"
    sqlite3 "$work/shop.db" "create table orders (id integer primary key, city text); insert into orders (city) values ('Oslo'), ('Lima')"
    cat > "$XDG_CONFIG_HOME/bloodtable/connections.json" <<J
{"version": 1, "connections": [
    {"id": "a", "name": "Shop", "engine": "Postgres", "user": "me", "database": "shop", "place": {"Host": {"host": "127.0.0.1", "port": 1}}},
    {"id": "b", "name": "Orders", "engine": "Sqlite", "place": {"File": {"0": "$work/shop.db"}}}
]}
J
    start() { "$work/bloodtable" "$@" >> "$out/app-run.log" 2>&1 & p=$!; sleep 12; }
    shot() { import -window root "$out/$1.png"; kill -0 $p || { cat "$out/app-run.log"; exit 1; }; }
    press() { xdotool "$@"; sleep 3; }
    start; shot app
    press windowfocus --sync "$(xdotool search --onlyvisible --name . | tail -1)"
    press type --delay 100 127.0; shot app-search
    press key Return; shot app-password
    press type --delay 100 hunter2hunter2; press key Return; shot app-failure
    kill $p; start "$work/shop.db"; shot app-database; kill $p
    # Every logo, and many symbols, also in light and where a point has two pixels.
    engines=(Postgres Mysql Mariadb Cockroach Redis Clickhouse Mssql Mongo Elastic Trino Cassandra Neo4j)
    icons=("" "" cart "" leaf "" globe "" "" key.fill "" "")
    { echo '{"version": 1, "connections": ['
      for i in "${!engines[@]}"; do
          echo "{\"id\": \"$i\", \"name\": \"Shop $i\", \"engine\": \"${engines[i]}\", \"icon\": \"${icons[i]}\", \"tags\": [\"live\"], \"place\": {\"Host\": {\"host\": \"db$i\", \"port\": 1}}},"
      done
      echo "{\"id\": \"b\", \"name\": \"Orders\", \"engine\": \"Sqlite\", \"favourite\": true, \"place\": {\"File\": {\"0\": \"$work/shop.db\"}}}]}"
    } > "$XDG_CONFIG_HOME/bloodtable/connections.json"
    looks() {
        echo "{\"version\": 1, \"settings\": {\"colors\": \"$2\"}}" > "$XDG_CONFIG_HOME/bloodtable/settings.json"
        start; shot "$1-list"
        press mousemove $((500 * $3)) $((200 * $3)) click 3; shot "$1-menu"
        kill $p; start "$work/shop.db"
        press mousemove $((100 * $3)) $((175 * $3)) click 1; shot "$1-database"; kill $p
    }
    looks dark Dark 1; looks light Light 1
    Xvfb :8 -noreset -screen 0 2560x1600x24 > /dev/null 2>&1 & sleep 2
    export DISPLAY=:8
    xprop -root -f RESOURCE_MANAGER 8s -set RESOURCE_MANAGER "Xft.dpi: 192"
    looks sharp Dark 2
    (cd "$work/home"; find . -type f -not -path '*mesa*') | tee "$out/app-files.txt"
    if grep -rl hunter2hunter2 "$work/home"; then echo "The password is in a file"; exit 1; fi;;
tests)
    blood pkg fetch
    blood test --skip-tag local > "$out/tests.log" 2>&1 || { grep -v advice "$out/tests.log" | tail -150; exit 1; }
    tail -5 "$out/tests.log"
    grep -i skip "$out/tests.log" | head -40;;
esac
