#!/bin/sh
set -eu
root=$(mktemp -d)
launcher=${LAUNCHER:-build/nazorashi}
REAL_ENGINE=$(realpath "${ENGINE:-build/nazorashi-engine}")
export REAL_ENGINE
export HOME="$root" XDG_CONFIG_HOME="$root/config" XDG_DATA_HOME="$root/data" XDG_CACHE_HOME="$root/cache" XDG_STATE_HOME="$root/state"
export NAZORASHI_OFFLINE=1 GDK_BACKEND=x11 GSK_RENDERER=cairo GSETTINGS_BACKEND=memory GTK_A11Y=none G_DEBUG=fatal-criticals
mkdir -p "$root/app" "$root/discovery" "$root/games"
install -m755 "$launcher" "$root/app/nazorashi"
install -m755 tests/discovery-fixture.sh "$root/app/nazorashi-engine"
for name in Dusk Ember Frost Gale Haze; do
    printf '%s\n' '#!/bin/sh' 'touch "$HOME/executed"' > "$root/games/$name"
    chmod +x "$root/games/$name"
done
jq -cn --arg root "$root/games" '[["Steam","Dusk"],["GOG","Ember"],["GOG","Ember"],["Lutris","Frost"]] | map({source:.[0],title:.[1],path:($root+"/"+.[1]),prefix:"",cover:""})' > "$root/discovery/games"
jq -cn --arg root "$root/games" '[["Unity","Gale"],["Possible game","Haze"]] | map({source:.[0],title:.[1],path:($root+"/"+.[1]),prefix:"",cover:""})' > "$root/discovery/wider-games"
echo '["/mnt/first","/mnt/second"]' > "$root/discovery/folders"
echo 0.6 > "$root/discovery/delay"
calls="$root/discovery/calls"
: > "$calls"
"$root/app/nazorashi" >"$root/log" 2>&1 &
pid=$!
cleanup() {
    kill "$pid" 2>/dev/null || true
    cat "$root/log"
    rm -rf -- "$root"
}
trap cleanup EXIT
act() {
    gdbus call --session --dest io.github.nazorashi.Nazorashi --object-path /io/github/nazorashi/Nazorashi --method org.gtk.Actions.Activate "$1" "${2:-[]}" '{}' >/dev/null
}
press() {
    xdotool key --clearmodifiers "$1"
    sleep 0.3
}
settle() { sleep 0.5; }
wait_for() {
    what=$1
    shift
    for attempt in $(seq 1 80); do
        if "$@"; then return 0; fi
        sleep 0.1
    done
    echo "Timed out waiting for $what" >&2
    cat "$calls" >&2
    exit 1
}
called() { test "$(grep -cxF -- "$1" "$calls")" -ge "$2"; }
total_is() { test "$("$REAL_ENGINE" list | jq length)" = "$1"; }
window=$(timeout 15 xdotool search --all --sync --onlyvisible --pid "$pid" --name Nazorashi | head -1)
test -n "$window"
xdotool windowfocus "$window"
xdotool windowsize "$window" 850 600
wait_for 'the startup scan' called auto 1
sleep 1
total_is 0
act auto-review
settle
called auto 1
if grep -q scan "$calls"; then echo 'Review scanned again' >&2; exit 1; fi

press space
act auto-again
wait_for 'another look' called scan 1
sleep 1
act auto-where
settle
act auto-drop '[<uint64 0>]'
wait_for 'a removed folder' grep -qxF '["/mnt/second"]' "$root/discovery/folders"
press Escape
wait_for 'a scan after changing folders' called scan 2
sleep 1
act lib-go
wait_for 'the sure games imported' total_is 3
"$REAL_ENGINE" list | jq -e 'map(.title) | sort == ["Ember","Frost","Gale"]' >/dev/null
sleep 0.6

echo 'The drive went away.' > "$root/discovery/fail"
press F5
wait_for 'a refresh scan' called auto 2
settle
act auto-review
settle
act auto-again
settle
rm "$root/discovery/fail"
act lib-go
wait_for 'the remaining game after a failed scan' total_is 3
act lib-all
settle
act auto-again
wait_for 'a scan after ticking a possible game' called scan 4
sleep 1
act lib-go
wait_for 'every game imported' total_is 5
sleep 0.6
press ctrl+i
act auto-again
wait_for 'the manual scan' called scan 5
sleep 1
act auto-where
settle
press Tab
press space
wait_for 'automatic scans turned off' grep -qx false "$root/discovery/automatic"
press Tab
echo 'The setting could not be saved.' > "$root/discovery/fail"
press space
wait_for 'a refused change' called standard 1
settle
rm "$root/discovery/fail"
press space
wait_for 'the refused change sent again' called standard 2
wait_for 'the standard search saved' grep -qx false "$root/discovery/wide"
settle
scans=$(grep -cx scan "$calls")
press space
press space
wait_for 'the last choice saved' called standard 3
settle
test "$(cat "$root/discovery/wide")" = false
press Escape
wait_for 'a scan after the search changed' called scan "$((scans + 1))"
press Escape
test ! -e "$root/executed"
xdotool windowfocus "$window"
act quit
timeout 8 tail --pid="$pid" -f /dev/null
wait "$pid"
echo 'Startup discovery, review, folders, retained choices, failure recovery and switching off passed.'
