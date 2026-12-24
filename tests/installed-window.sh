#!/bin/sh
set -eu
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
prefix="$stage/Installed Games"
make install-files PREFIX="$prefix"
export LAUNCHER="$prefix/bin/nazorashi" ENGINE="$prefix/bin/nazorashi-engine" CATALOG="$prefix/bin/nazorashi-catalog"
export XDG_DATA_DIRS="$prefix/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
sh tests/catalog.sh
xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/window.sh
xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/discover.sh
xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/lifecycle.sh "$prefix"
make uninstall PREFIX="$prefix"
