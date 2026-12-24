#!/bin/sh
set -eu
docker run --rm -v "$PWD/dist:/packages:ro" -v "$PWD/tests:/qa/tests:ro" -v "$PWD/assets:/qa/assets:ro" -w /qa debian:trixie-slim sh -ec '
export DEBIAN_FRONTEND=noninteractive
apt-get -qq update
apt-get -qy install --no-install-recommends /packages/nazorashi_*deb xvfb xdotool xauth jq dbus-daemon dbus-bin desktop-file-utils fonts-dejavu-core libglib2.0-bin >/tmp/apt.log || { tail -25 /tmp/apt.log; exit 1; }
desktop-file-validate /usr/share/applications/io.github.nazorashi.Nazorashi.desktop
(cd /packages && sha256sum -c nazorashi_*deb.sha256)
for name in nazorashi nazorashi-transfer; do ldd -r "/usr/bin/$name"; done >/tmp/ldd
if grep -E "undefined symbol|not found" /tmp/ldd; then exit 1; fi
useradd -m player
code=0
runuser -u player -- /usr/bin/nazorashi-transfer 2>/dev/null || code=$?
test "$code" -eq 2
export LAUNCHER=/usr/bin/nazorashi ENGINE=/usr/bin/nazorashi-engine CATALOG=/usr/bin/nazorashi-catalog
runuser -u player -- sh tests/catalog.sh
runuser -u player -- xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/window.sh
runuser -u player -- xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/game-actions.sh
runuser -u player -- xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/desktop-features.sh
runuser -u player -- xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/discover.sh
runuser -u player -- xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/match.sh
runuser -u player -- xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/lifecycle.sh /usr
dpkg --purge nazorashi
test ! -e /usr/bin/nazorashi
test ! -e /usr/bin/nazorashi-transfer
echo "Debian package installed, exercised and removed."
'
