#!/bin/bash
# In an empty Ubuntu or Fedora, as root: installs the package in /build, starts it, and removes it again. Then it starts the AppImage and the .tar.gz, which
# find the libraries that the package asked for. CI calls this in a container.
set -euo pipefail
. /etc/os-release
export DEBIAN_FRONTEND=noninteractive HOME=/root DISPLAY=:9
file=/build/bloodtable-linux-x86_64; out=/build/linux; log=$out/install-$ID.log
quiet() { "$@" > "$log" 2>&1 || { tail -30 "$log"; exit 1; }; }
if [ "$ID" = ubuntu ]; then
    quiet apt-get update -q
    quiet apt-get install -yq $file.deb
    version=$(dpkg-query -f '${Version}' -W bloodtable); dpkg -L bloodtable > /tmp/files
    quiet apt-get install -yq --no-install-recommends xvfb imagemagick desktop-file-utils
else
    quiet dnf install -y $file.rpm
    version=$(rpm -q --qf '%{VERSION}' bloodtable); rpm -ql bloodtable > /tmp/files
    quiet dnf install -y --setopt=install_weak_deps=False xorg-x11-server-Xvfb ImageMagick desktop-file-utils tar gzip diffutils findutils
fi
# starts NAME COMMAND...: it says its version, and shows something.
starts() {
    name=$1-$ID; shift
    [ "$("$@" --version)" = "bloodtable $version" ]
    setsid "$@" > "$out/$name.log" 2>&1 & p=$!
    sleep 15
    import -window root "$out/$name.png"
    kill -0 $p || { cat "$out/$name.log"; exit 1; }
    [ "$(identify -format %k "$out/$name.png")" -gt 50 ] || { echo "The window of $name is empty"; cat "$out/$name.log"; exit 1; }
    kill -- -$p; wait $p || true
}
desktop-file-validate /usr/share/applications/bloodtable.desktop
if ldd /usr/lib/bloodtable/* | grep 'not found'; then exit 1; fi
mkdir -p /root/.config/bloodtable; echo '{"version": 1, "connections": []}' > /root/.config/bloodtable/connections.json
Xvfb :9 -screen 0 1280x800x24 > /dev/null 2>&1 & sleep 2
starts package bloodtable
tar -C /root -xf $file.tar.gz
cmp /usr/lib/bloodtable/bloodtable /root/bloodtable/bloodtable

find /root/.config/bloodtable -type f | sort > /tmp/before
# Folders of the system stay.
while read -r f; do [ -d "$f" ] && [[ $f != *bloodtable* ]] || echo "$f"; done < /tmp/files > /tmp/own
if [ "$ID" = ubuntu ]; then quiet apt-get purge -yq bloodtable; else quiet rpm -e bloodtable; fi
while read -r f; do [ ! -e "$f" ] && [ ! -L "$f" ] || { echo "$f is still there"; exit 1; }; done < /tmp/own
find /root/.config/bloodtable -type f | sort | diff /tmp/before -

starts folder /root/bloodtable/bloodtable
starts appimage $file.AppImage --appimage-extract-and-run
echo "$PRETTY_NAME: installed, started and removed, and started without installing"
