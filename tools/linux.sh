#!/bin/bash
# What works on Linux so far: `tools/linux.sh window`, `packages`, `app` or `tests`. What it finds goes to build/linux.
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
    mkdir "$work/home"
    HOME=$work/home XDG_CONFIG_HOME= DISPLAY=:9 "$work/bloodtable" > "$out/app-run.log" 2>&1 & p=$!
    sleep 15
    DISPLAY=:9 import -window root "$out/app.png"
    find "$work/home" -type f > "$out/app-files.txt"
    kill -0 $p || { wait $p || echo "The app ended with $?"; cat "$out/app-run.log"; exit 1; }
    kill $p;;
tests)
    blood pkg fetch
    blood test --skip-tag local > "$out/tests.log" 2>&1 || { grep -v advice "$out/tests.log" | tail -150; exit 1; }
    tail -5 "$out/tests.log";;
esac
