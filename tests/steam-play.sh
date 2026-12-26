#!/bin/sh
set -eu
engine=$(realpath "${ENGINE:-build/nazorashi-engine}")
root=$(mktemp -d)
unset SteamAppId SteamGameId WINEPREFIX || true
export HOME="$root/home" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache"
export PATH="$root/bin:/usr/bin:/bin"
apps="$HOME/.local/share/Steam/steamapps"
mkdir -p "$root/bin" "$apps/common/Quest"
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

cat > "$apps/common/Quest/Quest.exe" <<'RUN'
direct
RUN
cat > "$apps/appmanifest_4242.acf" <<'ACF'
"AppState"
{
    "appid" "4242"
    "name" "Quest"
    "installdir" "Quest"
}
ACF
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
cat > "$root/bin/steam" <<'RUN'
#!/bin/sh
echo "$*" >> "$HOME/steam-calls"
echo "client output"
if test -e "$HOME/broken"; then echo 'libGL.so.1: cannot open shared object file' >&2; exit 127; fi
if test ! -s "$HOME/client.pid"; then client </dev/null & fi
SteamAppId=4242 SteamGameId=4242 setsid sh -c 'sleep 1; exec game "$(cat "$HOME/length")"' </dev/null &
SteamAppId=777 setsid sh -c 'echo $$ > "$HOME/other.pid"; exec sleep 300' </dev/null &
exit 0
RUN
chmod +x "$root/bin/"*

report=$("$engine" sources)
echo "$report" | jq -e 'any(.[]; .source == "Steam" and .appid == "4242")' >/dev/null
"$engine" add "$apps/common/Quest/Quest.exe" Quest "$XDG_DATA_HOME/nazorashi/prefixes/steam-4242" '' '' '' Steam 4242 ''
id=$("$engine" list | jq -er '.[0].id')

echo 3 > "$HOME/length"
start=$(date +%s)
"$engine" play "$id"
took=$(($(date +%s) - start))
test "$took" -ge 4 || fail "Play returned after $took seconds, before the game ended"
grep -qx 'steam://rungameid/4242' "$HOME/steam-calls"
test ! -e "$HOME/direct"
alive client || fail 'The Steam client was stopped'
"$engine" list | jq -e '.[0].play_seconds >= 2 and .[0].play_seconds <= 5 and .[0].last_played > 0' >/dev/null
"$engine" runtime-log "$id" | grep -q 'Started through Steam'
echo 'Play followed the game that Steam started, from start to end.'

kill -KILL "$(cat "$HOME/other.pid")"
rm -f "$HOME/game.pid" "$HOME/child.pid" "$HOME/other.pid"
echo 300 > "$HOME/length"
code=0
"$engine" play "$id" --watch >"$root/activity" 2>"$root/error" & player=$!
await "$HOME/child.pid"
sleep 1.5
test "$(cat "$root/activity")" = 1
"$engine" stop "$id"
wait "$player" || code=$?
test "$code" = 3
test "$(cat "$root/activity")" = 10
test ! -s "$root/error"
test "$(cat "$HOME/term")" = term
if alive game || alive child; then fail 'The game was left running'; fi
alive client || fail 'Stop reached the Steam client'
alive other || fail 'Stop reached another Steam game'
echo 'Stop ended the game and left Steam and other games alone.'

touch "$HOME/broken"
code=0
"$engine" play "$id" --watch >"$root/activity" 2>"$root/error" || code=$?
test "$code" = 1
test ! -s "$root/activity"
printf '%s\n' "Steam couldn't start." 'client output' 'libGL.so.1: cannot open shared object file' | diff -u - "$root/error"
rm "$HOME/broken"

calls=$(wc -l < "$HOME/steam-calls")
"$engine" edit "$id" "$apps/common/Quest/Quest.exe" Quest "$XDG_DATA_HOME/nazorashi/prefixes/steam-4242" '' '-windowed' ''
"$engine" play "$id"
test -e "$HOME/direct"
rm "$HOME/direct"
"$engine" edit "$id" "$apps/common/Quest/Quest.exe" Quest "$XDG_DATA_HOME/nazorashi/prefixes/steam-4242" '' '' ''
"$engine" runtime-save "$id" "$("$engine" runtime-list "$id" | jq -c --arg runner "$root/bin/wine" '.config | .runner = $runner')"
"$engine" play "$id"
test -e "$HOME/direct"
rm "$HOME/direct"
"$engine" runtime-save "$id" "$("$engine" runtime-list "$id" | jq -c '.config | .runner = ""')"
mv "$root/bin/steam" "$root/bin/no-steam"
if test -z "$(command -v steam)"; then
    "$engine" play "$id"
    test -e "$HOME/direct"
fi
test "$(wc -l < "$HOME/steam-calls")" = "$calls"
echo 'Launch options, a chosen runner or a missing Steam start the game directly.'
