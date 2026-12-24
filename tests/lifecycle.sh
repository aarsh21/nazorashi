#!/bin/sh
set -eu
profile=$(mktemp -d)
export HOME="$profile" XDG_CONFIG_HOME="$profile/config" XDG_DATA_HOME="$profile/data" XDG_CACHE_HOME="$profile/cache"
export NAZORASHI_OFFLINE=1 GDK_BACKEND=x11 GSK_RENDERER=cairo GSETTINGS_BACKEND=memory GTK_A11Y=none G_DEBUG=fatal-criticals
app=io.github.nazorashi.Nazorashi
entry="$1/share/applications/$app.desktop"
game="$profile/Long Session"
cleanup() {
    touch "$profile/finished"
    rm -rf -- "$profile"
}
trap cleanup EXIT
cat >"$game" <<'GAME'
#!/bin/sh
printf 'start\n' >> "$HOME/runs"
timeout 20 sh -c 'until test -f "$HOME/finished"; do sleep 0.1; done'
GAME
chmod +x "$game"
"$ENGINE" add "$game" "Long session" "" ""
launch() {
    gio launch "$entry"
    gdbus wait --session --timeout 10 "$app"
    window=$(timeout 10 xdotool search --sync --onlyvisible --name '^Nazorashi$' | head -1)
    test -n "$window"
    xdotool windowfocus "$window"
    sleep 0.5
}
close_window() {
    xdotool key ctrl+q
    timeout 5 sh -c 'while xdotool search --onlyvisible --name "^Nazorashi$" >/dev/null; do sleep 0.1; done'
}
launch
first=$(xdotool getwindowpid "$window")
xdotool key ctrl+Return
timeout 6 sh -c 'until test -s "$HOME/runs"; do sleep 0.1; done'
close_window
kill -0 "$first"
launch
test "$(xdotool getwindowpid "$window")" = "$first"
xdotool key ctrl+Return
sleep 0.5
test "$(wc -l < "$profile/runs")" -eq 1
close_window
touch "$profile/finished"
timeout 10 sh -c 'until "$ENGINE" list | jq -e ".[0].last_played > 0 and .[0].play_seconds >= 1" >/dev/null; do sleep 0.1; done'
timeout 5 sh -c 'while gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.NameHasOwner "$1" | grep -q true; do sleep 0.1; done' sh "$app"
echo 'Desktop entry, background play, single instance, duplicate launch prevention and playtime passed.'
