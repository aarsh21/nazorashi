#!/bin/sh
set -eu
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export XDG_STATE_HOME="$root/state" HOME="$root" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache"
engine=$(realpath "${NOZARASHI_ENGINE:-build/nozarashi-engine}")
dir="$root/Games/Far Shore"
target="$root/Other drive/Games"
pack="$root/Downloads/Install files"
mkdir -p "$dir/bin" "$target" "$pack" "$root/bin"
export PATH="$root/bin:$PATH"
printf '%s\n' '#!/bin/sh' 'echo "running game"' 'echo "game diagnostic" >&2' >"$dir/bin/game"
chmod +x "$dir/bin/game"
touch "$dir/cover.jpg"
"$engine" add "$dir/bin/game" "Far Shore" "" "$dir/cover.jpg" "-w" "$dir"
id=$("$engine" list|jq -er '.[0].id')
"$engine" play "$id"
"$engine" runtime-log "$id" >"$root/log"
grep -q 'game diagnostic' "$root/log"
grep -q 'running game' "$root/log"
refuse() {
    if "$engine" "$@" >"$root/out" 2>"$root/error"; then echo "Expected rejection for $1"; exit 1; fi
    test -s "$root/error"
}
cp "$dir/bin/game" "$root/Other"
"$engine" add "$root/Other" Other "" ""
other=$("$engine" list | jq -er '.[] | select(.title == "Other") | .id')
touch "$dir/hero.jpg"
move_token=$("$engine" move-plan "$id" "$target" | jq -er .token)
uninstall_token=$("$engine" uninstall-plan "$id" | jq -er 'select(.kind == "folder") | .token')
"$engine" art "$other" "" "$dir/hero.jpg" ""
refuse move-plan "$id" "$target"
refuse move-game "$id" "$target" "$move_token"
"$engine" uninstall-plan "$id" | jq -e '.kind == "none" and (.reason | contains("Other"))' >/dev/null
refuse uninstall "$id" "$uninstall_token"
test -f "$dir/hero.jpg"
touch "$pack/setup.exe" "$pack/fg-01.bin"
token=$("$engine" cleanup-plan "$pack/setup.exe" | jq -er .token)
"$engine" art "$other" "" "$pack/fg-01.bin" ""
refuse cleanup-plan "$pack/setup.exe"
refuse cleanup "$pack/setup.exe" "$token"
test -f "$pack/fg-01.bin"
"$engine" remove "$other"
echo "Move, uninstall and cleanup protected another game's hero even after review."
mkdir -p "$dir/saves"
printf saved > "$dir/saves/slot"
"$engine" library-save "$id" "$(jq -cn --arg src "$dir/saves" --arg dst "$root/backups" '{collections:["Local"],saves:$src,remote:$dst}')"
"$engine" shortcut "$id"
desktop=$(find "$XDG_DATA_HOME/applications" -name 'nozarashi-*.desktop' -print -quit)
grep -Fq "Icon=$dir/cover.jpg" "$desktop"
"$engine" runtime-save "$id" "$("$engine" runtime-list "$id" | jq -c .config)"
refuse move-plan "$id" "$dir/bin"
token=$("$engine" move-plan "$id" "$target" |jq -er .token)
touch "$dir/new"
refuse move-game "$id" "$target" "$token"
mkdir "$target/Far Shore"
refuse move-plan "$id" "$target"
rmdir "$target/Far Shore"
token=$("$engine" move-plan "$id" "$target" |jq -er .token)
"$engine" move-game "$id" "$target" "$token"
test ! -e "$dir"
test -x "$target/Far Shore/bin/game"
"$engine" list | jq -e --arg dest "$target/Far Shore" '.[0] | .path == ($dest+"/bin/game") and .cwd == $dest and .cover == ($dest+"/cover.jpg") and .launch == "-w" and .last_played > 0' >/dev/null
"$engine" play "$id"
grep -Fq "Icon=$target/Far Shore/cover.jpg" "$desktop"
"$engine" library-meta | jq -e --arg path "$target/Far Shore/saves" '.[0].saves == $path and .[0].collections == ["Local"]' >/dev/null
"$engine" save-copy "$id" push
test "$(cat "$root/backups/Far Shore/slot")" = saved
"$engine" remove "$id"
test -e "$target/Far Shore/saves/slot"
test ! -e "$desktop"
test ! -e "$XDG_DATA_HOME/nozarashi/runtime/$id.json"
"$engine" library-meta | jq -e 'length == 0' >/dev/null
echo "Move, occupied and changed destinations, launch log and retained settings passed."
apps="$XDG_DATA_HOME/applications"
old_pkg="$root/Old Package/usr/lib/nazorashi/nazorashi-engine"
key_a=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
key_b=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
key_c=cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
key_d=dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd
key_e=eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee
key_f=ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
existing="$root/Old App/lib/nazorashi/nazorashi-engine"
mkdir -p "$(dirname "$existing")"
printf '%s\n' '#!/bin/sh' 'exit 0' >"$existing"
chmod +x "$existing"
cat >"$apps/nazorashi-$key_a.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Old Package Shortcut
Exec="$old_pkg" play "game-a"
X-Nazorashi-Id=$key_a
Terminal=false
Categories=Game;
Icon=$root/cover.png
X-Keep=comment
DESK
cat >"$apps/nozarashi-$key_b.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=New Name Shortcut
Exec="$old_pkg" play "game-b"
X-Nazorashi-Id=$key_b
Terminal=false
Categories=Game;
DESK
cat >"$apps/custom.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=User Shortcut
Exec="$old_pkg" play "game-custom"
Terminal=false
Categories=Game;
DESK
cat >"$apps/nazorashi-$key_c.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Old Engine Still There
Exec="$existing" play "game-c"
X-Nazorashi-Id=$key_c
Terminal=false
Categories=Game;
DESK
cat >"$apps/nazorashi-$key_d.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Other Program
Exec="$root/Missing/nazorashi-player" play "game-d"
X-Nazorashi-Id=$key_d
Terminal=false
Categories=Game;
DESK
cat >"$apps/nazorashi-$key_e.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Wrong Marker
Exec="$old_pkg" play "game-e"
X-Nazorashi-Id=$key_f
Terminal=false
Categories=Game;
DESK
for file in custom.desktop "nazorashi-$key_c.desktop" "nazorashi-$key_d.desktop" "nazorashi-$key_e.desktop"; do
    cp "$apps/$file" "$root/untouched-$file"
