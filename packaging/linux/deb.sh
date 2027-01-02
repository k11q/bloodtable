#!/bin/bash
# Makes build/bloodtable-linux-x86_64.deb of a program that is built already: packaging/linux/deb.sh PROGRAM LIBRARY, which is libwgpu_native.so.
# Needs dpkg-dev and patchelf.
set -euo pipefail
program=$(realpath "$1"); library=$(realpath "$2")
cd "$(dirname "$0")/../.."
version=$(sed -n 's/^pub const VERSION: str = "\(.*\)"$/\1/p' app/shell/update.blood); [ -n "$version" ]
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
root=$work/root; lib=$root/usr/lib/bloodtable
install -Dm755 "$program" "$lib/bloodtable"
install -Dm644 "$library" "$lib/libwgpu_native.so"
# The linker wrote the folder of the builder into it.
patchelf --set-rpath '$ORIGIN' "$lib/bloodtable"
mkdir -p "$root/usr/bin"; ln -s ../lib/bloodtable/bloodtable "$root/usr/bin/bloodtable"
install -Dm644 packaging/linux/bloodtable.desktop "$root/usr/share/applications/bloodtable.desktop"
install -Dm644 packaging/linux/bloodtable.png "$root/usr/share/icons/hicolor/512x512/apps/bloodtable.png"
install -d "$root/usr/share/doc/bloodtable"
cat LICENSE THANKS.md > "$root/usr/share/doc/bloodtable/copyright"; chmod 644 "$root/usr/share/doc/bloodtable/copyright"
# dpkg-shlibdeps wants to run in the folder of a source package.
mkdir "$work/debian"; printf 'Source: bloodtable\n\nPackage: bloodtable\nArchitecture: amd64\n' > "$work/debian/control"
needs=$(cd "$work"; dpkg-shlibdeps -O --ignore-missing-info -l"$lib" -e"$lib/bloodtable" -e"$lib/libwgpu_native.so")
needs=${needs#shlibs:Depends=}; [ -n "$needs" ]
mkdir "$root/DEBIAN"
cat > "$root/DEBIAN/control" <<C
Package: bloodtable
Version: $version
Architecture: amd64
Maintainer: bloodtable <k11q@users.noreply.github.com>
Installed-Size: $(du -sk "$root/usr" | cut -f1)
Depends: $needs
Recommends: libvulkan1, mesa-vulkan-drivers, zenity, xdg-utils, libnotify-bin, gnome-keyring | kwalletd6 | libkf5wallet-bin | keepassxc
Section: database
Priority: optional
Homepage: https://github.com/k11q/bloodtable
Description: Native database client
 Shows the tables and rows of databases such as PostgreSQL, MySQL, SQLite,
 Redis and MongoDB, runs queries, and saves changes only after showing them.
C
mkdir -p build
dpkg-deb --build --root-owner-group "$root" build/bloodtable-linux-x86_64.deb
