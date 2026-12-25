#!/bin/sh
set -eu
engine=$(realpath "${ENGINE:-build/nazorashi-engine}")
root=$(mktemp -d)
unset HEROIC_APP_NAME WINEPREFIX XDG_DATA_DIRS || true
export HOME="$root/home" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache"
export XDG_DATA_DIRS="$root/share" PATH="$root/bin:/usr/bin:/bin"
heroic="$XDG_CONFIG_HOME/heroic"
games="$HOME/Games/Heroic"
mkdir -p "$root/bin" "$root/share/applications" "$games/Quail/Bin" "$games/Lantern" "$root/bottles/quail" "$heroic/GamesConfig" "$heroic/legendaryConfig/legendary"
cleanup() {
    for file in "$HOME"/*.pid; do
        if test -f "$file"; then kill -KILL "$(cat "$file")" 2>/dev/null || true; fi
    done
    rm -rf -- "$root"
}
trap cleanup EXIT
fail() { echo "$1" >&2; exit 1; }
alive() {
    test -s "$HOME/$1.pid" || return 1
    state=$(sed -n 's/^State:[[:space:]]*\(.\).*/\1/p' "/proc/$(cat "$HOME/$1.pid")/status" 2>/dev/null || true)
    case "$state" in "" | Z | X) return 1 ;; esac
}
await() {
    for attempt in $(seq 1 200); do if test -s "$1"; then return 0; fi; sleep 0.05; done
    fail "Missing $1"
}

echo game > "$games/Quail/Bin/Quail.exe"
echo game > "$games/Lantern/Lantern.exe"
cat > "$heroic/legendaryConfig/legendary/installed.json" <<JSON
{"Quail7": {"app_name": "Quail7", "title": "Quail", "install_path": "$games/Quail", "executable": "Bin/Quail.exe", "requires_ot": false}}
JSON
cat > "$heroic/GamesConfig/Quail7.json" <<JSON
{"Quail7": {"winePrefix": "$root/bottles/quail", "autoSyncSaves": false}, "version": "v0", "explicit": true}
JSON
cat > "$root/share/applications/heroic.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Heroic Games Launcher
Exec=heroic %U
MimeType=x-scheme-handler/heroic;
DESKTOP
cat > "$root/bin/wine" <<'RUN'
#!/bin/sh
if [ "${1-}" = wineboot ]; then touch "$WINEPREFIX/system.reg"; exit 0; fi
echo "$WINEPREFIX" > "$HOME/direct"
RUN
cat > "$root/bin/game" <<'RUN'
#!/bin/sh
echo $$ > "$HOME/game.pid"
trap 'echo term > "$HOME/term"; exit 0' TERM
sleep "$1" &
echo $! > "$HOME/child.pid"
wait
RUN
cat > "$root/bin/client" <<'RUN'
#!/bin/sh
echo $$ > "$HOME/client.pid"
exec sleep 300
RUN
cat > "$root/bin/legendary" <<'RUN'
#!/bin/sh
unset HEROIC_APP_NAME
sleep "$(cat "$HOME/startup")"
export HEROIC_APP_NAME=Quail7
game "$(cat "$HOME/length")" &
wait
RUN
cat > "$root/bin/xdg-open" <<'RUN'
#!/bin/sh
echo "$*" >> "$HOME/opened"
if test ! -s "$HOME/client.pid"; then client </dev/null & fi
setsid env HEROIC_APP_NAME=Quail7 HEROIC_APP_RUNNER=legendary legendary </dev/null &
HEROIC_APP_NAME=Other setsid sh -c 'echo $$ > "$HOME/other.pid"; exec sleep 300' </dev/null &
exit 0
RUN
chmod +x "$root/bin/"*

"$engine" sources | jq -e --arg prefix "$root/bottles/quail" 'any(.[]; .source == "Heroic" and .title == "Quail" and .prefix == $prefix)' >/dev/null || fail "The game or its Heroic prefix wasn't found"
"$engine" add "$games/Quail/Bin/Quail.exe" Quail "$root/bottles/quail" '' '' '' Heroic '' ''
id=$("$engine" list | jq -er '.[0].id')

echo 5 > "$HOME/startup"
echo 4 > "$HOME/length"
"$engine" play "$id"
grep -qx 'heroic://launch?appName=Quail7&runner=legendary' "$HOME/opened"
test ! -e "$HOME/direct"
alive client || fail 'Heroic was stopped'
"$engine" list | jq -e '.[0].play_seconds >= 1 and .[0].play_seconds <= 5 and .[0].last_played > 0' >/dev/null || fail 'The playtime is wrong'
"$engine" runtime-log "$id" | grep -q 'Started through Heroic'
echo 'Play followed the Epic game that Heroic started, from start to end.'

kill -KILL "$(cat "$HOME/other.pid")"
rm -f "$HOME/game.pid" "$HOME/child.pid" "$HOME/other.pid"
echo 0 > "$HOME/startup"
echo 300 > "$HOME/length"
code=0
"$engine" play "$id" 2>"$root/error" & player=$!
await "$HOME/child.pid"
sleep 1.5
"$engine" stop "$id"
wait "$player" || code=$?
test "$code" = 3
test ! -s "$root/error"
test "$(cat "$HOME/term")" = term
if alive game || alive child; then fail 'The game was left running'; fi
alive client || fail 'Stop reached Heroic'
alive other || fail 'Stop reached another Heroic game'
echo 'Stop ended the game and left Heroic and other games alone.'

opened=$(wc -l < "$HOME/opened")
direct() {
    "$engine" play "$1"
    test -e "$HOME/direct" || fail "$2"
    rm "$HOME/direct"
}
"$engine" runtime-save "$id" "$("$engine" runtime-list "$id" | jq -c --arg runner "$root/bin/wine" '.config | .runner = $runner')"
direct "$id" 'A chosen runner was ignored'
"$engine" runtime-save "$id" "$("$engine" runtime-list "$id" | jq -c '.config | .runner = ""')"
"$engine" add "$games/Lantern/Lantern.exe" Lantern "$root/bottles/lantern" '' '' '' Heroic '' ''
direct "$("$engine" list | jq -er '.[] | select(.title == "Lantern") | .id')" "A game Heroic doesn't list for Epic went to Heroic"
rm "$root/share/applications/heroic.desktop"
direct "$id" 'A missing Heroic kept the game from starting'
test "$(wc -l < "$HOME/opened")" = "$opened"
echo 'A chosen runner, a game from another shop or a missing Heroic start the game directly.'