done
"$engine" tidy
grep -Fq "Exec=\"$engine\" play \"game-a\"" "$apps/nazorashi-$key_a.desktop"
grep -Fq "Name=Old Package Shortcut" "$apps/nazorashi-$key_a.desktop"
grep -Fq "X-Nazorashi-Id=$key_a" "$apps/nazorashi-$key_a.desktop"
grep -Fq "Icon=$root/cover.png" "$apps/nazorashi-$key_a.desktop"
grep -Fq 'X-Keep=comment' "$apps/nazorashi-$key_a.desktop"
grep -Fq "Exec=\"$engine\" play \"game-b\"" "$apps/nozarashi-$key_b.desktop"
for file in custom.desktop "nazorashi-$key_c.desktop" "nazorashi-$key_d.desktop" "nazorashi-$key_e.desktop"; do
    cmp "$apps/$file" "$root/untouched-$file"
done
echo "Old package and personal shortcuts were repaired and other shortcuts untouched."
token=$("$engine" cleanup-plan "$pack/setup.exe"|jq -er .token)
touch "$pack/fg-02.bin"
refuse cleanup "$pack/setup.exe" "$token"
touch "$pack/save.sav"
refuse cleanup-plan "$pack/setup.exe"
rm "$pack/save.sav"
mkdir "$pack/MD5"
touch "$pack/MD5/fitgirl-bins.md5" "$pack/MD5/QuickSFV.EXE" "$pack/MD5/QuickSFV.ini" "$pack/Verify BIN files before installation.bat"
token=$("$engine" cleanup-plan "$pack/setup.exe"|jq -er .token)
printf changed > "$pack/MD5/fitgirl-bins.md5"
refuse cleanup "$pack/setup.exe" "$token"
ln -s "$root" "$pack/MD5/link.md5"
refuse cleanup-plan "$pack/setup.exe"
rm "$pack/MD5/link.md5"
touch "$pack/MD5/save.sav"
refuse cleanup-plan "$pack/setup.exe"
rm "$pack/MD5/save.sav"
touch "$pack/random.bat"
refuse cleanup-plan "$pack/setup.exe"
rm "$pack/random.bat"
printf '%s\n' '#!/bin/sh' 'echo "$WINEPREFIX|$*" > "$HOME/deps"' >"$root/bin/winetricks"
printf '%s\n' '#!/bin/sh' 'echo "$WINEPREFIX|$*" > "$HOME/scope"' >"$root/bin/systemd-run"
printf '%s\n' '#!/bin/sh' 'exit 0' >"$root/bin/wine"
chmod +x "$root/bin/"*
"$engine" install "$pack/setup.exe" "$root/Prefix" '{"memory":true,"directx":true,"vcredist":true}'
grep -F "$root/Prefix|-q d3dx9 vcrun2022" "$root/deps" >/dev/null
grep -F "MemoryMax=2G -- $root/bin/wine $pack/setup.exe" "$root/scope" >/dev/null
"$engine" recipes | jq -e 'length == 0' >/dev/null
"$engine" recipe-save '{"name":"Quiet","arguments":"/VERYSILENT /NORESTART","memory":true}'
"$engine" recipe-save '{"name":"Quiet","arguments":"/SILENT /NORESTART","memory":true}'
"$engine" recipes | jq -e 'length == 1 and .[0].name == "Quiet"' >/dev/null
refuse recipe-save '{"name":"Quiet","arguments":"\"oops"}'
"$engine" install "$pack/setup.exe" "$root/Prefix" "$("$engine" recipes | jq -c '.[0]')"
grep -F "setup.exe /SILENT /NORESTART" "$root/scope" >/dev/null
"$engine" recipe-remove Quiet
"$engine" recipes | jq -e 'length == 0' >/dev/null
token=$("$engine" cleanup-plan "$pack/setup.exe"|jq -er .token)
"$engine" cleanup "$pack/setup.exe" "$token"
test -f "$XDG_DATA_HOME/Trash/files/Install files/setup.exe"
echo "Installer dependencies, memory scope, cleanup checks and Trash passed."
