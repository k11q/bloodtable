#!/bin/sh
# Writes what CHANGELOG.md says about the version of a tag, such as v0.1.0. Fails if the app has another version, or nothing is said.
set -eu
cd "$(dirname "$0")/.."
version=$(sed -n 's/^pub const VERSION: str = "\(.*\)"$/\1/p' app/shell/update.blood)
[ "${1:-}" = "v$version" ] || { echo "The tag is ${1:-missing}, but app/shell/update.blood says $version." >&2; exit 1; }
awk -v head="## $version" '$0 == head { on = 1; next } /^## / { on = 0 } on && NF { print; said = 1 } END { exit !said }' CHANGELOG.md || { echo "CHANGELOG.md has no lines below \"## $version\"." >&2; exit 1; }
