#!/bin/sh
set -eu
profile=$(mktemp -d)
export HOME="$profile" XDG_CONFIG_HOME="$profile/config" XDG_DATA_HOME="$profile/data" XDG_CACHE_HOME="$profile/cache"
export NAZORASHI_OFFLINE=1 GDK_BACKEND=x11 GSK_RENDERER=cairo GSETTINGS_BACKEND=memory GTK_A11Y=none G_DEBUG=fatal-criticals
launcher=${LAUNCHER:-build/nazorashi}
saved="$XDG_DATA_HOME/nazorashi/settings.json"
pid=
cleanup() {
    test -z "$pid" || kill "$pid" 2>/dev/null || true
    cat "$profile/log"
    rm -rf -- "$profile"
}
trap cleanup EXIT
act() { gdbus call --session --dest io.github.nazorashi.Nazorashi --object-path /io/github/nazorashi/Nazorashi --method org.gtk.Actions.Activate "$1" '[]' '{}' >/dev/null; }
start() {
    "$launcher" >>"$profile/log" 2>&1 &
    pid=$!
    window=$(timeout 15 xdotool search --all --sync --onlyvisible --pid "$pid" --name 'Nazorashi' | head -1)
    test -n "$window"
    xdotool windowfocus "$window"
    sleep 0.5
}
stop() {
    act quit
    timeout 8 tail --pid="$pid" -f /dev/null
    wait "$pid"
    pid=
}
wait_for() {
    for attempt in $(seq 1 50); do
        if jq -e "$1" "$saved" >/dev/null 2>&1; then return 0; fi
        sleep 0.1
    done
    echo "Settings never matched $1" >&2
    cat "$saved" >&2
    return 1
}
mkdir -p "$(dirname "$saved")"
echo 'damaged' > "$saved"
start
xdotool key --clearmodifiers ctrl+comma
sleep 0.5
act set-theme-2
wait_for '.theme == "dark" and .cover_size == "medium"'
stop
start
xdotool key --clearmodifiers ctrl+comma
sleep 0.5
act set-size-2
wait_for '.theme == "dark" and .cover_size == "large"'
stop
start
xdotool key --clearmodifiers ctrl+comma
sleep 0.5
act set-after-1
wait_for '.theme == "dark" and .cover_size == "large" and .after_launch == "hide"'
stop
echo 'Theme and cover size survived restarts, starting from a damaged settings file.'
