#!/bin/sh
set -eu
docker run --rm -v "$PWD/dist:/packages:ro" -v "$PWD/tests:/qa/tests:ro" -v "$PWD/assets:/qa/assets:ro" -w /qa debian:trixie-slim sh -ec '
export DEBIAN_FRONTEND=noninteractive
apt-get -qq update
apt-get -qy install --no-install-recommends /packages/nazorashi_*deb jq cage grim wtype xwayland mesa-vulkan-drivers curl desktop-file-utils fonts-dejavu-core libarchive-tools >/tmp/apt.log || { tail -25 /tmp/apt.log; exit 1; }
desktop-file-validate /usr/share/applications/io.github.nazorashi.Nazorashi.desktop
(cd /packages && sha256sum -c nazorashi_*deb.sha256)
for name in nazorashi nazorashi-transfer; do ldd -r "/usr/lib/nazorashi/$name"; done >/tmp/ldd
if grep -E "undefined symbol|not found" /tmp/ldd; then exit 1; fi
useradd -m player
code=0
runuser -u player -- /usr/bin/nazorashi-transfer 2>/dev/null || code=$?
test "$code" -eq 2
export LAUNCHER=/usr/bin/nazorashi ENGINE=/usr/bin/nazorashi-engine CATALOG=/usr/bin/nazorashi-catalog
runuser -u player -- sh tests/catalog.sh
runuser -u player -- sh tests/window.sh
dpkg --purge nazorashi
test ! -e /usr/bin/nazorashi
test ! -e /usr/bin/nazorashi-transfer
test ! -e /usr/lib/nazorashi
echo "Debian package installed, exercised and removed."
'
