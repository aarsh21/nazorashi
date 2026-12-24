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
    launcher="$root/Installed Games/bin/nazorashi"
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
env -u DISPLAY -u WAYLAND_DISPLAY -u LD_LIBRARY_PATH -u XDG_DATA_HOME -u XDG_CONFIG_HOME -u XDG_CACHE_HOME \
    HOME="$root/home" XDG_RUNTIME_DIR="$root/run" NAZORASHI_OFFLINE=1 \
    VK_DRIVER_FILES="$driver" VK_ICD_FILENAMES="$driver" \
    WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 \
    timeout 60 cage -- sh "$root/inside" "$launcher" "$root" >"$root/cage" 2>&1 || true
if ! test -s "$root/drawn"; then
    cat "$root/cage" "$root/log" >&2 || true
    echo 'The window did not open or drew nothing.' >&2
    exit 1
fi
if test -n "${SCREENSHOT:-}"; then cp "$root/window.ppm" "$SCREENSHOT"; fi
echo 'The installed app opened a window and drew its first screen.'
