#!/bin/bash
# What is checked on Windows, in Git Bash: `tools/windows.sh window`, `packages`, `app` or `tests`. What it finds goes to build/windows.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD; out=$root/build/windows; mkdir -p "$out"
work=$(mktemp -d)
# GNU tar of Git would come before the one that Blood needs (anomalyco/blood#14733).
blood() { PATH="/c/Windows/System32:$PATH" command blood "$@"; }
act() { powershell -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$root/tools/windows.ps1")" "$(cygpath -w "$out")" "$@"; }
# There is no graphics card.
export BLOOD_UI_FORCE_WARP=1
# `sqlite` and `duckdb` are written for Unix, and use the SQLite of Windows with this.
tools_of_microsoft() {
    vs=$("/c/Program Files (x86)/Microsoft Visual Studio/Installer/vswhere.exe" -latest -property installationPath)
    printf '@call "%s\\VC\\Auxiliary\\Build\\vcvars64.bat" > nul\r\n@set\r\n' "$vs" > "$work/vars.bat"
    cmd //c "$(cygpath -w "$work/vars.bat")" | tr -d '\r' > "$work/vars"
    mkdir "$work/lib"
    IFS=';' read -ra libs <<< "$(sed -n 's/^LIB=//p' "$work/vars")"
    for lib in "${libs[@]}"; do [ ! -f "$lib/winsqlite3.lib" ] || cp "$lib/winsqlite3.lib" "$work/lib/sqlite3.lib"; done
    [ -f "$work/lib/sqlite3.lib" ]
    export INCLUDE="$(cygpath -w "$root/tools/windows");$(sed -n 's/^INCLUDE=//p' "$work/vars")"
    export LIB="$(cygpath -w "$work/lib");$(sed -n 's/^LIB=//p' "$work/vars")"
}
# Windows lets only the first window come to the front by itself, so the others are put away and its title is clicked.
start() { powershell -NoProfile -Command "(New-Object -ComObject Shell.Application).MinimizeAll()"; "$work/bloodtable.exe" >> "$out/app-run.log" 2>&1 & p=$!; sleep 12; act click 300 38; }
quit() { act keys '^q'; if kill -0 $p 2>/dev/null; then act shot app-stays; return 1; fi; }
# A real server and the real Credential Manager: a password is typed once, is there after a new start, is in no file, and goes with its connection.
keeps_passwords() {
    local secret=hunter2hunter2 own=$work/own
    export APPDATA="$(cygpath -w "$own")"; mkdir -p "$own/bloodtable"
    powershell -NoProfile -Command "Get-Service postgresql* | Set-Service -StartupType Manual -PassThru | Start-Service"
    sql() { PGUSER=postgres PGPASSWORD=root "$(cygpath "$PGBIN")/psql" -qAtc "$1"; }
    sql "create role me login password '$secret'"; sql "create database shop owner me"
    unset PGUSER PGPASSWORD
    opened() { [ "$(sql "select count(*) from pg_stat_activity where usename = 'me'")" -gt 0 ]; }
    saved() { cmdkey //list | grep -q bloodtable/a; }
    echo '{"version": 1, "connections": [{"id": "a", "name": "Shop", "engine": "Postgres", "user": "me", "database": "shop",
        "place": {"Host": {"host": "127.0.0.1", "port": 5432}}}]}' > "$own/bloodtable/connections.json"
    if saved; then exit 1; fi
    start; act keys 127.0 keys '{ENTER}' shot password-asks keys $secret keys '{TAB}' keys ' ' shot password-typed keys '{ENTER}' shot password-opened
    opened; saved; quit; if opened; then exit 1; fi
    # It opens by itself what was open.
    start; act shot password-again; opened
    powershell -NoProfile -Command "Get-CimInstance Win32_Process | Format-List Name, CommandLine" > "$out/programs.txt"
    act keys '^+w' click 120 88 keys 127.0 click 916 688 shot password-form
    powershell -NoProfile -Command "Set-Clipboard ('x' * 2561)"
    act click 500 330 keys '^v' click 663 630 shot password-long
    kill $p; start; act keys 127.0 keys '{ENTER}' shot password-kept; opened
    act keys '^+w' click 998 136 click 832 580 shot password-remove click 320 400 shot password-removed
    if saved; then exit 1; fi
    quit
    # As UTF-8, and as Windows writes text. It has to find both where they are.
    leaks() { LC_ALL=C grep -rlaP "$secret|$(sed 's/./&\\x00/g' <<< $secret)" "$@"; }
    printf %s $secret > "$work/plain"; iconv -t UTF-16LE "$work/plain" > "$work/wide"
    leaks "$work/plain"; leaks "$work/wide"
    if leaks "$own" "$LOCALAPPDATA" "$out"; then echo "The password is in a file"; exit 1; fi
}
case "$1" in
window)
    mkdir "$work/src"
    printf 'Package {\n    name: "hello"\n    entry: "hello.main"\n    src: "src"\n    deps: [Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }]\n}\n' > "$work/package.blood"
    cat > "$work/src/main.blood" <<'B'
