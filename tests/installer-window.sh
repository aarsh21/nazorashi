#!/bin/sh
set -eu
root=$(mktemp -d)
export HOME="$root" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache"
export NAZORASHI_OFFLINE=1 GDK_BACKEND=x11 GSK_RENDERER=cairo GSETTINGS_BACKEND=memory GTK_A11Y=none G_DEBUG=fatal-criticals
export WINEDEBUG=-all WINEDLLOVERRIDES='mscoree,mshtml='
prefix="$root/data/nazorashi/prefixes/fixture"
pack="$root/Fixture [FitGirl Repack]"
game="$prefix/drive_c/Test Game"
mkdir -p "$pack"
cp build/windows-test/setup.exe "$pack/setup.exe"
cp build/windows-test/setup.exe "$pack/data.bin"
build/nazorashi >"$root/log" 2>&1 &
pid=$!
cleanup() {
    kill "$pid" 2>/dev/null || true
    cat "$root/log"
    if test -d "$prefix"; then WINEPREFIX="$prefix" wineserver -w || true; fi
    rm -rf -- "$root"
}
trap cleanup EXIT
window=$(timeout 15 xdotool search --sync --onlyvisible --pid "$pid" --name 'Nazorashi' | head -1)
test -n "$window"
xdotool windowfocus "$window"
activate() {
    gdbus call --session --dest io.github.nazorashi.Nazorashi --object-path /io/github/nazorashi/Nazorashi --method org.gtk.Actions.Activate "$1" '[]' '{}' >/dev/null
}
choose() {
    chooser=$(timeout 10 xdotool search --sync --onlyvisible --name "$1" | head -1)
    test -n "$chooser"
    xdotool windowfocus "$chooser"
    sleep 0.5
    xdotool key ctrl+l
    sleep 0.3
    xdotool type --clearmodifiers --delay 4 "$2"
    sleep 0.4
    xdotool key Return
    sleep 1
}
sleep 0.5
xdotool key ctrl+o
choose 'Choose an installer' "$pack/setup.exe"
activate run
timeout 60 sh -c 'until test -s "$1"; do sleep 0.2; done' sh "$game/play.exe"
cmp "$pack/data.bin" "$game/play.exe"
timeout 30 sh -c 'until test -s "$1"; do sleep 0.2; done' sh "$root/data/nazorashi/library.json"
sleep 1
test ! -e "$game/played.txt"
build/nazorashi-engine list | jq -e --arg prefix "$prefix" --arg path "$game/play.exe" 'length == 1 and .[0].prefix == $prefix and .[0].path == $path and .[0].title == "Fixture" and .[0].source == "Installed"' >/dev/null
activate play
timeout 20 sh -c 'until test -s "$1"; do sleep 0.2; done' sh "$game/played.txt"
test "$(cat "$game/played.txt")" = ok
sleep 1
activate quit
timeout 8 tail --pid="$pid" -f /dev/null
wait "$pid"
echo 'Desktop setup, Windows installation, registration and launch passed.'
