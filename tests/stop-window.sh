#!/bin/sh
set -eu
root=$(mktemp -d)
launcher=$(realpath "${LAUNCHER:-build/nazorashi}")
real=$(realpath "${ENGINE:-build/nazorashi-engine}")
export HOME="$root/home" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache"
export NAZORASHI_OFFLINE=1 GDK_BACKEND=x11 GSK_RENDERER=cairo GSETTINGS_BACKEND=memory GTK_A11Y=none G_DEBUG=fatal-criticals
export MOCK="$root/mock" REAL="$real"
bin="$root/bin"
mkdir -p "$HOME/Setup" "$HOME/Game" "$MOCK" "$bin"
cp "$launcher" "$bin/nazorashi"
for name in catalog transfer; do
    if test -e "$(dirname "$launcher")/nazorashi-$name"; then ln -s "$(dirname "$launcher")/nazorashi-$name" "$bin/"; fi
done
if test -d "$(dirname "$launcher")/art"; then ln -s "$(dirname "$launcher")/art" "$bin/"; fi
printf one > "$HOME/Setup/setup.exe"
printf two > "$HOME/Game/Dusk.exe"
printf three > "$HOME/Game/Ember.exe"
printf four > "$HOME/Game/helper"
chmod +x "$HOME/Game/helper"
printf 'last words\n' > "$MOCK/installer.log"
"$real" add "$HOME/Game/Dusk.exe" Dusk '' ''
cat > "$bin/nazorashi-engine" <<'RUN'
#!/bin/sh
set -eu
printf '%s\n' "$*" >> "$MOCK/calls"
live() {
    rm -f "$MOCK/end-$1"
    printf '%s\n' "$1" >> "$MOCK/live"
    while test ! -e "$MOCK/end-$1"; do sleep 0.05; done
    code=$(cat "$MOCK/end-$1")
    test "$code" != 1 || echo 'The installer exited with code 1.' >&2
    if test "$1$code" = installer0; then jq -n --arg dir "$HOME/Game" '{prefix: "/p", programs: [$dir + "/Ember.exe", $dir + "/Dusk.exe"], best: "", problem: ""}'; fi
    exit "$code"
}
case "$1" in
    doctor)
        jq -n --arg game "$HOME/Game/helper" --arg log "$MOCK/installer.log" '{wine: "", prefix: "/p", library: "/l", umu: false, installer_log: $log,
            runners: [{name: "Wine-GE 8-26", path: $game, kind: "wine"}, {name: "Wine 9", path: "/bin/true", kind: "wine"}]}' ;;
    play) live game ;;
    install) live installer ;;
    stop)
        if test -e "$MOCK/refuse"; then
            echo 'It has no process to stop.' >&2
            exit 1
        fi
        if test "$2" = installer; then printf 3 > "$MOCK/end-installer"; else printf 3 > "$MOCK/end-game"; fi ;;
    *) exec "$REAL" "$@" ;;
esac
RUN
chmod +x "$bin/nazorashi-engine"
if test -n "${TEXT_DPI:-}"; then
    printf 'Xft/DPI %s\nGtk/EnableAnimations 0\n' "$TEXT_DPI" > "$root/xsettings"
    xsettingsd -c "$root/xsettings" >/dev/null 2>&1 &
    settings=$!
    sleep 0.3
fi
mkdir -p "$XDG_CONFIG_HOME"
printf '%s\n' 'XDG_DOWNLOAD_DIR="$HOME/Setup"' > "$XDG_CONFIG_HOME/user-dirs.dirs"
"$bin/nazorashi" >"$root/log" 2>&1 &
pid=$!
cleanup() {
    printf 0 > "$MOCK/end-game"
    printf 0 > "$MOCK/end-installer"
    kill "$pid" 2>/dev/null || true
    test -z "${settings:-}" || kill "$settings" 2>/dev/null || true
    cat "$root/log"
    test "$1" = 0 || cat "$MOCK/calls"
    sleep 0.2
    rm -rf -- "$root"
}
trap 'cleanup $?' EXIT
act() {
    gdbus call --session --dest io.github.nazorashi.Nazorashi --object-path /io/github/nazorashi/Nazorashi --method org.gtk.Actions.Activate "$1" '[]' '{}' >/dev/null
    sleep 0.6
}
calls() { grep -c "^$1" "$MOCK/calls" || true; }
expect() {
    timeout 8 sh -c 'until test "$(grep -c "^$1" "$3")" = "$2"; do sleep 0.1; done' sh "$1" "$2" "$MOCK/calls" || {
        echo "Expected $2 calls of $1, found $(calls "$1")" >&2
        exit 1
    }
}
shot() {
    if test -n "${SHOTS:-}"; then ffmpeg -loglevel error -y -f x11grab -video_size 1440x960 -i "$DISPLAY" -frames:v 1 "$SHOTS/$1.png"; fi
}
agree() {
    xdotool key Tab
    sleep 0.2
    xdotool key space
    sleep 0.6
}
window=$(timeout 15 xdotool search --all --sync --onlyvisible --pid "$pid" --name 'Nazorashi' | head -1)
test -n "$window"
xdotool windowfocus "$window"
if test -n "${SIZE_W:-}"; then xdotool windowsize "$window" "$SIZE_W" 900; fi
sleep 1

act library
xdotool key Return
expect 'play ' 1
act stop
expect 'stop ' 0
sleep 1.2
shot running
act stop
shot ask-game
xdotool key Return
sleep 0.6
expect 'stop ' 0
act stop
agree
expect 'stop ' 1
sleep 1
shot stopped
xdotool key Return
expect 'play ' 2

touch "$MOCK/refuse"
sleep 1.2
act stop
agree
expect 'stop ' 2
sleep 1.2
shot refused
xdotool key Return
rm "$MOCK/refuse"
sleep 0.6
act stop
printf 0 > "$MOCK/end-game"
sleep 1
shot ended
expect 'stop ' 2
xdotool key Return
expect 'play ' 3
sleep 1.2
act stop
agree
expect 'stop ' 3
sleep 0.8

act install
xdotool key Return
sleep 0.6
shot ready
act run
expect 'install ' 1
grep -Fq "\"runner\":\"$HOME/Game/helper\"" "$MOCK/calls"
sleep 0.4
shot installing
act stop-setup
shot ask-installer
agree
expect 'stop installer' 1
sleep 0.8
shot installer-stopped
act run
expect 'install ' 2
printf 1 > "$MOCK/end-installer"
sleep 1
shot failed
xdotool key Return
sleep 0.5
act run
expect 'install ' 3
printf 0 > "$MOCK/end-installer"
sleep 1
shot which
xdotool key Return
expect 'runtime-save ' 1
"$real" list | jq -e 'length == 2' >/dev/null
id=$("$real" list | jq -r '.[] | select(.path | endswith("Ember.exe")) | .id')
"$real" runtime-list "$id" | jq -e --arg runner "$HOME/Game/helper" '.config.runner == $runner' >/dev/null
sleep 0.5
shot added
kill -0 "$pid"
echo 'Stopping games and installers, refused stops, exits during a confirmation and carrying the installer runner over passed.'
