#!/bin/bash
# What is checked on Windows, in Git Bash: `tools/windows.sh window`, `packages`, `app`, `package` or `tests`. What it finds goes to build/windows.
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
program=$work/bloodtable.exe
# Windows lets only the first window come to the front by itself, so the others are put away and its title is clicked.
start() { powershell -NoProfile -Command "(New-Object -ComObject Shell.Application).MinimizeAll()"; "$program" >> "$out/app-run.log" 2>&1 & p=$!; sleep 12; act click 300 38; }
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
# starts NAME FOLDER: the program there says its version and shows its window, and what Windows may not have comes from that folder.
starts() {
    program=$2/bloodtable.exe
    [ "$("$program" --version)" = "bloodtable $version" ]
    start; act shot "$1"
    powershell -NoProfile -Command "(Get-Process bloodtable).Modules.FileName" | tr -d '\r' > "$out/$1-libraries.txt"
    grep -qi 'bloodtable.vcruntime140\.dll' "$out/$1-libraries.txt"
    if grep -viE '^C:\\Windows\\|\\bloodtable\\' "$out/$1-libraries.txt" || grep -iE '^C:.Windows.*(vcruntime|msvcp|concrt)[0-9]' "$out/$1-libraries.txt"; then exit 1; fi
    quit
}
installs() {
    local own programs menu key old
    own="$(cygpath "$APPDATA")/bloodtable"; programs="$(cygpath "$LOCALAPPDATA")/Programs"; menu="$(cygpath "$APPDATA")/Microsoft/Windows/Start Menu/Programs"
    key='HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\io.github.k11q.bloodtable_is1'
    [ ! -e "$programs/bloodtable" ]; find "$menu" | sort > "$work/before"
    "$file-setup.exe" //VERYSILENT //SUPPRESSMSGBOXES //LOG="$(cygpath -w "$out/install.log")"
    reg query "$key"
    cmp "$work/unpacked/bloodtable/bloodtable.exe" "$programs/bloodtable/bloodtable.exe"
    [ -f "$menu/bloodtable.lnk" ]
    starts installed "$programs/bloodtable"
    find "$own" -type f | sort > "$work/mine"; [ -s "$work/mine" ]
    old=$(reg query "$key" //v QuietUninstallString | sed -n 's/.*REG_SZ *"\(.*\)".*/\1/p')
    # While the app is open, it is neither replaced nor removed.
    start; ls -l "$programs/bloodtable" > "$work/files"
    if "$file-setup.exe" //VERYSILENT //SUPPRESSMSGBOXES; then exit 1; fi
    "$old" //VERYSILENT //SUPPRESSMSGBOXES || true; sleep 5
    kill -0 $p; ls -l "$programs/bloodtable" | diff "$work/files" -; reg query "$key" > /dev/null
    quit
    "$old" //VERYSILENT //SUPPRESSMSGBOXES
    # It goes on as a copy of itself, which can also remove itself.
    for _ in $(seq 30); do [ -e "$programs/bloodtable" ] || break; sleep 1; done
    [ ! -e "$programs/bloodtable" ]; if reg query "$key" 2> /dev/null; then exit 1; fi
    find "$menu" | sort | diff "$work/before" -
    find "$own" -type f | sort | diff "$work/mine" -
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
package)
    tools_of_microsoft
    version=$(sed -n 's/^pub const VERSION: str = "\(.*\)"$/\1/p' app/shell/update.blood); [ -n "$version" ]
    # The version in the properties of the program is that of its package, so it is built from a copy that has it.
    mkdir "$work/src"; cp -R app packages package.lock workspace.blood "$work/src"
    sed -i "s/^    name: \"bloodtable\"$/&\n    version: \"$version\"/" "$work/src/app/package.blood"
    (cd "$work/src"; blood pkg fetch
        blood build bloodtable.main -o "$work/bloodtable.exe" --release --opt s > "$out/release.log" 2>&1 || { grep -v advice "$out/release.log" | tail -120; exit 1; })
    redist=$(sed -n 's/^VCToolsRedistDir=//p' "$work/vars")
    packaging/windows/packages.sh "$work/bloodtable.exe" "$(echo "$(cygpath "$redist")"/x64/Microsoft.VC*.CRT/vcruntime140.dll)"
    file=$root/build/bloodtable-windows-x86_64
    act about "$(cygpath -w "$work/bloodtable.exe")" | tee "$out/about.txt"; grep -q "ProductVersion *: $version" "$out/about.txt"
    dumpbin=$(echo "$(cygpath "$(sed -n 's/^VCToolsInstallDir=//p' "$work/vars")")"/bin/Hostx64/x64/dumpbin.exe)
    "$dumpbin" //nologo //headers //dependents "$(cygpath -w "$work/bloodtable.exe")" > "$out/imports.txt"
    grep -q 'subsystem (Windows GUI)' "$out/imports.txt"; grep -i '\.dll' "$out/imports.txt"
    mkdir "$work/unpacked"; /c/Windows/System32/tar.exe -xf "$(cygpath -w "$file.zip")" -C "$(cygpath -w "$work/unpacked")"
    ls -l "$work/unpacked/bloodtable" "$file"*
    starts unpacked "$work/unpacked/bloodtable"
    installs
    cp "$file"* "$out";;
tests)
    tools_of_microsoft
    blood pkg fetch
    blood test --skip-tag local > "$out/tests.log" 2>&1 || { grep -v advice "$out/tests.log" | tail -250; exit 1; }
    tail -5 "$out/tests.log"
    grep -i skip "$out/tests.log" | head -60;;
esac
