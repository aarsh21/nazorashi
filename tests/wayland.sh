#!/bin/sh
set -eu
profile=$(mktemp -d)
export HOME="$profile" XDG_CONFIG_HOME="$profile/config" XDG_DATA_HOME="$profile/data" XDG_CACHE_HOME="$profile/cache"
export NAZORASHI_OFFLINE=1 GDK_BACKEND=wayland GSK_RENDERER=cairo GSETTINGS_BACKEND=memory GTK_A11Y=none G_DEBUG=fatal-criticals
app=io.github.nazorashi.Nazorashi
build/nazorashi >"$profile/log" 2>&1 &
pid=$!
cleanup() {
    kill "$pid" 2>/dev/null || true
    cat "$profile/log"
    rm -rf -- "$profile"
}
trap cleanup EXIT
gdbus wait --session --timeout 10 "$app"
for action in install look look-steam look-repacks library add quit quit; do
    sleep 0.4
    if [ "$action" = quit ] && ! kill -0 "$pid" 2>/dev/null; then break; fi
    gdbus call --session --dest "$app" --object-path /io/github/nazorashi/Nazorashi --method org.gtk.Actions.Activate "$action" '[]' '{}' >/dev/null
done
timeout 8 tail --pid="$pid" -f /dev/null
wait "$pid"
echo 'Wayland startup and desktop actions passed.'
