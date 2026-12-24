#!/bin/sh
set -eu
root=$(mktemp -d)
export HOME="$root" XDG_CONFIG_HOME="$root/config" XDG_DATA_HOME="$root/data" XDG_CACHE_HOME="$root/cache" XDG_STATE_HOME="$root/state"
export NAZORASHI_OFFLINE=1 GDK_BACKEND=x11 GSK_RENDERER=cairo GSETTINGS_BACKEND=memory GTK_A11Y=none G_DEBUG=fatal-criticals
export PATH="$root/bin:$PATH"
mkdir -p "$root/bin" "$root/config" "$root/Downloads"
printf '%s\n' 'XDG_DOWNLOAD_DIR="$HOME/Downloads"' > "$root/config/user-dirs.dirs"
cat > "$root/bin/curl" <<'SH'
#!/bin/sh
set -eu
while test "$#" -gt 0; do
    case "$1" in
        --head) printf '7\n"v1"\n'; exit 0 ;;
        --output) shift; dest=$1 ;;
        --) shift; test "$1" = 'https://example.org/Alpine.exe'; break ;;
    esac
    shift
done
printf 'example' > "$dest"
SH
chmod +x "$root/bin/curl"
engine=${ENGINE:-build/nazorashi-engine}
data="$root/data/nazorashi"
"$engine" add /usr/bin/true Summit "" ""
id=$("$engine" list | jq -er '.[0].id')
"${LAUNCHER:-build/nazorashi}" >"$root/log" 2>&1 &
pid=$!
cleanup() {
    kill "$pid" 2>/dev/null || true
    cat "$root/log"
    rm -rf -- "$root"
}
trap cleanup EXIT
act() {
    gdbus call --session --dest io.github.nazorashi.Nazorashi --object-path /io/github/nazorashi/Nazorashi --method org.gtk.Actions.Activate "$1" '[]' '{}' >/dev/null
    sleep 0.6
}
press() {
    xdotool key --clearmodifiers "$1"
    sleep 0.6
}
window=$(timeout 15 xdotool search --all --sync --onlyvisible --pid "$pid" --name 'Nazorashi' | head -1)
test -n "$window"
xdotool windowfocus "$window"
xdotool windowsize "$window" 900 650
sleep 0.8
press ctrl+l
xdotool type --delay 20 "Strategy"
press Return
"$engine" library-meta | jq -e '.[0].collections == ["Strategy"]' >/dev/null
act lib-shortcut
desktop=$(find "$root/data/applications" -name 'nazorashi-*.desktop' -print -quit)
grep -q 'Name=Summit' "$desktop"
act rt-open
act rt-save
test -s "$data/runtime/$id.json"
act play
"$engine" list | jq -e '.[0].last_played > 0' >/dev/null
act rt-log
press Escape
press ctrl+j
act dl-link
xdotool type --delay 8 "https://example.org/Alpine.exe"
press Return
timeout 10 sh -c 'until test -s "$1" && jq -e ".items[0].complete" "$1" >/dev/null; do sleep 0.1; done' sh "$data/download.json"
test "$(cat "$(find "$root/Downloads" -name Alpine.exe -print -quit)")" = example
press Escape
act quit
timeout 8 tail --pid="$pid" -f /dev/null
wait "$pid"
echo 'Desktop collections, shortcuts, compatibility, launch history and direct downloads passed.'
