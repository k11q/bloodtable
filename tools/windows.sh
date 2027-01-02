#!/bin/bash
# What is checked on Windows, in Git Bash: `tools/windows.sh window`, `packages` or `app`. What it finds goes to build/windows.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD; out=$root/build/windows; mkdir -p "$out"
work=$(mktemp -d)
# GNU tar of Git would come before the one that Blood needs (anomalyco/blood#14733).
blood() { PATH="/c/Windows/System32:$PATH" command blood "$@"; }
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
    BLOOD_UI_FORCE_WARP=1 ./hello.exe > "$out/window.log" 2>&1 & p=$!
    sleep 15
    powershell -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms, System.Drawing; \$s = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; \$b = New-Object System.Drawing.Bitmap \$s.Width, \$s.Height; [System.Drawing.Graphics]::FromImage(\$b).CopyFromScreen(0, 0, 0, 0, \$b.Size); \$b.Save('$(cygpath -w "$out")\\window.png')"
    kill -0 $p || { wait $p || echo "The window ended with $?"; cat "$out/window.log"; exit 1; }
    kill $p;;
packages)
    # Tests of a package would also run those of the app that use it, so the app is empty here.
    cp -R packages package.lock workspace.blood "$work"
    mkdir "$work/app"; cp app/package.blood "$work/app"
    printf 'namespace bloodtable\n\npub fn main() -> u8 { 0 }\n' > "$work/app/main.blood"
    cd "$work"
    blood pkg fetch; blood check --all-errors 2>&1 | tee "$out/packages-check.log" | tail -60
    blood test --skip-tag local > "$out/packages.log" 2>&1 || true
    grep -v advice "$out/packages.log" | tail -80;;
app)
    blood pkg fetch
    blood check --all-errors > "$out/check.log" 2>&1 || true
    grep -v advice "$out/check.log" | tail -60
    blood build bloodtable.main -o "$work/bloodtable.exe" > "$out/app.log" 2>&1 || true
    grep -v advice "$out/app.log" | tail -120; ls -la "$work";;
esac
