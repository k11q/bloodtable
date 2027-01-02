#!/bin/sh
# Fails if an image has anything but exactly the app at APP and a link to Applications: packaging/same.sh IMAGE APP
# bin/app asks this about what it made, and sign.sh about what GitHub made. Nothing in the image runs.
set -eu
at=$(mktemp -d)
disk=
# The device, because by its folder it sometimes stays attached without one.
trap '[ -z "$disk" ] || hdiutil detach -quiet "$disk" 2>/dev/null || hdiutil detach -quiet -force "$disk"; rmdir "$at"' EXIT
# On GitHub's machines it is sometimes busy for a moment.
for try in 1 2 3; do
    said=$(hdiutil attach -readonly -nobrowse -noautoopen -mountpoint "$at" "$1" 2>&1) || true
    disk=$(echo "$said" | awk '/^\/dev\// && !n++ { print $1 }')
    [ -z "$disk" ] || break
    sleep $try
done
[ -n "$disk" ] || { echo "The image cannot be opened: $said" >&2; exit 1; }
app=$at/bloodtable.app
[ "$(ls -A "$at" | sort | tr '\n' ' ')" = "Applications bloodtable.app " ] || { echo "The image has something else in it:"; ls -lA "$at"; exit 1; } >&2
[ "$(readlink "$at/Applications")" = /Applications ] || { echo "The link in the image goes somewhere else." >&2; exit 1; }
files() { (cd "$1" && find . -exec stat -f '%Sp %Y %N' {} + | sort); }
[ "$(files "$app")" = "$(files "$2")" ] || { echo "The files in the image have other names or permissions." >&2; exit 1; }
diff -r "$app" "$2"
cdhash=$(codesign -dvvv "$2" 2>&1 | sed -n 's/^CDHash=//p')
codesign --verify --deep --strict -R="cdhash H\"$cdhash\"" "$app"
