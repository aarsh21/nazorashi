#!/bin/sh
set -eu
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export HOME="$root" XDG_DATA_HOME="$root/Game Data"
engine=./build/nazorashi-engine
umask 022
doctor=$("$engine" doctor)
library=$(printf '%s' "$doctor" | jq -er '.library')
prefix=$(printf '%s' "$doctor" | jq -er '.prefix')
test "$library" = "$XDG_DATA_HOME/nazorashi/library.json"
test "$prefix" = "$XDG_DATA_HOME/nazorashi/wineprefix"
touch "$root/Setup.EXE" "$root/not executable"
"$engine" add "$root/Setup.EXE" '' '' ''
test "$(stat -c %a "$library")" = 600
test "$(stat -c %a "$(dirname "$library")")" = 700
"$engine" list | jq -e --arg p "$prefix" '.[0].prefix == $p' >/dev/null
mkdir "$root/no-wine"
id=$("$engine" list | jq -er '.[0].id')
if PATH="$root/no-wine" "$engine" install "$root/Setup.EXE" '' 2>"$root/error"; then exit 1; fi
grep -q "Wine is not installed" "$root/error"
if PATH="$root/no-wine" "$engine" play "$id" 2>"$root/error"; then exit 1; fi
grep -q "Wine is not installed" "$root/error"
test ! -e "$prefix"
"$engine" list | jq -e '.[0].last_played == 0' >/dev/null
cp "$library" "$root/original"
if "$engine" add "$root/not executable" '' '' '' 2>/dev/null; then exit 1; fi
cmp "$root/original" "$library"
printf '%s' '[{"title":' > "$library"
if "$engine" list 2>/dev/null; then exit 1; fi
if "$engine" add /usr/bin/true New '' '' 2>/dev/null; then exit 1; fi
test "$(cat "$library")" = '[{"title":'
: > "$library"
if "$engine" add /usr/bin/true New '' '' 2>/dev/null; then exit 1; fi
test ! -s "$library"
rm "$library"
ln -s "$root/original" "$library"
if "$engine" add /usr/bin/true Test '' '' 2>/dev/null; then exit 1; fi
test -L "$library"
XDG_DATA_HOME=relative "$engine" doctor | jq -e --arg expected "$HOME/.local/share/nazorashi/library.json" '.library == $expected' >/dev/null
echo 'XDG data placement, permissions and damaged library preservation passed.'
