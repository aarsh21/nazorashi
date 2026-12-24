#!/bin/sh
set -eu

engine=$(realpath "${NAZORASHI_ENGINE:-${ENGINE:-build/nazorashi-engine}}")
if [ ! -x "$engine" ]; then
    echo "Build the engine first: $engine" >&2
    exit 1
fi

root=$(mktemp -d)
export HOME="$root/home"
export XDG_DATA_HOME="$root/data"
export XDG_CONFIG_HOME="$root/config"
export XDG_CACHE_HOME="$root/cache"
mkdir -p "$HOME" "$root/bin" "$root/games"

cleanup() {
    for file in "$root"/*.pid "$root"/games/*/*.pid "$root"/games/*.pid; do
        test -f "$file" || continue
        pid=$(cat "$file" 2>/dev/null || true)
        test -n "$pid" || continue
        kill -KILL "$pid" 2>/dev/null || true
    done
    if [ -n "${unrelated-}" ]; then kill -KILL "$unrelated" 2>/dev/null || true; fi
    if [ -n "${player-}" ]; then kill -KILL "$player" 2>/dev/null || true; fi
    rm -rf -- "$root"
}
trap cleanup EXIT

export PATH="$root/bin:/usr/bin:/bin"

wait_file() {
    file=$1
    step=0
    while [ ! -s "$file" ] && [ "$step" -lt 200 ]; do sleep 0.05; step=$((step + 1)); done
    test -s "$file"
}

wait_gone() {
    pid=$1
    step=0
    while kill -0 "$pid" 2>/dev/null && [ "$step" -lt 200 ]; do
        if grep -q '^State:[[:space:]]*Z' "/proc/$pid/status" 2>/dev/null; then return; fi
        sleep 0.05
        step=$((step + 1))
    done
    if kill -0 "$pid" 2>/dev/null; then
        echo "Process $pid was left running" >&2
        exit 1
    fi
}

start_play() {
    id=$1
    tag=$2
    ( set +e; "$engine" play "$id" >"$root/$tag.out" 2>"$root/$tag.err"; printf '%s\n' "$?" >"$root/$tag.status" ) &
    printf '%s\n' "$!" >"$root/$tag.runner"
}

await_status() {
    tag=$1
    step=0
    while [ ! -f "$root/$tag.status" ] && [ "$step" -lt 300 ]; do sleep 0.05; step=$((step + 1)); done
    if [ ! -f "$root/$tag.status" ]; then
        echo "Timed out waiting for $tag" >&2
        exit 1
    fi
    play_code=$(cat "$root/$tag.status")
    runner=$(cat "$root/$tag.runner")
    wait "$runner" 2>/dev/null || true
    if [ "$play_code" != 3 ]; then
        echo "Expected stopped status 3 for $tag, got $play_code" >&2
        cat "$root/$tag.err" >&2
        exit 1
    fi
    test ! -s "$root/$tag.err"
}

cat > "$root/games/grace" <<'SH'
#!/bin/sh
echo $$ > "$HOME/grace-game.pid"
echo game-output
trap 'printf term > "$HOME/grace-term"; exit 0' TERM
/bin/sleep 300 &
echo $! > "$HOME/grace-child.pid"
wait
SH
cat > "$root/games/other" <<'SH'
#!/bin/sh
echo $$ > "$HOME/other-game.pid"
/bin/sleep 300 &
echo $! > "$HOME/other-child.pid"
wait
SH
cat > "$root/games/race" <<'SH'
#!/bin/sh
echo $$ > "$HOME/race-game.pid"
/bin/sleep 300 &
echo $! > "$HOME/race-child.pid"
wait
SH
cat > "$root/games/stale" <<'SH'
#!/bin/sh
echo $$ > "$HOME/stale-game.pid"
/bin/sleep 300 &
echo $! > "$HOME/stale-child.pid"
wait
SH
cat > "$root/bin/wrap" <<'SH'
#!/bin/sh
echo $$ > "$HOME/wrap.pid"
/bin/sh -c 'trap "" TERM; echo $$ > "$HOME/wrap-child.pid"; while :; do /bin/sleep 1; done' &
exec "$@"
SH
cat > "$root/games/hung" <<'SH'
#!/bin/sh
echo $$ > "$HOME/hung-game.pid"
trap 'printf term > "$HOME/hung-term"; exit 0' TERM
/bin/sh -c 'trap "" TERM; echo $$ > "$HOME/hung-child.pid"; while :; do /bin/sleep 1; done' &
wait
SH
chmod +x "$root/games/grace" "$root/games/other" "$root/games/race" "$root/games/stale" "$root/games/hung" "$root/bin/wrap"

"$engine" add "$root/games/grace" Grace '' ''
grace_id=$("$engine" list | jq -er '.[] | select(.title == "Grace") | .id')
"$engine" add "$root/games/other" Other '' ''
other_id=$("$engine" list | jq -er '.[] | select(.title == "Other") | .id')
"$engine" add "$root/games/race" Race '' ''
race_id=$("$engine" list | jq -er '.[] | select(.title == "Race") | .id')
"$engine" add "$root/games/stale" Stale '' ''
stale_id=$("$engine" list | jq -er '.[] | select(.title == "Stale") | .id')
"$engine" add "$root/games/hung" Hung '' '' "$root/bin/wrap %command%" "$root/games"
hung_id=$("$engine" list | jq -er '.[] | select(.title == "Hung") | .id')

sleep 300 &
unrelated=$!
if "$engine" stop "$grace_id" >"$root/early.out" 2>"$root/early.err"; then
    echo "Stop accepted with no game running" >&2
    exit 1
fi
test ! -s "$root/early.out"
test -s "$root/early.err"
kill -0 "$unrelated"

start_play "$grace_id" grace
start_play "$other_id" other
wait_file "$HOME/grace-game.pid"
wait_file "$HOME/other-game.pid"
"$engine" stop "$grace_id"
await_status grace
test "$(cat "$HOME/grace-term")" = term
kill -0 "$(cat "$HOME/other-game.pid")"
test ! -f "$root/other.status"
"$engine" stop "$other_id"
await_status other
for file in grace-game.pid grace-child.pid other-game.pid other-child.pid; do
    wait_gone "$(cat "$HOME/$file")"
done
kill -0 "$unrelated"
"$engine" runtime-log "$grace_id" >"$root/log"
grep -q 'game-output' "$root/log"
echo 'Stopping one game kept another game, its group and unrelated processes alive.'

cat > "$root/games/hung" <<'SH'
#!/bin/sh
echo $$ > "$HOME/hung-game.pid"
trap 'printf term > "$HOME/hung-term"; exit 0' TERM
/bin/sh -c 'trap "" TERM; echo $$ > "$HOME/hung-child.pid"; while :; do /bin/sleep 1; done' &
wait
SH
chmod +x "$root/games/hung"
start_play "$hung_id" hung
wait_file "$HOME/hung-game.pid"
wait_file "$HOME/hung-child.pid"
wait_file "$HOME/wrap.pid"
wait_file "$HOME/wrap-child.pid"
"$engine" stop "$hung_id"
await_status hung
test "$(cat "$HOME/hung-term")" = term
for file in hung-game.pid hung-child.pid wrap.pid wrap-child.pid; do
    wait_gone "$(cat "$HOME/$file")"
done
kill -0 "$unrelated"
echo 'TERM then KILL removed the wrapper and stubborn child group.'

start_play "$race_id" race
"$engine" stop "$race_id"
await_status race
if [ -f "$HOME/race-game.pid" ]; then
    wait_gone "$(cat "$HOME/race-game.pid")"
fi
if [ -f "$HOME/race-child.pid" ]; then
    wait_gone "$(cat "$HOME/race-child.pid")"
fi

sessions="$XDG_DATA_HOME/nazorashi/sessions"
mkdir -p "$sessions"
stale_token=deadbeefdeadbeefdeadbeefdeadbeef
stale_record="$sessions/run-$stale_token.json"
stale_stop="$sessions/stop-$stale_token"
boot=$(tr -d '\n' < /proc/sys/kernel/random/boot_id)
unrelated_ticks=$(awk '{print $22}' "/proc/$unrelated/stat")
printf '{"token":"%s","kind":"game","target":"%s","pid":%s,"start_ticks":%s,"boot_id":"%s","started":1}\n' \
    "$stale_token" "$stale_id" "$unrelated" "$((unrelated_ticks + 1))" "$boot" >"$stale_record"
printf stale >"$stale_stop"
if "$engine" stop "$stale_id" >"$root/stale.out" 2>"$root/stale.err"; then
    echo "Stale record accepted a stop" >&2
    exit 1
fi
test ! -s "$root/stale.out"
test -s "$root/stale.err"
kill -0 "$unrelated"
test ! -e "$stale_record"
test ! -e "$stale_stop"
printf old >"$sessions/stop-oldrequestoldrequestoldrequest"
start_play "$stale_id" stale
wait_file "$HOME/stale-game.pid"
kill -0 "$(cat "$HOME/stale-game.pid")"
test ! -f "$root/stale.status"
"$engine" stop "$stale_id"
await_status stale
wait_gone "$(cat "$HOME/stale-game.pid")"
wait_gone "$(cat "$HOME/stale-child.pid")"
printf old >"$sessions/stop-orphanrequestorphanrequest12"
echo 'Startup stops, stale records and old stop files are safe.'

mkdir -p "$root/prefix" "$root/setup"
printf setup >"$root/setup/setup.exe"
cat > "$root/bin/wine" <<'SH'
#!/bin/sh
if [ "${1-}" = "--version" ]; then echo wine-test; exit 0; fi
if [ "${1-}" = wineboot ]; then touch "$WINEPREFIX/system.reg"; exit 0; fi
if [ -f "$HOME/installer-quick" ]; then exit 0; fi
exec "$HOME/installer.sh" "$@"
SH
cat > "$HOME/installer.sh" <<'SH'
#!/bin/sh
dir=$(dirname "$1")
echo $$ > "$dir/run.pid"
echo installer-output
trap 'printf term > "$dir/term"; exit 0' TERM
/bin/sh -c 'trap "" TERM; echo $$ > "$1/child.pid"; while :; do /bin/sleep 1; done' sh "$dir" &
wait
SH
chmod +x "$root/bin/wine" "$HOME/installer.sh"
( set +e; "$engine" install "$root/setup/setup.exe" "$root/prefix" >"$root/install.out" 2>"$root/install.err"; printf '%s\n' "$?" >"$root/install.status" ) &
printf '%s\n' "$!" >"$root/install.runner"
wait_file "$root/setup/run.pid"
wait_file "$root/setup/child.pid"
wait_file "$XDG_DATA_HOME/nazorashi/logs/installer.log"
grep -q 'installer-output' "$XDG_DATA_HOME/nazorashi/logs/installer.log"
"$engine" stop installer
await_status install
test "$(cat "$root/setup/term")" = term
wait_gone "$(cat "$root/setup/run.pid")"
wait_gone "$(cat "$root/setup/child.pid")"
kill -0 "$unrelated"
touch "$HOME/installer-quick"
"$engine" install "$root/setup/setup.exe" "$root/prefix"
rm "$HOME/installer-quick"
test -f "$XDG_DATA_HOME/nazorashi/logs/installer.log"
if test -n "$(find "$sessions" -maxdepth 1 -type f -name 'run-*' -print -quit)"; then
    echo "Installer session was left behind" >&2
    exit 1
fi
echo 'Stopped installer exited 3, kept its log and released its lock.'

rm -f "$XDG_DATA_HOME/nazorashi/logs/installer.log"
cat > "$root/bin/winetricks" <<'SH'
#!/bin/sh
echo $$ > "$HOME/prep.pid"
while test ! -e "$HOME/prep-release"; do sleep 0.05; done
SH
chmod +x "$root/bin/winetricks"
mkdir -p "$root/prepsetup"
printf setup >"$root/prepsetup/setup.exe"
( set +e; "$engine" install "$root/prepsetup/setup.exe" "$root/prefix" '{"directx":true}' >"$root/prep.out" 2>"$root/prep.err"; printf '%s\n' "$?" >"$root/prep.status" ) &
printf '%s\n' "$!" >"$root/prep.runner"
wait_file "$HOME/prep.pid"
"$engine" stop installer
touch "$HOME/prep-release"
await_status prep
test ! -e "$root/prepsetup/run.pid"
kill -0 "$unrelated"
rm -f "$HOME/prep.pid" "$HOME/prep-release"
echo 'Stop during Winetricks preparation exited 3 without starting setup.'

mkdir -p "$root/first" "$root/second"
printf one >"$root/first/setup.exe"
printf two >"$root/second/setup.exe"
start_install() {
    dir=$1
    tag=$2
    ( set +e; "$engine" install "$dir/setup.exe" "$root/prefix" >"$root/$tag.out" 2>"$root/$tag.err"; printf '%s\n' "$?" >"$root/$tag.status" ) &
    printf '%s\n' "$!" >"$root/$tag.runner"
}
start_install "$root/first" first
wait_file "$root/first/run.pid"
wait_file "$root/first/child.pid"
start_install "$root/second" second
wait_file "$root/second/run.pid"
wait_file "$root/second/child.pid"
"$engine" stop installer
await_status first
wait_gone "$(cat "$root/first/run.pid")"
wait_gone "$(cat "$root/first/child.pid")"
test ! -f "$root/second.status"
kill -0 "$(cat "$root/second/run.pid")"
kill -0 "$(cat "$root/second/child.pid")"
"$engine" stop installer
await_status second
wait_gone "$(cat "$root/second/run.pid")"
wait_gone "$(cat "$root/second/child.pid")"
kill -0 "$unrelated"
echo 'Stopping the installer left a concurrently launched installer running.'

kill -KILL "$unrelated" 2>/dev/null || true
unrelated=
echo 'Session stop, stale request, wrapper, hung child, installer and concurrency checks passed.'
