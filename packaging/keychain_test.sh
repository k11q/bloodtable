#!/bin/sh
# Tests what another version of the app can do with saved passwords, with a Keychain of its own in another home folder. `check.sh` runs it.
set -eu
cd "$(dirname "$0")/.."
. tools/env.sh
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

for v in one two; do
    ${BLOOD_CC:-cc} -std=c23 -fobjc-arc "-DVERSION=\"$v\"" tools/keychain.m -framework AppKit -framework Security -framework UserNotifications -o "$t/$v"
    codesign --force --sign - "$t/$v" 2>/dev/null
done
# is WANTED COMMAND...
is() { wanted=$1; shift; got=$("$@" || true); [ "$got" = "$wanted" ] || { echo "keychain: $(basename "$1") $2 $3 gave \"$got\", not \"$wanted\""; exit 1; }; }

"$t/one" set a first
# macOS would ask the user, which it may not do here.
is first "$t/one" get a; is "refused by two" "$t/two" get a
# It can still remove it, so that a removed connection leaves nothing behind.
"$t/two" forget a; is "refused by one" "$t/one" get a
echo "Another version cannot read a password, but can remove it."
