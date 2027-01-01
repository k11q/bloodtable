#!/bin/bash
# What of bloodtable works on Linux. Goes on after each failure, and writes all it finds into build/linux.
set -u
cd "$(dirname "$0")/.."
out=$PWD/build/linux; mkdir -p "$out"
say() { echo "$*" | tee -a "$out/result.txt"; }
try() { name=$1; shift; if timeout 1200 "$@" > "$out/$name.log" 2>&1; then say "ok   $name"; else say "FAIL $name ($?)"; tail -25 "$out/$name.log"; fi; }

blood --version; "$BLOOD_CC" --version | head -1
hello=$(mktemp -d)
cat > "$hello/package.blood" <<'B'
Package {
    name: "hello"
    entry: "hello.main"
    deps: [Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }]
}
B
mkdir -p "$hello/src"
cat > "$hello/src/main.blood" <<'B'
namespace hello

@derive(Copy, Eq) enum Msg { Noop }
@derive(Copy) struct State {}

fn draw(_s: State, mut v: ui.View<Msg>) { v.label("bloodtable says hello to Linux") }

fn on(_s: State, _msg: Msg, move cmds: ui.Cmds<Msg>) -> ui.Cmds<Msg> { move cmds }

pub fn main() -> u8 {
    provide { ui.WindowHost } { ui.run("Hello", 480.0, 240.0, State {}, draw, on) }
}
B
root=$PWD
cd "$hello"
try hello_fetch blood pkg fetch
try hello_build blood build hello.main -o hello
if [ -x hello ]; then
    Xvfb :9 -screen 0 800x600x24 >/dev/null 2>&1 & sleep 2
    DISPLAY=:9 ./hello > "$out/hello_run.log" 2>&1 & p=$!
    sleep 10
    if kill -0 $p 2>/dev/null; then say "ok   hello_run"; else wait $p; say "FAIL hello_run ($?)"; cat "$out/hello_run.log"; fi
    DISPLAY=:9 import -window root "$out/hello.png"
    kill $p 2>/dev/null
fi
cd "$root"
try fetch blood pkg fetch
try check blood check
for p in packages/*/; do p=$(basename "$p"); try "test_$p" blood test --skip-tag local "$p"; done
try app_build blood build bloodtable.main -o build/linux/bloodtable
try app_tests blood test --skip-tag local bloodtable
rm -f build/linux/bloodtable
