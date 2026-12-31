#!/bin/sh
# Tests what happens to saved passwords in an update, with a Keychain of its own in another home folder. `check.sh` runs it.
set -eu
cd "$(dirname "$0")/.."
t=$(cd "$(mktemp -d)" && pwd -P)
trap 'security delete-keychain "$t/Library/Keychains/test.keychain-db" 2>/dev/null || true; rm -rf "$t"' EXIT
export HOME="$t"
mkdir -p "$t/Library/Keychains" "$t/Library/Preferences"
keys=$t/Library/Keychains/test.keychain-db
security create-keychain -p test "$keys"
security default-keychain -s "$keys"
security list-keychains -s "$keys"
case $(security default-keychain) in *"$t"*) ;; *) echo "This Mac did not make another Keychain, so nothing was tested."; exit 1;; esac
security unlock-keychain -p test "$keys"

for v in one two three; do
    ${BLOOD_CC:-cc} -std=c23 -fobjc-arc "-DVERSION=\"$v\"" tools/keychain.m -framework AppKit -framework Security -o "$t/$v"
    codesign --force --sign - "$t/$v" 2>/dev/null
done
# is WANTED COMMAND...
is() { wanted=$1; shift; got=$("$@" || true); [ "$got" = "$wanted" ] || { echo "keychain: $(basename "$1") $2 $3 gave \"$got\", not \"$wanted\""; exit 1; }; }

"$t/one" set a first; "$t/one" set a/ssh second
is first "$t/one" get a; is "refused by two" "$t/two" get a
is 2 "$t/one" give "$t/two"
is first "$t/two" get a; is second "$t/two" get a/ssh
is "refused by one" "$t/one" get a; is "refused by three" "$t/three" get a
is 2 "$t/two" give "$t/three"; is first "$t/three" get a
# What a version cannot read stays as it is, and so does everything if the new one does not start or does not know what to do.
is 0 "$t/one" give "$t/two"; is first "$t/three" get a
is "2 failed" "$t/three" give "$t/none"; is "2 failed" "$t/three" give /usr/bin/false; is first "$t/three" get a
[ "$(security dump-keychain "$keys" | grep -c '"svce"<blob>="bloodtable"')" = 2 ] || { echo "keychain: copies were left behind"; exit 1; }
# An update that was cut off between two steps left a copy.
"$t/three" set "b (update)" third; is 3 "$t/three" give "$t/two"; is third "$t/two" get b
"$t/two" set "b (update)" old; is 3 "$t/two" give "$t/three"; is third "$t/three" get b; is "refused by three" "$t/three" get "b (update)"
# Another version can remove it, although it cannot read it.
"$t/one" forget a; is "refused by three" "$t/three" get a
echo "Passwords stay where they are in an update."
