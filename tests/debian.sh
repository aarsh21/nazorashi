#!/bin/sh
set -eu
docker run --rm -v "$PWD/dist:/packages:ro" -v "$PWD/tests:/qa/tests:ro" -v "$PWD/assets:/qa/assets:ro" -w /qa debian:trixie-slim sh -ec '
export DEBIAN_FRONTEND=noninteractive
apt-get -qq update
apt-get -qy install --no-install-recommends /packages/nozarashi_*deb jq cage grim wtype xwayland mesa-vulkan-drivers curl desktop-file-utils fonts-dejavu-core libarchive-tools >/tmp/apt.log || { tail -25 /tmp/apt.log; exit 1; }
desktop-file-validate /usr/share/applications/io.github.aarsh21.Nozarashi.desktop
(cd /packages && sha256sum -c nozarashi_*deb.sha256)
for name in nozarashi nozarashi-transfer; do ldd -r "/usr/lib/nozarashi/$name"; done >/tmp/ldd
if grep -E "undefined symbol|not found" /tmp/ldd; then exit 1; fi
useradd -m player
code=0
runuser -u player -- /usr/bin/nozarashi-transfer 2>/dev/null || code=$?
test "$code" -eq 2
export LAUNCHER=/usr/bin/nozarashi ENGINE=/usr/bin/nozarashi-engine CATALOG=/usr/bin/nozarashi-catalog
runuser -u player -- sh tests/catalog.sh
runuser -u player -- sh tests/window.sh
dpkg --purge nozarashi
test ! -e /usr/bin/nozarashi
test ! -e /usr/bin/nozarashi-transfer
test ! -e /usr/lib/nozarashi
echo "Debian package installed, exercised and removed."
'
