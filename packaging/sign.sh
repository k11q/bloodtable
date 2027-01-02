#!/bin/sh
# Signs updates on the Mac of the maintainer. The key stays in the Keychain there, and GitHub never sees it.
#   packaging/sign.sh key       makes the key once, and prints the public one for KEY in app/shell/update.blood
#   packaging/sign.sh v0.1.0    checks the draft that GitHub made from this tag, signs it, and publishes it
set -eu
cd "$(dirname "$0")/.."
REPO=k11q/bloodtable
ID=io.github.k11q.bloodtable
ZIP=bloodtable-macos-arm64.zip
IMAGE=bloodtable-macos-arm64.dmg
MANIFEST=bloodtable-update.txt

stop() { echo "Nothing was signed or published. $1" >&2; exit 1; }
# The tests put another one here, which has no real key.
sign=${BLOODTABLE_SIGN:-build/sign}
if [ -z "${BLOODTABLE_SIGN:-}" ] && { [ ! -x "$sign" ] || [ packaging/sign.swift -nt "$sign" ]; }; then mkdir -p build; swiftc -suppress-warnings -O packaging/sign.swift -o "$sign"; fi

case "${1:-}" in
    key) $sign make; echo "Put this into KEY in app/shell/update.blood. Then open Keychain Access, show the password of \"bloodtable update key\", and keep a copy in a safe place." >&2; exit;;
    v*) tag=$1;;
    *) echo "usage: $0 key | TAG" >&2; exit 2;;
esac

packaging/notes.sh "$tag" > /dev/null || stop "The version here is another one."
version=${tag#v}
[ -z "$(git status --porcelain)" ] || stop "There are changes here that are not committed."
commit=$(git rev-parse HEAD)
[ "$(git rev-parse "$tag^{commit}" 2>/dev/null)" = "$commit" ] || stop "$tag is not what is checked out here."
[ "$(gh api "repos/$REPO/commits/$tag" --jq .sha)" = "$commit" ] || stop "$tag is another commit on GitHub."
[ "$(gh release view "$tag" --repo "$REPO" --json isDraft --jq .isDraft)" = true ] || stop "There is no draft for $tag."

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
gh release download "$tag" --repo "$REPO" --dir "$work" --pattern "$ZIP" --pattern "$ZIP.sha256" --pattern "$IMAGE" --pattern "$IMAGE.sha256" || stop "The draft could not be downloaded."
sum=$(shasum -a 256 "$work/$ZIP" | cut -d' ' -f1)
[ "$(cut -d' ' -f1 "$work/$ZIP.sha256")" = "$sum" ] || stop "The checksum is wrong."
ditto -x -k "$work/$ZIP" "$work/new" || stop "The zip could not be unpacked."
app=$work/new/bloodtable.app
# Nothing of the download runs here.
codesign --verify --deep --strict -R="identifier \"$ID\"" "$app" || stop "The app is damaged."
about=$(codesign -dvvv "$app" 2>&1)
echo "$about" | grep -q '^CodeDirectory .*flags=0x10002(adhoc,runtime)' || stop "The app has no hardened runtime."
[ "$(plutil -extract CFBundleShortVersionString raw -o - "$app/Contents/Info.plist")" = "$version" ] || stop "The app has another version."
public=$($sign public)
grep -q "$public" "$app/Contents/MacOS/bloodtable" || stop "The app does not know this key, so it could never be updated."
cdhash=$(echo "$about" | sed -n 's/^CDHash=//p')
[ "$(cut -d' ' -f1 "$work/$IMAGE.sha256")" = "$(shasum -a 256 "$work/$IMAGE" | cut -d' ' -f1)" ] || stop "The checksum of the image is wrong."
packaging/same.sh "$work/$IMAGE" "$app" || stop "The app in the image is not the one in the zip."

printf 'bloodtable update 1\nversion %s\nsha256 %s\nsize %s\ncdhash %s\n' "$version" "$sum" "$(stat -f %z "$work/$ZIP")" "$cdhash" > "$work/$MANIFEST"
echo "Commit $commit: $(git log -1 --format=%s)"
cat "$work/$MANIFEST"
echo
printf 'Everybody who has the app will be offered this. Type %s to sign and publish it: ' "$version"
read -r said || said=
[ "$said" = "$version" ] || stop "You typed something else."
echo "macOS asks for the password of this Mac now. Choose Allow, and not Always Allow."
signature=$($sign file "$work/$MANIFEST") || stop "The key was not used."
echo "signature $signature" >> "$work/$MANIFEST"
gh release upload "$tag" "$work/$MANIFEST" --repo "$REPO" --clobber || stop "The signature could not be uploaded."
gh release edit "$tag" --repo "$REPO" --draft=false || { echo "The signature is there, but the release is still a draft. Run this again." >&2; exit 1; }
echo "Published bloodtable $version."
