#!/bin/sh
set -eu
root=$(mktemp -d)
export HOME="$root" XDG_CONFIG_HOME="$root/config" XDG_DATA_HOME="$root/data" XDG_CACHE_HOME="$root/cache" XDG_STATE_HOME="$root/state"
export NAZORASHI_OFFLINE=1 GDK_BACKEND=x11 GSK_RENDERER=cairo GSETTINGS_BACKEND=memory GTK_A11Y=none G_DEBUG=fatal-criticals
export PATH="$root/bin:$PATH"
data="$root/data/nazorashi"
list="$data/download.json"
save="$root/Downloads/Nazorashi"
launcher=$(realpath "${LAUNCHER:-build/nazorashi}")
engine=$(realpath "${ENGINE:-build/nazorashi-engine}")
catalog=$(realpath "${CATALOG:-build/nazorashi-catalog}")
mkdir -p "$root/bin" "$root/config" "$data" "$save/setup"
printf '%s\n' 'XDG_DOWNLOAD_DIR="$HOME/Downloads"' > "$root/config/user-dirs.dirs"
install -m755 tests/store-fixture.sh "$root/bin/curl"
cp "$launcher" "$root/bin/nazorashi"
cp "$engine" "$root/bin/nazorashi-engine"
cp "$catalog" "$root/bin/nazorashi-catalog"
cp -r build/art "$root/bin/"
cat > "$root/bin/nazorashi-transfer" <<'SH'
#!/bin/sh
set -eu
if test "$1" = files; then
    jq -cn '[range(601) | {index: ., path: "part-\(.).bin", bytes: 1000}]'
    exit 0
fi
printf '%s\n' "$2" >> "$HOME/started"
until test -f "$3.stop"; do sleep 0.1; done
exit 3
SH
chmod +x "$root/bin/nazorashi-transfer"
printf old > "$save/setup/setup.exe"
jq -n --arg root "$save" '
    def item($n): {title: $n, url: "https://example.org/\($n).zip", cover: "", dir: "\($root)/\($n)", magnet: "", complete: false, direct: true, held: true};
    item("alpine") + {items: [item("alpine"), item("beacon"), item("cedar")]}' > "$list"
if test -n "${TEXT_DPI:-}"; then
    printf 'Xft/DPI %s\nGtk/EnableAnimations 0\n' "$TEXT_DPI" > "$root/xsettings"
    xsettingsd -c "$root/xsettings" >/dev/null 2>&1 &
    settings=$!
    sleep 0.3
fi
start() {
    "$root/bin/nazorashi" >>"$root/log" 2>&1 &
    pid=$!
    window=$(timeout 15 xdotool search --all --sync --onlyvisible --pid "$pid" --name 'Nazorashi' | head -1)
    xdotool windowfocus "$window"
    xdotool windowsize "$window" "${SIZE_W:-900}" 650
    sleep 0.8
}
stop() {
    act quit
    timeout 10 tail --pid="$pid" -f /dev/null
    wait "$pid"
}
cleanup() {
    kill "$pid" ${settings:-} 2>/dev/null || true
    cat "$root/log"
    rm -rf -- "$root"
}
trap cleanup EXIT
act() {
    gdbus call --session --dest io.github.nazorashi.Nazorashi --object-path /io/github/nazorashi/Nazorashi --method org.gtk.Actions.Activate "$1" "${2:-[]}" '{}' >/dev/null
    sleep 0.6
}
until_true() {
    timeout 10 sh -c 'until jq -e "$1" "$2" >/dev/null 2>&1; do sleep 0.1; done' sh "$1" "$list" || {
        echo "Expected $1" >&2
        jq . "$list" >&2
        exit 1
    }
}
shot() {
    if test -n "${SHOTS:-}"; then ffmpeg -loglevel error -y -f x11grab -video_size 1440x960 -i "$DISPLAY" -frames:v 1 "$SHOTS/$1.png"; fi
}
start

