#!/bin/sh
set -eu
profile=$(mktemp -d)
export HOME="$profile" XDG_CONFIG_HOME="$profile/config" XDG_DATA_HOME="$profile/data" XDG_CACHE_HOME="$profile/cache"
export NAZORASHI_OFFLINE=1 GDK_BACKEND=x11 GSK_RENDERER=cairo GSETTINGS_BACKEND=memory GTK_A11Y=none G_DEBUG=fatal-criticals
export PATH="$profile/bin:$PATH" TEST_ART="$PWD/assets/cartridge.png"
launcher=${LAUNCHER:-build/nazorashi}
engine=${ENGINE:-build/nazorashi-engine}
mkdir "$profile/bin"
install -m755 tests/steam-fixture.sh "$profile/bin/curl"
cache="$XDG_CACHE_HOME/nazorashi/steam"
"$launcher" >"$profile/log" 2>&1 &
pid=$!
cleanup() {
    kill "$pid" 2>/dev/null || true
    cat "$profile/log"
    rm -rf -- "$profile"
}
trap cleanup EXIT
fail() {
    echo "$1" >&2
    cat "$HOME/requests" >&2
    exit 1
}
activate() {
    gdbus call --session --dest io.github.nazorashi.Nazorashi --object-path /io/github/nazorashi/Nazorashi --method org.gtk.Actions.Activate "$1" '[]' '{}' >/dev/null
    sleep 0.4
}
press() {
    for key in "$@"; do
        xdotool key "$key"
        sleep 0.35
    done
}
expect_file() {
    for attempt in $(seq 1 80); do
        if test -f "$1"; then return 0; fi
        sleep 0.1
    done
    fail "Missing $1"
}
asked() { grep -c -- "$1" "$HOME/requests" || true; }
expect_asked() {
    for attempt in $(seq 1 50); do
        if test "$(asked "$1")" -eq "$2"; then return 0; fi
        sleep 0.1
    done
    fail "Expected $2 requests for $1, saw $(asked "$1")"
}
window=$(timeout 15 xdotool search --all --sync --onlyvisible --pid "$pid" --name 'Nazorashi' | head -1)
test -n "$window"
xdotool windowfocus "$window"
xdotool windowsize "$window" 1080 740
sleep 0.6
press ctrl+3
activate look-steam
xdotool type --delay 40 Summit
press Return
expect_file "$cache/7.png"
expect_asked SearchSuggestions 1

press alt+Return
expect_file "$cache/shot-7-ss_4.600x338.jpg"
expect_asked 600x338 5
expect_asked mature 0
expect_asked evil 0
expect_asked 1920x1080 0

press Tab Tab Tab Return
expect_file "$cache/shot-7-ss_1.1920x1080.jpg"
expect_file "$cache/shot-7-ss_2.1920x1080.jpg"
expect_file "$cache/shot-7-ss_5.1920x1080.jpg"
expect_asked 1920x1080 3
press Right
expect_asked ss_3.1920x1080 1
press Right
expect_file "$cache/shot-7-ss_4.1920x1080.jpg"
press plus Right Down minus
expect_asked 1920x1080 6
press Left ctrl+1 ctrl+n
kill -0 "$pid"
expect_asked ss_3.1920x1080 2
press Escape Right space
expect_asked ss_3.1920x1080 3
press Escape Escape

press Right alt+Return
expect_file "$HOME/offline"
sleep 0.5
activate dc-retry
expect_asked 'appid%22%3A8%7D' 2
press Escape Right alt+Return
expect_file "$HOME/slow-started"
press Escape Left Left alt+Return
expect_file "$HOME/slow-done"
sleep 0.5
expect_asked late 0
expect_asked 'appid%22%3A7%7D' 2
expect_asked 600x338 6

press ctrl+f
xdotool type --delay 40 Nothing
press Return
expect_asked Nothing 1
xdotool windowsize "$window" 660 500
sleep 0.5
activate look-popular
expect_asked '/Query/v1' 1
expect_asked tagids_must_match 0
press ctrl+f shift+Tab space Down Return
expect_asked '/Query/v1.*tagids_must_match.*%2219%22' 1
activate dc-open
activate look-use
xdotool type --delay 25 /usr/bin/true
press Return
for attempt in $(seq 1 50); do
    if "$engine" list | jq -e 'length == 1 and .[0].title == "Summit" and .[0].path == "/usr/bin/true"' >/dev/null; then break; fi
    test "$attempt" -lt 50 || fail 'The game was not added'
    sleep 0.1
done
id=$("$engine" list | jq -r '.[0].id')
"$engine" art "$id" '' '' 7 >/dev/null
page='appid%22%3A7%7D.*include_full_description'
before=$(asked "$page")
press F5
sleep 0.5
activate details
expect_file "$cache/details-7.json"
expect_asked "$page" $((before + 1))
sleep 0.5
press Escape alt+Return
sleep 0.5
press Escape
expect_asked "$page" $((before + 1))
activate quit
timeout 8 tail --pid="$pid" -f /dev/null
wait "$pid"
if find "$cache" -name '*.part' | grep -q .; then fail 'Partial downloads were left behind'; fi
echo 'Steam genres, details, screenshots, zoom, stepping, focus return, retry, late answers, adding a game and its kept details passed.'
