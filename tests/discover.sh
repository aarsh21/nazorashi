#!/bin/sh
set -eu
profile=$(mktemp -d)
export HOME="$profile" XDG_CONFIG_HOME="$profile/config" XDG_DATA_HOME="$profile/data" XDG_CACHE_HOME="$profile/cache"
export NAZORASHI_OFFLINE=1 GDK_BACKEND=x11 GSK_RENDERER=cairo GSETTINGS_BACKEND=memory GTK_A11Y=none G_DEBUG=fatal-criticals
export PATH="$profile/bin:$PATH" WINEDEBUG=-all WINEDLLOVERRIDES='mscoree,mshtml='
mode=${1:-browse}
launcher=${LAUNCHER:-build/nazorashi}
engine=${ENGINE:-build/nazorashi-engine}
data="$XDG_DATA_HOME/nazorashi"
prefix="$data/wineprefix"
game="$prefix/drive_c/Test Game"
cover="$XDG_CACHE_HOME/nazorashi/covers/0123456789abcdef0123456789abcdef.jpg"
mkdir -p "$profile/bin" "$profile/My Downloads" "$XDG_CONFIG_HOME"
printf '%s\n' 'XDG_DOWNLOAD_DIR="$HOME/My Downloads"' > "$XDG_CONFIG_HOME/user-dirs.dirs"
install -m755 tests/store-fixture.sh "$profile/bin/curl"
printf '%s\n' '#!/bin/sh' 'printf "%s" "$1" > "$HOME/browser"' > "$profile/bin/xdg-open"
chmod +x "$profile/bin/xdg-open"
if test "$mode" = download; then
    mkdir "$profile/Summit"
    cp build/windows-test/setup.exe "$profile/Summit/setup.exe"
    cp build/windows-test/setup.exe "$profile/Summit/data.bin"
    cp build/nazorashi build/nazorashi-engine build/nazorashi-catalog "$profile/bin/"
    cp -r build/art "$profile/bin/"
    cp build/loopback "$profile/bin/nazorashi-transfer"
    launcher="$profile/bin/nazorashi"
fi
start() {
    "$launcher" >>"$profile/log" 2>&1 &
    pid=$!
    window=$(timeout 15 xdotool search --sync --onlyvisible --pid "$pid" --name 'Nazorashi' | head -1)
    test -n "$window"
    xdotool windowfocus "$window"
    xdotool windowsize "$window" 1080 740
    sleep 0.6
}
cleanup() {
    kill "$pid" 2>/dev/null || true
    cat "$profile/log"
    if test -d "$prefix"; then WINEPREFIX="$prefix" wineserver -w || true; fi
    rm -rf -- "$profile"
}
activate() {
    gdbus call --session --dest io.github.nazorashi.Nazorashi --object-path /io/github/nazorashi/Nazorashi --method org.gtk.Actions.Activate "$1" '[]' '{}' >/dev/null
}
expect_file() {
    timeout "${2:-10}" sh -c 'until test -f "$1"; do sleep 0.1; done' sh "$1"
    sleep 0.35
}
stop() {
    activate quit
    timeout 15 tail --pid="$pid" -f /dev/null
    wait "$pid"
}
start
trap cleanup EXIT
xdotool key ctrl+3
sleep 0.4
xdotool type --delay 30 Summit
test ! -f "$HOME/requests"
xdotool key Return
expect_file "$cover"
activate look-next
expect_file "$HOME/page2"
activate look-next
expect_file "$HOME/page3"
activate look-store
expect_file "$HOME/browser"
test "$(cat "$HOME/browser")" = 'https://fitgirl-repacks.site/valley/'
rm "$HOME/page1"
activate look-prev
expect_file "$HOME/page1"
activate look-torrent
sleep 0.5
xdotool key Escape
sleep 0.5
test ! -e "$HOME/resolved"
test ! -e "$data/download.json"
if test "$mode" = download; then
    activate look-torrent
    sleep 0.6
    mkdir "$profile/Selected drive"
    activate destination
    chooser=$(timeout 10 xdotool search --sync --onlyvisible --name "Choose a download folder" | head -1)
    test -n "$chooser"
    xdotool windowfocus "$chooser"
    sleep 0.5
    xdotool key ctrl+l
    sleep 0.3
    xdotool type --clearmodifiers --delay 5 "$profile/Selected drive"
    sleep 0.4
    xdotool key Return
    timeout 10 sh -c 'while xdotool search --onlyvisible --name "Choose a download folder" >/dev/null; do sleep 0.1; done'
    xdotool windowfocus --sync "$window"
    sleep 0.6
    xdotool key --clearmodifiers Tab
    sleep 0.2
    xdotool key space
    expect_file "$HOME/resolved"
    expect_file "$data/progress.json" 20
    jq -e '.title == "Summit" and .complete == false and .magnet == "magnet:?xt=urn:btih:0123456789abcdef0123456789abcdef01234567"' "$data/download.json" >/dev/null
    stop
    test -e "$data/progress.json.stop"
    start
    activate transfer
    timeout 60 sh -c 'until jq -e ".complete" "$1" >/dev/null; do sleep 0.2; done' sh "$data/download.json"
    folder="$HOME/Selected drive/summit"
    cmp "$HOME/Summit/setup.exe" "$folder/Summit/setup.exe"
    cmp "$HOME/Summit/data.bin" "$folder/Summit/data.bin"
    test ! -e "$game/play.exe"
    activate transfer
    expect_file "$data/installer-folder"
    test "$(cat "$data/installer-folder")" = "$folder"
    xdotool key Return
    sleep 0.7
    test ! -e "$game/play.exe"
    activate run
    expect_file "$game/play.exe" 60
    sleep 1
    xdotool windowfocus "$window"
    xdotool key Return
    sleep 0.6
    activate d-save
    expect_file "$data/library.json"
    test ! -e "$game/played.txt"
    sleep 0.5
    activate dl-clean
    sleep 0.6
    xdotool key Escape
    sleep 0.4
    test -f "$folder/Summit/setup.exe"
    activate dl-clean
    sleep 0.6
    xdotool key Tab
    sleep 0.2
    xdotool key space
    expect_file "$XDG_DATA_HOME/Trash/files/Summit/setup.exe"
    test ! -e "$folder/Summit"
    test -e "$game/play.exe"
    activate play
    expect_file "$game/played.txt" 20
    test "$(cat "$game/played.txt")" = ok
else
    activate look-use
    sleep 0.5
    xdotool type --clearmodifiers --delay 20 /usr/bin/true
    xdotool key Return
    expect_file "$data/library.json"
fi
"$engine" list | jq -e 'length == 1 and .[0].title == "Summit"' >/dev/null
cmp "$cover" "$("$engine" list | jq -er '.[0].cover')"
test -z "$(grep -F steam "$HOME/requests" || true)"
stop
echo "Discover $mode, pagination, confirmation and cover persistence passed."