xdotool key ctrl+j
sleep 0.6
act dl-remove '[<uint64 1>]'
act dl-remove '[<uint64 2>]'
until_true '[.items[].title] == ["cedar"]'
act dl-undo '[<uint64 1>]'
until_true '[.items[].title] == ["alpine", "cedar"]'
act dl-undo '[<uint64 2>]'
until_true '[.items[].title] == ["alpine", "beacon", "cedar"]'
act dl-undo '[<uint64 2>]'
until_true '.items | length == 3'

act dl-link
xdotool type --delay 8 'https://example.org/setup.exe'
mv "$list" "$root/kept.json"
mkdir "$list"
xdotool key Return
sleep 0.6
shot unsaved
test -d "$list"
rmdir "$list"
mv "$root/kept.json" "$list"
xdotool key Return
until_true '.items | length == 4'
until_true '.items[3].url == "https://example.org/setup.exe" and (.items[3].dir | endswith("/setup-2"))'
test "$(cat "$save/setup/setup.exe")" = old
act dl-toggle "[<uint64 $(jq '.items[3].id' "$list")>]"
until_true '.items[3].held'
act dl-close

xdotool key ctrl+3
sleep 0.4
xdotool type --delay 30 Summit
xdotool key Return
sleep 2
act look-torrent
act dl-confirm-files
until_true '.items | length == 5'
sleep 1.5
shot whole
until_true '.items[4].held'
xdotool key Return
until_true '.items[4].held | not'
timeout 10 sh -c 'until test "$(wc -l < "$1")" = 2; do sleep 0.1; done' sh "$root/started"
shot running
stop

reminders="$data/download-cleanup.json"
mkdir -p "$save/hollow" "$save/ridge"
printf one > "$save/ridge/setup.exe"
printf two > "$save/ridge/data.bin"
jq -n --arg root "$save" '
    def item($n): {title: $n, url: "https://example.org/\($n)/setup.exe", cover: "", dir: "\($root)/\($n)", magnet: "", complete: true, direct: true};
    item("hollow") + {items: [item("hollow"), item("ridge"), item("setup")]}' > "$list"
start
act dl-toggle '[<uint64 1>]'
sleep 0.6
shot hollow
until_true '[.items[].title] == ["hollow", "ridge", "setup"]'
test ! -e "$reminders"
act dl-toggle '[<uint64 2>]'
until_true '[.items[].title] == ["hollow", "setup"]'
act dl-toggle '[<uint64 3>]'
until_true '[.items[].title] == ["hollow"]'
jq -e --arg root "$save" '.reviewed == ["\($root)/ridge", "\($root)/setup"] and .offers == []' "$reminders" >/dev/null
stop

jq --arg root "$save" '.offers = [{setup: "\($root)/ridge/setup.exe", title: "Ridge"}, {setup: "\($root)/setup/setup.exe", title: "A rather long game title that has to wrap"}, {setup: "\($root)/gone/setup.exe", title: "Gone"}]' "$reminders" > "$root/next.json"
mv "$root/next.json" "$reminders"
start
xdotool key ctrl+j
sleep 0.6
shot reminder
act dl-clean-keep
jq -e '[.offers[].title] == ["Ridge"]' "$reminders" >/dev/null
test -f "$save/setup/setup.exe"
act dl-clean
shot confirm
xdotool key Escape
sleep 0.5
test -f "$save/ridge/setup.exe"
jq -e '[.offers[].title] == ["Ridge"]' "$reminders" >/dev/null
act dl-clean
xdotool key Tab
sleep 0.2
xdotool key space
timeout 10 sh -c 'until test -f "$1"; do sleep 0.1; done' sh "$XDG_DATA_HOME/Trash/files/ridge/setup.exe"
sleep 0.5
test ! -e "$save/ridge"
test "$(cat "$save/setup/setup.exe")" = old
jq -e '.offers == [] and (.reviewed | length) == 1' "$reminders" >/dev/null
stop
echo 'Download undo, link recovery, whole-release choice, installer review and cleanup after a restart passed.'
