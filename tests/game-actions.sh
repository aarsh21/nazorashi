#!/bin/sh
set -eu
profile=$(mktemp -d)
export HOME="$profile" XDG_CONFIG_HOME="$profile/config" XDG_DATA_HOME="$profile/data" XDG_CACHE_HOME="$profile/cache"
export NAZORASHI_OFFLINE=1 GDK_BACKEND=x11 GSK_RENDERER=cairo GSETTINGS_BACKEND=memory GTK_A11Y=none G_DEBUG=fatal-criticals
launcher=${LAUNCHER:-build/nazorashi}
engine=${ENGINE:-build/nazorashi-engine}
game="$HOME/Dusk.AppImage"
mkdir "$HOME/Working Folder"
cat >"$game" <<'SH'
#!/bin/sh
printf '%s\n' "$MODE" "$1" "$2" "$PWD" > "$HOME/played"
SH
chmod +x "$game"
"$engine" add "$game" Dusk "" ""
"$launcher" >"$profile/log" 2>&1 &
pid=$!
cleanup() {
    kill "$pid" 2>/dev/null || true
    cat "$profile/log"
    rm -rf -- "$profile"
}
trap cleanup EXIT
activate() {
    gdbus call --session --dest io.github.nazorashi.Nazorashi --object-path /io/github/nazorashi/Nazorashi --method org.gtk.Actions.Activate "$1" '[]' '{}' >/dev/null
    sleep 0.6
}
window=$(timeout 15 xdotool search --all --sync --onlyvisible --pid "$pid" --name 'Nazorashi' | head -1)
test -n "$window"
xdotool windowfocus "$window"
xdotool windowsize "$window" 920 660
sleep 0.7
activate add
xdotool key --delay 80 shift+Tab shift+Tab shift+Tab shift+Tab shift+Tab Tab Tab
activate d-cancel
activate edit
xdotool key --delay 80 shift+Tab shift+Tab shift+Tab shift+Tab shift+Tab shift+Tab Tab space
sleep 0.3
xdotool key Tab
xdotool type --delay 15 -- "-keyboard"
activate d-save
"$engine" list | jq -e '.[0].launch == "-keyboard"' >/dev/null
activate options
xdotool key --clearmodifiers ctrl+a BackSpace
activate d-save
"$engine" list | jq -e '.[0].launch == ""' >/dev/null
activate options
options='MODE=warm %command% -windowed "two words"'
xdotool type --delay 15 "$options"
xdotool key Tab
xdotool type --delay 15 "~/Folder That Does Not Exist"
activate d-save
"$engine" list | jq -e '.[0].launch == "" and .[0].cwd == ""' >/dev/null
xdotool key --clearmodifiers ctrl+a
xdotool type --delay 15 "~/Working Folder"
activate d-save
"$engine" list | jq -e --arg opts "$options" --arg cwd "$HOME/Working Folder" '.[0].launch == $opts and .[0].cwd == $cwd' >/dev/null
xdotool key ctrl+Return
timeout 8 sh -c 'until test -s "$HOME/played"; do sleep 0.1; done'
printf '%s\n' warm -windowed 'two words' "$HOME/Working Folder" > "$HOME/expected"
cmp "$HOME/expected" "$HOME/played"
sleep 0.5
activate uninstall
xdotool key Escape
sleep 0.5
test -x "$game"
"$engine" list | jq -e 'length == 1' >/dev/null
activate uninstall
xdotool key --clearmodifiers Tab
sleep 0.2
xdotool key space
timeout 8 sh -c 'while test -f "$1"; do sleep 0.1; done' sh "$game"
test -x "$XDG_DATA_HOME/Trash/files/Dusk.AppImage"
sleep 0.5
"$engine" list | jq -e 'length == 0' >/dev/null
activate quit
timeout 10 tail --pid="$pid" -f /dev/null
wait "$pid"
echo 'Desktop keyboard traversal, launch options, working directory, play, cancelled uninstall and confirmed Trash passed.'
