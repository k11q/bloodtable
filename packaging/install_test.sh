#!/bin/sh
# Tests install.sh with small apps that only say their version, in a folder of its own. `check.sh` runs it.
set -eu
cd "$(dirname "$0")"
t=$(mktemp -d)
trap 'kill "${running:-}" 2>/dev/null || true; rm -rf "$t"' EXIT
mkdir "$t/apps"

# release FOLDER VERSION BUNDLE_ID
release() {
    a=$t/make/bloodtable.app/Contents
    rm -rf "$t/make"; mkdir -p "$1" "$a/MacOS"
    printf '#include <stdio.h>\n#include <unistd.h>\nint main(int n, char **v) { (void)v; if (n < 2) sleep(60); puts("bloodtable %s"); }\n' "$2" > "$t/main.c"
    cc "$t/main.c" -o "$a/MacOS/bloodtable"
    sed "s/io\.github\.k11q\.bloodtable</$3</" Info.plist > "$a/Info.plist"
    plutil -insert CFBundleShortVersionString -string "$2" "$a/Info.plist"
    codesign --force --sign - "$t/make/bloodtable.app" 2>/dev/null
    ditto -c -k --keepParent "$t/make/bloodtable.app" "$1/bloodtable-macos-arm64.zip"
    sum "$1"
}
sum() { (cd "$1" && shasum -a 256 bloodtable-macos-arm64.zip > bloodtable-macos-arm64.zip.sha256); }
install() { BLOODTABLE_FROM="file://$1" BLOODTABLE_TO="$t/apps" sh install.sh > "$t/said" 2>&1; }
# has VERSION: that is installed, and nothing else was left behind.
has() {
    [ "$("$t/apps/bloodtable.app/Contents/MacOS/bloodtable" --version)" = "bloodtable $1" ] || wrong "not version $1"
    [ "$(ls -A "$t/apps")" = bloodtable.app ] || wrong "files were left behind"
}
wrong() { echo "install.sh: $now: $1"; cat "$t/said"; exit 1; }
# refuses FOLDER WORDS: it fails, says that, and version 1 is still there.
refuses() {
    if install "$1"; then wrong "it should fail"; fi
    grep -q "$2" "$t/said" || wrong "it should say: $2"
    has 1.0.0
}

id=io.github.k11q.bloodtable
release "$t/one" 1.0.0 $id
release "$t/two" 2.0.0 $id
now="new"; install "$t/one" || wrong "it failed"; has 1.0.0

now="nothing there"; refuses "$t/none" "could not be downloaded"
now="half a file"; cp -R "$t/two" "$t/half"; head -c 2000 "$t/two/bloodtable-macos-arm64.zip" > "$t/half/bloodtable-macos-arm64.zip"; refuses "$t/half" "damaged"
now="half with its checksum"; sum "$t/half"; refuses "$t/half" "unpacked"
now="no checksum"; cp -R "$t/two" "$t/unsummed"; : > "$t/unsummed/bloodtable-macos-arm64.zip.sha256"; refuses "$t/unsummed" "checksum"
now="another app"; release "$t/other" 2.0.0 com.example.other; refuses "$t/other" "damaged"
now="changed after it was signed"; mkdir "$t/changed"; ditto -x -k "$t/two/bloodtable-macos-arm64.zip" "$t/open"; echo '<!-- -->' >> "$t/open/bloodtable.app/Contents/Info.plist"
ditto -c -k --keepParent "$t/open/bloodtable.app" "$t/changed/bloodtable-macos-arm64.zip"; sum "$t/changed"; refuses "$t/changed" "damaged"
now="still open"; "$t/apps/bloodtable.app/Contents/MacOS/bloodtable" & running=$!; sleep 0.3; refuses "$t/two" "Quit bloodtable"; kill $running; wait $running 2>/dev/null || true
now="half a script"; head -c 3000 install.sh > "$t/half.sh"; BLOODTABLE_FROM="file://$t/two" BLOODTABLE_TO="$t/apps" sh "$t/half.sh" > "$t/said" 2>&1 || true; has 1.0.0

now="newer"; install "$t/two" || wrong "it failed"; has 2.0.0
now="an app of somebody else"; rm -rf "$t/apps/bloodtable.app"; ditto "$t/make/bloodtable.app" "$t/apps/bloodtable.app"
if install "$t/two"; then wrong "it should fail"; fi
grep -q "is another app" "$t/said" || wrong "it should say why"
now="a link"; rm -rf "$t/apps/bloodtable.app"; ln -s "$t/make/bloodtable.app" "$t/apps/bloodtable.app"
if install "$t/two"; then wrong "it should fail"; fi
[ -L "$t/apps/bloodtable.app" ] || wrong "the link is gone"
echo "install.sh is right."
