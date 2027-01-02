#!/bin/bash
# In an empty Ubuntu, as root: installs /build/bloodtable-linux-x86_64.deb, starts it, and removes it again. CI calls this in a container.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive HOME=/root
apt-get update -q > /dev/null
apt-get install -yq /build/bloodtable-linux-x86_64.deb > /build/linux/install.log 2>&1 || { tail -30 /build/linux/install.log; exit 1; }
apt-get install -yq --no-install-recommends xvfb imagemagick desktop-file-utils > /dev/null 2>&1
desktop-file-validate /usr/share/applications/bloodtable.desktop
if ldd /usr/lib/bloodtable/* | grep 'not found'; then exit 1; fi
[ "$(bloodtable --version)" = "bloodtable $(dpkg-query -f '${Version}' -W bloodtable)" ]
mkdir -p /root/.config/bloodtable; echo '{"version": 1, "connections": []}' > /root/.config/bloodtable/connections.json
Xvfb :9 -screen 0 1280x800x24 > /dev/null 2>&1 & sleep 2
DISPLAY=:9 bloodtable > /build/linux/package.log 2>&1 & p=$!
sleep 15
DISPLAY=:9 import -window root /build/linux/package.png
kill -0 $p || { cat /build/linux/package.log; exit 1; }
[ "$(identify -format %k /build/linux/package.png)" -gt 50 ] || { echo "The window is empty"; cat /build/linux/package.log; exit 1; }
kill $p
find /root/.config/bloodtable -type f | sort > /tmp/before
dpkg -L bloodtable | while read -r f; do [ -d "$f" ] || echo "$f"; done > /tmp/files; echo /usr/lib/bloodtable >> /tmp/files
apt-get purge -yq bloodtable > /dev/null 2>&1
while read -r f; do [ ! -e "$f" ] && [ ! -L "$f" ] || { echo "$f is still there"; exit 1; }; done < /tmp/files
find /root/.config/bloodtable -type f | sort | diff /tmp/before -
echo "Installed, started and removed"
