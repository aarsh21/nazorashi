#!/bin/sh
set -eu
driver=
for file in ${SOFTWARE_VULKAN:-/usr/share/vulkan/icd.d/lvp_icd*.json}; do
    if test -f "$file"; then driver=$file; fi
done
test -n "$driver" || { echo 'Install the Mesa software Vulkan driver.' >&2; exit 1; }
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
mkdir -m 700 "$root/run" "$root/home"
if test -n "${LAUNCHER:-}"; then
    launcher=$LAUNCHER
else
    make -s install-files PREFIX="$root/Installed Games"
    launcher="$root/Installed Games/bin/nozarashi"
fi
cat >"$root/inside" <<'INSIDE'
#!/bin/sh
set -eu
"$1" >"$2/log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
tries=0
while test "$tries" -lt 40; do
    sleep 0.5
    kill -0 "$pid" || break
    grim -t ppm "$2/window.ppm"
    colors=$(tail -c +16 "$2/window.ppm" | od -An -v -tx1 -w3 | sort | uniq -c | awk '$1 >= 20' | wc -l)
    if test "$colors" -ge 8; then
        echo "$colors" >"$2/drawn"
        break
    fi
    tries=$((tries + 1))
done
INSIDE
session() {
    env -u DISPLAY -u WAYLAND_DISPLAY -u LD_LIBRARY_PATH -u XDG_DATA_HOME -u XDG_CONFIG_HOME -u XDG_CACHE_HOME \
        HOME="$root/home" XDG_RUNTIME_DIR="$root/run" NOZARASHI_OFFLINE=1 \
        VK_DRIVER_FILES="$driver" VK_ICD_FILENAMES="$driver" \
        WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 \
        timeout 90 cage -- sh "$1" "$launcher" "$root" >"$root/cage" 2>&1 || true
}
session "$root/inside"
if ! test -s "$root/drawn"; then
    cat "$root/cage" "$root/log" >&2 || true
    echo 'The window did not open or drew nothing.' >&2
    exit 1
fi
if test -n "${SCREENSHOT:-}"; then cp "$root/window.ppm" "$SCREENSHOT"; fi
echo 'The installed app opened a window and drew its first screen.'

command -v wtype >/dev/null || { echo 'Install wtype to test running games.' >&2; exit 1; }
engine="$(dirname "$launcher")/nozarashi-engine"
rm -rf "$root/home/.local/share/nozarashi"
mkdir -p "$root/games" "$root/home/.local/share/nazorashi"
echo '{"theme":"dark","online_art":false,"proton_ratings":false}' >"$root/home/.local/share/nazorashi/settings.json"
for n in 1 2 3 4 5 6; do
    printf '#!/bin/sh\necho $$ >"$HOME/game%s.pid"\nexec sleep 60\n' "$n" >"$root/games/game$n"
    chmod +x "$root/games/game$n"
    env -u XDG_DATA_HOME HOME="$root/home" "$engine" add "$root/games/game$n" "Game $n" '' ''
done
cat >"$root/play" <<'INSIDE'
#!/bin/sh
set -eu
"$1" >"$2/log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; for file in "$HOME"/game*.pid; do kill "$(cat "$file")" 2>/dev/null || true; done' EXIT
ticks() { awk '{print $14 + $15}' "/proc/$pid/stat"; }
running() { find "$HOME" -maxdepth 1 -name 'game*.pid' -size +0 | wc -l; }
sleep 5
wtype -k Right -k Left
for n in 1 2 3 4 5 6; do
    wtype -k Return
    tries=0
    while test "$(running)" -lt "$n" && test "$tries" -lt 50; do sleep 0.1; tries=$((tries + 1)); done
    wtype -k Right
    sleep 0.3
done
running >"$2/started"
sleep 3
before=$(ticks)
sleep 5
echo $((($(ticks) - before) * 100 / 5 / $(getconf CLK_TCK))) >"$2/busy"
INSIDE
session "$root/play"
if ! test -s "$root/busy" || test "$(cat "$root/started")" -ne 6; then
    cat "$root/cage" "$root/log" >&2 || true
    echo "Only $(cat "$root/started" 2>/dev/null || echo 0) of 6 games started side by side." >&2
    exit 1
fi
if test "$(cat "$root/busy")" -ge 20; then
    echo "The window used $(cat "$root/busy")% of a core while games ran." >&2
    exit 1
fi
echo "Six games ran side by side while the window used $(cat "$root/busy")% of a core."

app=$(dirname "$(readlink -f "$launcher")")
mkdir "$root/logged"
ln -s "$app"/* "$root/logged/"
rm "$root/logged/nozarashi-engine"
cat >"$root/logged/nozarashi-engine" <<WRAP
#!/bin/sh
echo "\$(date +%s%3N) begins \$1" >>"$root/calls"
code=0
"$app/nozarashi-engine" "\$@" || code=\$?
echo "\$(date +%s%3N) ends \$1" >>"$root/calls"
exit "\$code"
WRAP
chmod +x "$root/logged/nozarashi-engine"
sh "$(dirname "$0")/linux-setup.sh" "$root/setup_tide.sh" 'Tide Pool (GOG.com)' <<'SETUP'
for word do case $word in --destination=*) to=${word#*=} ;; esac; done
mkdir -p "$to"
sleep 8
printf '#!/bin/sh\n' >"$to/start.sh"
chmod +x "$to/start.sh"
SETUP
cat >"$root/chain" <<'INSIDE'
#!/bin/sh
set -eu
test -n "${DISPLAY:-}" || { echo 'Install Xwayland to test the window on X11.' >&2; exit 1; }
"$2/logged/nozarashi-engine" install "$2/setup_tide.sh" '' '{"title":"Tide Pool","keep":true}' >"$2/setup.log" 2>&1 &
sleep 1
NOZARASHI_BIN="$2/logged" env -u WAYLAND_DISPLAY "$1" >"$2/log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
tries=0
while ! grep -q 'ends add' "$2/calls" && test "$tries" -lt 200; do sleep 0.1; tries=$((tries + 1)); done
sleep 3
INSIDE
session "$root/chain"
gap=$(awk '$2 == "ends" && $3 == "install-wait" { ended = $1 } $2 == "ends" && $3 == "list" && ended { print $1 - ended; exit }' "$root/calls")
if test -z "$gap"; then
    cat "$root/cage" "$root/log" "$root/setup.log" "$root/calls" >&2 || true
    echo 'The window on X11 did not add the game its setup installed.' >&2
    exit 1
fi
if test "$gap" -ge 1000; then
    echo "The window on X11 took $gap ms to add a game after its setup ended." >&2
    exit 1
fi
echo "The window on X11 added a game $gap ms after its setup ended."
