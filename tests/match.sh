#!/bin/sh
set -eu
profile=$(mktemp -d)
export HOME="$profile" XDG_CONFIG_HOME="$profile/config" XDG_DATA_HOME="$profile/data" XDG_CACHE_HOME="$profile/cache"
export NAZORASHI_OFFLINE=1 GDK_BACKEND=x11 GSK_RENDERER=cairo GSETTINGS_BACKEND=memory GTK_A11Y=none G_DEBUG=fatal-criticals
export PATH="$profile/bin:$PATH" TEST_ART="$PWD/assets/cartridge.png"
launcher=${LAUNCHER:-build/nazorashi}
engine=${ENGINE:-build/nazorashi-engine}
pack="$profile/My Downloads/Summit [FitGirl Repack]"
mkdir -p "$pack" "$profile/bin" "$XDG_CONFIG_HOME"
printf '%s\n' 'XDG_DOWNLOAD_DIR="$HOME/My Downloads"' > "$XDG_CONFIG_HOME/user-dirs.dirs"
printf 'setup' > "$pack/setup.exe"
printf 'asset' > "$pack/fg-01.bin"
for n in 1 2 3 4 5; do
    extra="$profile/My Downloads/Second Title $n"
    mkdir -p "$extra"
    printf 'setup' > "$extra/setup.exe"
    touch "$extra/fg-01.bin.part"
done
install -m755 tests/store-fixture.sh "$profile/bin/curl"
prefix="$XDG_DATA_HOME/nazorashi/wineprefix"
exe="$prefix/drive_c/Play/start.exe"
played="$profile/played"
mode=${1:-}
if test "$mode" = bare; then export STORE_NO_COVER=1; fi
if test "$mode" = wine; then
    export WINEDEBUG=-all WINEDLLOVERRIDES='mscoree,mshtml='
    cp build/windows-test/setup.exe "$pack/setup.exe"
    rm "$pack/fg-01.bin"
    cp build/windows-test/setup.exe "$pack/data.bin"
    exe="$prefix/drive_c/Test Game/play.exe"
    played="$prefix/drive_c/Test Game/played.txt"
else
cat > "$profile/bin/wine" <<'RUN'
#!/bin/sh
set -eu
if [ "$1" = "--version" ]; then echo wine-test; exit; fi
case "$1" in
    "$HOME/My Downloads/Summit [FitGirl Repack]/setup.exe")
        test -s fg-01.bin
        mkdir -p "$WINEPREFIX/drive_c/Play"
        printf 'game' > "$WINEPREFIX/drive_c/Play/start.exe"
        ;;
    "$WINEPREFIX/drive_c/Play/start.exe")
        touch "$HOME/played" ;;
    *) exit 1 ;;
esac
RUN
chmod +x "$profile/bin/wine"
fi
"$launcher" >"$profile/log" 2>&1 &
pid=$!
cleanup() {
    kill "$pid" 2>/dev/null || true
    cat "$profile/log"
    if test -d "$prefix" && test "${mode:-}" = wine; then WINEPREFIX="$prefix" wineserver -w || true; fi
    rm -rf -- "$profile"
}
trap cleanup EXIT
window=$(timeout 15 xdotool search --sync --onlyvisible --pid "$pid" --name 'Nazorashi' | head -1)
test -n "$window"
xdotool windowfocus "$window"
activate() {
    gdbus call --session --dest io.github.nazorashi.Nazorashi --object-path /io/github/nazorashi/Nazorashi --method org.gtk.Actions.Activate "$1" '[]' '{}' >/dev/null
}
expect_file() {
    timeout 10 sh -c 'until test -f "$1"; do sleep 0.1; done' sh "$1"
}
sleep 0.5
xdotool windowsize "$window" 1080 740
activate install
activate scan-downloads
expect_file "$XDG_DATA_HOME/nazorashi/installer-folder"
test "$(cat "$XDG_DATA_HOME/nazorashi/installer-folder")" = "$profile/My Downloads"
xdotool key ctrl+3
activate look-steam
sleep 0.5
xdotool type --delay 40 Summit
xdotool key Return
if test "$mode" = bare; then
    expect_file "$HOME/no-cover"
else
    expect_file "$XDG_CACHE_HOME/nazorashi/steam/7.png"
fi
sleep 0.5
activate look-carry
sleep 0.5
xdotool windowsize "$window" 760 570
sleep 0.4
if grep -Eq 'AdwToastOverlay .*exceeds AdwApplicationWindow height' "$profile/log"; then
    echo 'Unexpected AdwToastOverlay height warning at 760x570' >&2
    exit 1
fi
kill -0 "$pid"
xdotool windowsize "$window" 1080 740
sleep 0.4
test ! -e "$exe"
activate run
timeout 60 sh -c 'until test -s "$1"; do sleep 0.2; done' sh "$exe"
sleep 0.8
test ! -e "$played"
xdotool windowfocus "$window"
xdotool key Return
sleep 0.6
activate d-save
expect_file "$XDG_DATA_HOME/nazorashi/library.json"
sleep 0.5
"$engine" list | jq -e --arg exe "$exe" 'length == 1 and .[0].title == "Summit" and .[0].path == $exe' >/dev/null
if test "$mode" = bare; then
    "$engine" list | jq -e '.[0].cover == ""' >/dev/null
else
    cmp "$TEST_ART" "$("$engine" list | jq -er '.[0].cover')"
fi
activate play
expect_file "$played"
sleep 0.5
activate quit
timeout 8 tail --pid="$pid" -f /dev/null
wait "$pid"
echo 'Downloads scan, installer match, title, cover, executable selection and explicit play passed.'
