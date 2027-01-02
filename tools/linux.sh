#!/bin/bash
# What is checked on Linux: `tools/linux.sh window`, `packages`, `app`, `package` or `tests`. What it finds goes to build/linux. `app` calls `keyring`.
set -euo pipefail
cd "$(dirname "$0")/.."
out=$PWD/build/linux; mkdir -p "$out"
work=${WORK:-$(mktemp -d)}
start() { "$work/bloodtable" "$@" >> "$out/app-run.log" 2>&1 & p=$!; sleep 12; }
shot() { import -window root "$out/$1.png"; kill -0 $p || { cat "$out/app-run.log"; exit 1; }; }
press() { xdotool "$@"; sleep 3; }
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
    # The desktop of the machine itself has a keyring too.
    BUS=$XDG_RUNTIME_DIR; unset DBUS_SESSION_BUS_ADDRESS XDG_RUNTIME_DIR
    start; shot app
    press windowfocus --sync "$(xdotool search --onlyvisible --name . | tail -1)"
    press type --delay 100 127.0; shot app-search
    press key Return; shot app-password
    press type --delay 100 hunter2hunter2; press key Return; shot app-failure
    kill $p; start "$work/shop.db"; shot app-database
    # It quits also with an open connection, which the button of the window only closes.
    press windowfocus --sync "$(xdotool search --onlyvisible --name . | tail -1)"; press key ctrl+q; sleep 3
    if kill -0 $p 2>/dev/null; then shot app-stays; echo "Control-Q does not quit"; exit 1; fi
    # Keys are words, and in a terminal Control belongs to the program.
    echo '{"version": 1, "settings": {"terminal": true}}' > "$XDG_CONFIG_HOME/bloodtable/settings.json"
    start "$work/shop.db"; press windowfocus --sync "$(xdotool search --onlyvisible --name . | tail -1)"
    press key ctrl+t; press type --delay 100 "select 1 as one"; press key ctrl+Return; shot keys-query
    press key ctrl+Left; press key ctrl+BackSpace; press key shift+F10; shot keys-editor
    press key Escape; press key ctrl+alt+slash; shot keys-list; press key Escape
    press key ctrl+shift+p; press key Escape; press key ctrl+shift+o; press type --delay 100 tab; shot keys-find; press key Escape
    press key ctrl+Prior; shot keys-tab
    press key ctrl+grave; press type --delay 50 "sleep 99"; press key Return ctrl+c; press type --delay 50 "echo it goes on"; press key Return
    press type --delay 50 "one two"; press key ctrl+w; shot keys-terminal
    press mousemove 700 400 click 3; shot keys-terminal-menu; kill $p
    rm "$XDG_CONFIG_HOME/bloodtable/settings.json"
    sudo systemctl start postgresql
    sudo -u postgres psql -qc "create role me login password 'hunter2hunter2'" -c "create database shop owner me"
    sed -i 's/"port": 1}/"port": 5432}/' "$XDG_CONFIG_HOME/bloodtable/connections.json"
    XDG_RUNTIME_DIR=$BUS WORK=$work dbus-run-session -- bash tools/linux.sh keyring
    (cd "$work/home"; find . -type f -not -path '*mesa*') | tee "$out/app-files.txt"
    if grep -rl hunter2hunter2 "$work/home" "$out"; then echo "The password is in a file"; exit 1; fi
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
    looks sharp Dark 2;;
keyring)
    # A real keyring and a real server, on a bus of their own.
    printf desk | gnome-keyring-daemon --unlock --components=secrets > /dev/null
    saved() { secret-tool lookup service bloodtable account a || true; }
    lock() { gdbus call --session -d org.freedesktop.secrets -o /org/freedesktop/secrets -m org.freedesktop.Secret.Service.Lock "['/org/freedesktop/secrets/collection/login']"; }
    opened() { [ "$(sudo -u postgres psql -Atc "select count(*) from pg_stat_activity where usename = 'me'")" -gt 0 ]; }
    # Nothing is saved yet, and the first password to save needs that of the keyring.
    lock; start; press windowfocus --sync "$(xdotool search --onlyvisible --name . | tail -1)"
    press type --delay 100 127.0; press key Return; shot keyring-first
    press type --delay 100 hunter2hunter2; press key Tab; press key space; shot keyring-typed
    press key Return; shot keyring-asks
    press type --delay 100 desk; press key Return; shot keyring-opened
    opened; [ "$(saved)" = hunter2hunter2 ]
    # The app opens by itself what was open, without a question, unless the keyring has one.
    kill $p; start; shot keyring-again; opened
    kill $p; lock; start; shot keyring-locked
    press key Escape; shot keyring-refused; kill $p;;
package)
    blood pkg fetch
    blood build bloodtable.main -o "$work/bloodtable" --release --opt s > "$out/release.log" 2>&1 || { grep -v advice "$out/release.log" | tail -80; exit 1; }
    packaging/linux/packages.sh "$work/bloodtable" ~/.local/wgpu-native/lib/libwgpu_native.so
    file=build/bloodtable-linux-x86_64
    dpkg-deb -I $file.deb; dpkg-deb -c $file.deb; rpm -qp --requires --recommends $file.rpm; rpm -qlvp $file.rpm; tar -tvf $file.tar.gz; ls -l $file.*
    # Here it is mounted, which a container may not do.
    $file.AppImage --version
    for system in ubuntu:24.04 fedora:latest; do
        docker run --rm -v "$PWD/build:/build" -v "$PWD/packaging/linux/try.sh:/try.sh:ro" $system bash /try.sh
    done
    cp $file.* "$out";;
tests)
    blood pkg fetch
    blood test --skip-tag local > "$out/tests.log" 2>&1 || { grep -v advice "$out/tests.log" | tail -150; exit 1; }
    tail -5 "$out/tests.log"
    grep -i skip "$out/tests.log" | head -40
    XDG_DATA_HOME=$work BLOODTABLE_TEST_KEYRING=1 dbus-run-session -- sh -c '
        printf desk | gnome-keyring-daemon --unlock --components=secrets > /dev/null
        blood test bloodtable.keyring_tests' 2>&1 | tee "$out/keyring.log" | tail -5
    grep -q "passed=1 " "$out/keyring.log";;
esac
