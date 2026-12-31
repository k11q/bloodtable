#!/bin/sh
# Installs or updates bloodtable from its newest release on GitHub, for this user, without sudo:
#   curl -fsSL https://raw.githubusercontent.com/k11q/bloodtable/main/packaging/install.sh | sh
# BLOODTABLE_TO is another folder for the app, and BLOODTABLE_FROM another address of the release.
set -eu

ID=io.github.k11q.bloodtable
ZIP=bloodtable-macos-arm64.zip

stop() { echo "bloodtable was not installed. $1" >&2; exit 1; }
id_of() { plutil -extract CFBundleIdentifier raw -o - "$1/Contents/Info.plist" 2>/dev/null || true; }

# Whatever happens, an app that was there is there afterwards.
clean() {
    if [ -d "$work/old.app" ] && [ ! -e "$app" ]; then mv "$work/old.app" "$app" || { echo "The app that you had is in $work/old.app." >&2; return; }; fi
    rm -rf "$work"
}

# The last line starts everything, so half of this script does nothing.
main() {
    [ "$(uname -s)" = Darwin ] || stop "It is an app for macOS."
    [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = 1 ] || stop "It needs a Mac with Apple silicon."
    [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 15 ] || stop "It needs macOS 15 or newer."

    if [ -n "${BLOODTABLE_TO:-}" ]; then folder=$BLOODTABLE_TO
    elif [ -d "$HOME/Applications/bloodtable.app" ] && [ ! -e /Applications/bloodtable.app ]; then folder=$HOME/Applications
    elif [ -w /Applications ]; then folder=/Applications
    else folder=$HOME/Applications; fi
    app=$folder/bloodtable.app
    if [ -z "${BLOODTABLE_TO:-}" ] && [ -d /opt/homebrew/Caskroom/bloodtable ]; then stop "Homebrew installed the one that you have. Update it with: brew upgrade bloodtable"; fi
    if [ -L "$app" ]; then stop "$app is a link to another place. Update it there, or remove the link."; fi
    if [ -e "$app" ] && [ "$(id_of "$app")" != "$ID" ]; then stop "$app is another app."; fi
    if ps -axo comm= | grep -Fxq "$app/Contents/MacOS/bloodtable"; then stop "Quit bloodtable first, then try again."; fi

    mkdir -p "$folder" || stop "The folder $folder could not be made."
    # Beside the app, so that it only has to be renamed.
    work=$(mktemp -d "$folder/.bloodtable.XXXXXX") || stop "Nothing can be written to $folder."
    trap clean EXIT
    trap 'exit 1' HUP INT TERM

    if [ -n "${BLOODTABLE_FROM:-}" ]; then from=$BLOODTABLE_FROM; only='=https,http,file'
    else from=https://github.com/k11q/bloodtable/releases/latest/download; only='=https'; fi
    echo "Downloading bloodtable..."
    for name in "$ZIP.sha256" "$ZIP"; do
        curl -fsSL --proto "$only" --retry 2 --connect-timeout 20 -o "$work/$name" "$from/$name" || stop "$from/$name could not be downloaded."
    done
    wanted=$(cut -d' ' -f1 "$work/$ZIP.sha256")
    [ ${#wanted} = 64 ] || stop "The checksum of the release is damaged."
    [ "$(shasum -a 256 "$work/$ZIP" | cut -d' ' -f1)" = "$wanted" ] || stop "The download is damaged, or a release came out just now. Try again."

    ditto -x -k "$work/$ZIP" "$work/new" 2>/dev/null || stop "The download could not be unpacked."
    new=$work/new/bloodtable.app
    codesign --verify --deep --strict -R="identifier \"$ID\"" "$new" 2>/dev/null || stop "The app in the download is damaged."
    version=$(plutil -extract CFBundleShortVersionString raw -o - "$new/Contents/Info.plist") || stop "The app in the download has no version."
    [ "$("$new/Contents/MacOS/bloodtable" --version 2>/dev/null)" = "bloodtable $version" ] || stop "The app does not start on this Mac."

    if [ -e "$app" ]; then
        had=yes
        mv "$app" "$work/old.app" || stop "$app could not be replaced."
    fi
    mv "$new" "$app" || stop "Nothing can be written to $app."
    echo "Installed bloodtable $version in $folder."
    if [ -n "${had:-}" ]; then echo "macOS asks once for each saved password that the new version reads. Choose \"Always Allow\"."; fi
}

main
