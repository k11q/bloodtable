#!/bin/bash
# Makes build/bloodtable-linux-x86_64 as .deb, .rpm, .AppImage and .tar.gz of a program that is built already: packaging/linux/packages.sh PROGRAM LIBRARY,
# which is libwgpu_native.so. Needs dpkg-dev, rpm, squashfs-tools, patchelf and curl.
set -euo pipefail
program=$(realpath "$1"); library=$(realpath "$2")
cd "$(dirname "$0")/../.."
version=$(sed -n 's/^pub const VERSION: str = "\(.*\)"$/\1/p' app/shell/update.blood); [ -n "$version" ]
file=$PWD/build/bloodtable-linux-x86_64; mkdir -p build
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT

# What all of them have. By LICENSES.txt, the program knows that it is from a release: see `LICENSES` in app/shell/update.blood.
folder=$work/bloodtable
install -Dm755 "$program" "$folder/bloodtable"
install -m644 "$library" packaging/linux/bloodtable.desktop packaging/linux/bloodtable.png "$folder"
# The linker wrote the folder of the builder into it.
patchelf --set-rpath '$ORIGIN' "$folder/bloodtable"
cat LICENSE THANKS.md > "$folder/LICENSES.txt"; chmod 644 "$folder/LICENSES.txt"
tar -C "$work" --owner=0 --group=0 -cf - bloodtable | gzip -9 > "$file.tar.gz"

# All that it loads is on every desktop, such as GTK's FreeType, HarfBuzz and SQLite, or has to fit the system: glibc, Wayland, X11 and the graphics drivers.
# So only the library that no system has comes along.
image=$work/image; cp -r "$folder" "$image"
ln -s bloodtable "$image/AppRun"; ln -s bloodtable.png "$image/.DirIcon"
cat packaging/linux/runtime_licenses.txt /usr/share/common-licenses/LGPL-2.1 >> "$image/LICENSES.txt"
curl -fsSL --retry 3 -o "$work/runtime" https://github.com/AppImage/type2-runtime/releases/download/20251108/runtime-x86_64
echo "2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d  $work/runtime" | sha256sum -c
mksquashfs "$image" "$work/squashfs" -quiet -no-progress -root-owned -b 1M -comp zstd -Xcompression-level 22
cat "$work/runtime" "$work/squashfs" > "$file.AppImage"; chmod 755 "$file.AppImage"

root=$work/root; lib=$root/usr/lib/bloodtable
install -Dm755 "$folder/bloodtable" "$lib/bloodtable"
install -Dm644 "$folder/libwgpu_native.so" "$lib/libwgpu_native.so"
mkdir -p "$root/usr/bin"; ln -s ../lib/bloodtable/bloodtable "$root/usr/bin/bloodtable"
install -Dm644 "$folder/bloodtable.desktop" "$root/usr/share/applications/bloodtable.desktop"
install -Dm644 "$folder/bloodtable.png" "$root/usr/share/icons/hicolor/512x512/apps/bloodtable.png"
install -Dm644 "$folder/LICENSES.txt" "$root/usr/share/doc/bloodtable/copyright"
about=' Shows the tables and rows of databases such as PostgreSQL, MySQL, SQLite,
 Redis and MongoDB, runs queries, and saves changes only after showing them.'

# It finds what a file needs only if that may be run. It would also strip the program, and offer the library to other packages.
cat > "$work/bloodtable.spec" <<SPEC
%global debug_package %{nil}
%global _build_id_links none
%global __os_install_post %{nil}
%global __provides_exclude ^libwgpu_native
%global __requires_exclude ^libwgpu_native
%global _binary_payload w19.zstdio
Name: bloodtable
Version: $version
Release: 1
Summary: Native database client
License: MIT AND ISC
URL: https://github.com/k11q/bloodtable
Requires: hicolor-icon-theme
Recommends: vulkan-loader, mesa-vulkan-drivers, zenity, xdg-utils, libnotify, (gnome-keyring or kf6-kwallet or keepassxc)
%description
$about
%install
cp -a "$root/usr" %{buildroot}
chmod 755 %{buildroot}/usr/lib/bloodtable/libwgpu_native.so
%files
%defattr(-,root,root)
/usr/bin/bloodtable
/usr/lib/bloodtable
/usr/share/applications/bloodtable.desktop
/usr/share/icons/hicolor/512x512/apps/bloodtable.png
/usr/share/doc/bloodtable
SPEC
rpmbuild -bb --quiet --target x86_64 --define "_topdir $work/rpm" "$work/bloodtable.spec"
cp "$work/rpm/RPMS/x86_64/bloodtable-$version-1.x86_64.rpm" "$file.rpm"

# dpkg-shlibdeps wants to run in the folder of a source package.
mkdir "$work/debian" "$root/DEBIAN"; printf 'Source: bloodtable\n\nPackage: bloodtable\nArchitecture: amd64\n' > "$work/debian/control"
needs=$(cd "$work"; dpkg-shlibdeps -O --ignore-missing-info -l"$lib" -e"$lib/bloodtable" -e"$lib/libwgpu_native.so")
needs=${needs#shlibs:Depends=}; [ -n "$needs" ]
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
$about
C
dpkg-deb --build --root-owner-group "$root" "$file.deb"