namespace hello

@derive(Copy, Eq) enum Msg { Noop }
@derive(Copy) struct State {}

fn draw(_s: State, mut v: ui.View<Msg>) { v.label("bloodtable says hello to Windows") }

fn on(mut _s: State, move _msg: Msg, move cmds: ui.Cmds<Msg>) -> ui.Cmds<Msg> { move cmds }

pub fn main() -> u8 { provide { ui.WindowHost } { ui.run("Hello", 480.0, 240.0, State {}, draw, on) } }
B
    cd "$work"
    blood pkg lock; blood pkg fetch; blood build hello.main -o hello.exe
    ./hello.exe > "$out/window.log" 2>&1 & p=$!
    sleep 10; act shot window
    kill -0 $p || { wait $p || echo "The window ended with $?"; cat "$out/window.log"; exit 1; }
    kill $p;;
packages)
    # Tests of a package would also run those of the app that use it, so the app is empty here.
    cp -R packages package.lock workspace.blood "$work"
    mkdir "$work/app"; cp app/package.blood "$work/app"
    printf 'namespace bloodtable\n\npub fn main() -> u8 { 0 }\n' > "$work/app/main.blood"
    cd "$work"
    blood pkg fetch; blood check --all-errors 2>&1 | tee "$out/packages-check.log" | tail -60
    blood test --skip-tag local > "$out/packages.log" 2>&1 || { grep -v advice "$out/packages.log" | tail -80; exit 1; }
    tail -1 "$out/packages.log";;
app)
    tools_of_microsoft
    blood pkg fetch; blood check > /dev/null
    blood build bloodtable.main --dev -o "$work/bloodtable.exe" > "$out/app.log" 2>&1 || { grep -v advice "$out/app.log" | tail -120; exit 1; }
    export APPDATA="$(cygpath -w "$work/roaming")" LOCALAPPDATA="$(cygpath -w "$work/local")"
    mkdir "$work/roaming" "$work/local"
    start; act shot app; kill -0 $p || { cat "$out/app-run.log"; exit 1; }
    act click 753 409 shot app-sample
    act keys '^+o' keys orders shot app-find keys '{ENTER}' shot app-table
    act keys '^+n' keys '^q' shot app-unsaved keys '{ESC}' keys '{ESC}' keys '^z' shot app-undone
    act keys '^t' keys 'select status, max{(}id{)} as last from orders group by status' keys '^{ENTER}' shot app-query
    # The SQL of the sample is kept nowhere, so it asks, also while a dialog is open.
    act keys '^,' shot app-settings keys '^q' shot app-quits
    kill -0 $p || { cat "$out/app-run.log"; exit 1; }
    act click 343 409
    if kill -0 $p 2>/dev/null; then act shot app-stays; exit 1; fi
    # The query reached the database, and had rows.
    grep 'max(id)' "$work/roaming/bloodtable/history.jsonl" | grep -v '"failed":true'
    (cd "$work"; find roaming local -type f) | tee "$out/app-files.txt"
    keeps_passwords;;
tests)
    tools_of_microsoft
    blood pkg fetch
    blood test --skip-tag local > "$out/tests.log" 2>&1 || { grep -v advice "$out/tests.log" | tail -250; exit 1; }
    tail -5 "$out/tests.log"
    grep -i skip "$out/tests.log" | head -60;;
esac
