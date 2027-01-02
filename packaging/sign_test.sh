#!/bin/sh
# Tests sign.sh with a repository, a release and a key that are only for this. Nothing here asks GitHub or a Keychain. `check.sh` runs it.
set -eu
cd "$(dirname "$0")"
here=$PWD
t=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$t"' EXIT
swiftc -suppress-warnings -O sign.swift -o "$t/sign"
export BLOODTABLE_SIGN="$t/sign --test" T="$t"
key=$("$t/sign" --test public)

mkdir -p "$t/bin" "$t/repo/app/shell" "$t/repo/packaging" "$t/draft"
cp sign.sh notes.sh same.sh "$t/repo/packaging/"
printf 'pub const VERSION: str = "1.2.0"\n' > "$t/repo/app/shell/update.blood"
printf '## 1.2.0\n\n- New\n' > "$t/repo/CHANGELOG.md"
cd "$t/repo"
git init -q; git config user.name test; git config user.email test@example.com; git add .; git commit -qm "The release"; git tag v1.2.0

# In the place of GitHub's tool. The draft is a folder.
cat > "$t/bin/gh" <<'S'
#!/bin/sh
case "$1 $2" in
    "api repos/k11q/bloodtable/commits/v1.2.0") cat "$T/commit";;
    "release view") cat "$T/is-draft";;
    "release download") while [ "$1" != --dir ]; do shift; done; cp "$T"/draft/* "$2";;
    "release upload") cp "$4" "$T/uploaded";;
    "release edit") echo "$*" > "$T/published";;
    *) exit 1;;
esac
S
# Busy once if there is a file `busy`.
cat > "$t/bin/hdiutil" <<'S'
#!/bin/sh
if [ "$1" = attach ] && [ -e "$T/busy" ]; then rm "$T/busy"; echo "Resource busy" >&2; exit 1; fi
exec /usr/bin/hdiutil "$@"
S
chmod +x "$t/bin/gh" "$t/bin/hdiutil"
export PATH="$t/bin:$PATH"

# draft VERSION BUNDLE_ID KEY OPTIONS
draft() {
    a=$t/make/bloodtable.app/Contents
    rm -rf "$t/make"; mkdir -p "$a/MacOS"
    printf '#include <stdio.h>\nint main(void) { puts("%s"); }\n' "$3" > "$t/main.c"
    cc "$t/main.c" -o "$a/MacOS/bloodtable"
    sed "s/io\.github\.k11q\.bloodtable</$2</" "$here/Info.plist" > "$a/Info.plist"
    plutil -insert CFBundleShortVersionString -string "$1" "$a/Info.plist"
    codesign --force --sign - --options "$4" "$t/make/bloodtable.app" 2>/dev/null
    ditto -c -k --keepParent "$t/make/bloodtable.app" "$t/draft/bloodtable-macos-arm64.zip"
    (cd "$t/draft" && shasum -a 256 bloodtable-macos-arm64.zip > bloodtable-macos-arm64.zip.sha256)
    image
    git rev-parse HEAD > "$t/commit"; echo true > "$t/is-draft"
}
# The image of what is in $t/make, which a test can change before.
image() {
    ln -sfn /Applications "$t/make/Applications"
    hdiutil create -quiet -ov -fs APFS -volname bloodtable -srcfolder "$t/make" -format ULMO "$t/draft/bloodtable-macos-arm64.dmg"
    (cd "$t/draft" && shasum -a 256 bloodtable-macos-arm64.dmg > bloodtable-macos-arm64.dmg.sha256)
}
sign() { rm -f "$t/uploaded" "$t/published"; echo "$1" | packaging/sign.sh v1.2.0 > "$t/said" 2>&1; }
wrong() { echo "sign.sh: $1"; cat "$t/said"; exit 1; }
# refuses WORDS [TYPED]: nothing is uploaded or published, and it says that.
refuses() {
    if sign "${2:-1.2.0}"; then wrong "it should fail with: $1"; fi
    grep -q "$1" "$t/said" || wrong "it should say: $1"
    [ ! -e "$t/uploaded" ] && [ ! -e "$t/published" ] || wrong "it went on after: $1"
}
id=io.github.k11q.bloodtable
good() { draft 1.2.0 $id "$key" runtime; }

good; sign 1.2.0 || wrong "it failed"
[ -e "$t/published" ] || wrong "it was not published"
hash=$(codesign -dvvv "$t/make/bloodtable.app" 2>&1 | sed -n 's/^CDHash=//p')
printf 'bloodtable update 1\nversion 1.2.0\nsha256 %s\nsize %s\ncdhash %s\n' "$(shasum -a 256 "$t/draft/bloodtable-macos-arm64.zip" | cut -d' ' -f1)" "$(stat -f %z "$t/draft/bloodtable-macos-arm64.zip")" "$hash" > "$t/wanted"
head -5 "$t/uploaded" | cmp -s - "$t/wanted" || wrong "it signed something else"
# Each signature is another one. The tests of the app check that it takes them.
tail -1 "$t/uploaded" | grep -qE '^signature [0-9a-f]{128}$' && [ "$(wc -l < "$t/uploaded")" -eq 6 ] || wrong "there is no signature"

good; touch "$t/busy"; sign 1.2.0 || wrong "it gave up on an image that was busy once"
[ ! -e "$t/busy" ] || wrong "it did not open the image"

refuses "typed something else" no
echo false > "$t/is-draft"; refuses "no draft"
good; echo 0000 > "$t/commit"; refuses "another commit on GitHub"
good; echo x >> "$t/draft/bloodtable-macos-arm64.zip"; refuses "checksum is wrong"
draft 1.1.0 $id "$key" runtime; refuses "another version"
draft 1.2.0 com.example.other "$key" runtime; refuses "damaged"
draft 1.2.0 $id "NO KEY YET" runtime; refuses "does not know this key"
draft 1.2.0 $id "$key" library; refuses "no hardened runtime"
good; echo 0000 > "$t/draft/bloodtable-macos-arm64.dmg.sha256"; refuses "checksum of the image is wrong"
other="app in the image is not the one in the zip"
good; echo x > "$t/draft/bloodtable-macos-arm64.dmg"
(cd "$t/draft" && shasum -a 256 bloodtable-macos-arm64.dmg > bloodtable-macos-arm64.dmg.sha256); refuses "image cannot be opened"
good; echo x > "$t/make/Read me"; image; refuses "$other"
good; ln -sfn /tmp "$t/make/Applications"; rm "$t/draft/bloodtable-macos-arm64.dmg"
hdiutil create -quiet -fs APFS -srcfolder "$t/make" -format ULMO "$t/draft/bloodtable-macos-arm64.dmg"
(cd "$t/draft" && shasum -a 256 bloodtable-macos-arm64.dmg > bloodtable-macos-arm64.dmg.sha256); refuses "$other"
good; echo x > "$t/make/bloodtable.app/Contents/new"; image; refuses "$other"
good; chmod -x "$t/make/bloodtable.app/Contents/MacOS/bloodtable"; image; refuses "$other"
# An app that is whole by itself, but another one.
good; codesign --force --sign - --options runtime,library "$t/make/bloodtable.app" 2>/dev/null; image; refuses "$other"
good; echo x > new; refuses "not committed"; rm new
git commit -q --allow-empty -m "Later"; git rev-parse HEAD > "$t/commit"; refuses "not what is checked out"
echo "sign.sh is right."
