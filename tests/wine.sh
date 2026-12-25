#!/bin/sh
set -eu
root=$(mktemp -d)
prefix="$root/Prefix One"
cleanup() {
    if test -d "$prefix"; then WINEPREFIX="$prefix" wineserver -w || true; fi
    rm -rf -- "$root"
}
trap cleanup EXIT
export HOME="$root" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache"
export WINEDEBUG=-all
unset WINEDLLOVERRIDES || true
app=./build/nazorashi-engine
pack="$root/Fixture [FitGirl Repack]"
mkdir -p "$pack"
cp build/windows-test/setup.exe "$pack/setup.exe"
cp build/windows-test/setup.exe "$pack/data.bin"
"$app" inspect "$pack/setup.exe" | jq -e --argjson size "$(stat -c %s "$pack/data.bin")" '.bins == 1 and .bytes == (2 * $size) and .incomplete == false' >/dev/null
"$app" inspect "$pack/setup.exe" '' | jq -e --arg root "$root/data/nazorashi/prefixes/" '.kind == "windows" and .blocked == "" and .missing == "" and (.folder | startswith($root)) and .free > .need' >/dev/null
game="$prefix/drive_c/Test Game"
"$app" install "$pack/setup.exe" "$prefix" | jq -e --arg exe "$game/play.exe" '.best == $exe and .problem == ""' >/dev/null
cmp "$pack/data.bin" "$game/play.exe"
WINEPREFIX="$prefix" "$app" discovery auto | jq -e --arg prefix "$prefix" '
    [.games[] | select(.prefix == $prefix) | .path] == [($prefix + "/drive_c/Test Game/play.exe")]
' >/dev/null
exe=$("$app" candidates "$prefix" | jq -er --arg expected "$game/play.exe" 'select(. == [$expected]) | .[0]')
"$app" add "$exe" "Wine smoke test" "$prefix" ""
id=$("$app" list | jq -er '.[0].id')
"$app" play "$id"
test "$(cat "$game/played.txt")" = ok
work="$root/Working Folder"
mkdir "$work"
"$app" edit "$id" "$exe" "Wine smoke test" "$prefix" "" 'NAZORASHI_TEST=yes %command% -windowed' "$work"
"$app" play "$id"
test "$(cat "$work/played.txt")" = ok
cp "$exe" "$game/unins000.exe"
plan=$("$app" uninstall-plan "$id")
token=$(printf '%s' "$plan" | jq -er 'select(.kind == "wine") | .token')
"$app" uninstall "$id" "$token"
test ! -f "$exe"
test -d "$prefix"
"$app" list | jq -e 'length == 0' >/dev/null
echo 'Real Wine setup, BIN inspection, custom prefix, detection, launch options and uninstall passed.'
