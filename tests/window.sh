#!/bin/sh
set -eu
profile=$(mktemp -d)
export HOME="$profile" XDG_CONFIG_HOME="$profile/config" XDG_DATA_HOME="$profile/data" XDG_CACHE_HOME="$profile/cache"
export NAZORASHI_OFFLINE=1 GDK_BACKEND=x11 GSK_RENDERER=cairo GSETTINGS_BACKEND=memory GTK_A11Y=none G_DEBUG=fatal-criticals
export PATH="$profile/bin:$PATH" TEST_ART="$PWD/assets/cartridge.png"
mkdir "$profile/bin"
install -m755 tests/store-fixture.sh "$profile/bin/curl"
launcher=${LAUNCHER:-build/nazorashi}
engine=${ENGINE:-build/nazorashi-engine}
"$launcher" >"$profile/log" 2>&1 &
pid=$!
cleanup() {
    kill "$pid" 2>/dev/null || true
    cat "$profile/log"
    rm -rf -- "$profile"
}
trap cleanup EXIT
window=$(timeout 15 xdotool search --all --sync --onlyvisible --pid "$pid" --name 'Nazorashi' | head -1)
test -n "$window"
xdotool windowfocus "$window"
xdotool windowsize "$window" 860 600
xdotool windowsize "$window" 1280 800
expect_library() {
    for attempt in $(seq 1 50); do
        if "$engine" list | jq -e "$1" >/dev/null; then return 0; fi
        sleep 0.1
    done
    echo "Unexpected library state after $1" >&2
    "$engine" list >&2
    return 1
}
press_until() {
    combo=$1
    shift
    for attempt in 1 2 3 4; do
        xdotool key --clearmodifiers "$combo"
        for poll in $(seq 1 20); do
            if "$@"; then return 0; fi
            sleep 0.1
        done
    done
    echo "$combo had no effect" >&2
    return 1
}
is_favorite() { "$engine" list | jq -e '.[0].favorite == true' >/dev/null; }
has_quit() { timeout 0.1 tail --pid="$pid" -f /dev/null; }
mkdir -p "$profile/Native Game"
game="$profile/Native Game/launch"
printf '%s\n' '#!/bin/sh' 'pwd > "$HOME/played"' > "$game"
chmod +x "$game"
sleep 0.5
xdotool key --clearmodifiers ctrl+n
sleep 0.5
xdotool type --clearmodifiers --delay 12 "$game"
xdotool key Return
expect_library 'length == 1 and .[0].title == "Native Game"'
press_until ctrl+d is_favorite
sleep 0.3
xdotool key --clearmodifiers ctrl+Return
expect_library '.[0].last_played > 0'
timeout 8 sh -c 'until test -s "$HOME/played"; do sleep 0.1; done'
test "$(cat "$profile/played")" = "$profile/Native Game"
xdotool key --clearmodifiers ctrl+3
gdbus call --session --dest io.github.nazorashi.Nazorashi --object-path /io/github/nazorashi/Nazorashi --method org.gtk.Actions.Activate look-steam '[]' '{}' >/dev/null
sleep 0.5
xdotool type --clearmodifiers --delay 50 Summit
xdotool key Return
timeout 8 sh -c 'until test -s "$XDG_CACHE_HOME/nazorashi/steam/7.png"; do sleep 0.1; done'
sleep 0.4
gdbus call --session --dest io.github.nazorashi.Nazorashi --object-path /io/github/nazorashi/Nazorashi --method org.gtk.Actions.Activate look-use '[]' '{}' >/dev/null
sleep 0.5
xdotool type --clearmodifiers --delay 25 /usr/bin/true
xdotool key Return
expect_library 'length == 2 and any(.[]; .title == "Summit" and .path == "/usr/bin/true")'
rm "$XDG_CACHE_HOME/nazorashi/steam/7.png"
cmp "$TEST_ART" "$("$engine" list | jq -er '.[] | select(.title=="Summit") | .cover')"
press_until ctrl+q has_quit
wait "$pid"
echo 'X11 startup, resize, add, favorite, launch, search, cover persistence and quit passed.'
