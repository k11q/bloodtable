#!/bin/sh
# Fails if an image has anything but exactly the app at APP and a link to Applications: packaging/same.sh IMAGE APP
# bin/app asks this about what it made, and sign.sh about what GitHub made. Nothing in the image runs.
set -eu
at=$(mktemp -d)
disk=
# The device, because by its folder it sometimes stays attached without one.
trap '[ -z "$disk" ] || hdiutil detach -quiet "$disk" 2>/dev/null || hdiutil detach -quiet -force "$disk"; rmdir "$at"' EXIT
disk=$(hdiutil attach -readonly -nobrowse -noautoopen -mountpoint "$at" "$1" 2>/dev/null | awk '/^\/dev\// && !n++ { print $1 }')
[ -n "$disk" ]
app=$at/bloodtable.app
[ "$(ls -A "$at" | sort | tr '\n' ' ')" = "Applications bloodtable.app " ] || { echo "The image has something else in it:"; ls -lA "$at"; exit 1; } >&2
[ "$(readlink "$at/Applications")" = /Applications ]
files() { (cd "$1" && find . -exec stat -f '%Sp %Y %N' {} + | sort); }
[ "$(files "$app")" = "$(files "$2")" ]
diff -r "$app" "$2"
cdhash=$(codesign -dvvv "$2" 2>&1 | sed -n 's/^CDHash=//p')
codesign --verify --deep --strict -R="cdhash H\"$cdhash\"" "$app"
