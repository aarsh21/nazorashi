#!/bin/sh
set -eu
archive="nozarashi-linux-$(uname -m)"
(cd dist && sha256sum --check "$archive.tar.gz.sha256" install.sh.sha256)
if test "$(id -u)" -ne 0; then sh tests/bootstrap.sh; fi
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "dist/$archive.tar.gz" -C "$stage"
tar -tzf "dist/$archive.tar.gz" >"$stage/files"
sed -n 1p "$stage/files" | grep -Fxq "$archive/build/libwgpu_native.so"
cd "$stage/$archive"
prefix="$stage/Install Root"
mkdir -p "$prefix/bin"
ln -s unrelated "$prefix/bin/nozarashi"
if make install PREFIX="$prefix" BLOOD=false >"$stage/collision" 2>&1; then exit 1; fi
test "$(readlink "$prefix/bin/nozarashi")" = unrelated
rm "$prefix/bin/nozarashi"
make install PREFIX="$prefix" BLOOD=false
desktop-file-validate "$prefix/share/applications/io.github.aarsh21.Nozarashi.desktop"
test -x "$prefix/bin/nozarashi"
test -f "$prefix/share/icons/hicolor/scalable/apps/io.github.aarsh21.Nozarashi.svg"
cmp build/libwgpu_native.so "$prefix/lib/nozarashi/libwgpu_native.so"
for font in build/fonts/*; do
    test ! -f "$font" || cmp "$font" "$prefix/lib/nozarashi/fonts/${font##*/}"
done
for theme in dark light; do
    cmp "build/pictures/empty-$theme.jpg" "$prefix/lib/nozarashi/pictures/empty-$theme.jpg"
done
readelf -d "$prefix/lib/nozarashi/nozarashi" | grep -E 'R(UN)?PATH' | grep -Fq '[$ORIGIN]'
LC_ALL=C ldd -r "$prefix/lib/nozarashi/nozarashi" >"$stage/libraries" 2>&1
grep -Fq "$prefix/lib/nozarashi/libwgpu_native.so" "$stage/libraries"
if grep -E 'not found|undefined symbol' "$stage/libraries"; then exit 1; fi
for notice in packaging/notices/*; do
    cmp "$notice" "$prefix/share/licenses/nozarashi/${notice##*/}"
done
cmp LICENSE "$prefix/share/licenses/nozarashi/NOZARASHI-LICENSE"
for name in nozarashi nozarashi-engine nozarashi-catalog nozarashi-transfer; do
    cmp "build/$name" "$prefix/lib/nozarashi/$name"
    test -x "$prefix/bin/$name"
    test "$(readlink "$prefix/bin/$name")" = "../lib/nozarashi/$name"
done
HOME="$stage" XDG_DATA_HOME="$stage/data" "$prefix/bin/nozarashi-engine" list | jq -e 'length == 0' >/dev/null
code=0
"$prefix/bin/nozarashi-transfer" 2>/dev/null || code=$?
test "$code" -eq 2
make uninstall PREFIX="$prefix"
test ! -L "$prefix/bin/nozarashi"
test ! -L "$prefix/bin/nozarashi-catalog"
test ! -L "$prefix/bin/nozarashi-engine"
test ! -L "$prefix/bin/nozarashi-transfer"
test ! -d "$prefix/lib/nozarashi"
test ! -d "$prefix/share/licenses/nozarashi"

home="$stage/Upgrade Home"
data="$stage/Upgrade Data"
state="$stage/Upgrade State"
cache="$stage/Upgrade Cache"
upgrade="$stage/Upgrade Prefix"
config="$stage/Upgrade Config"
mkdir -p "$home/.local/share/applications" "$data/applications" "$data/nazorashi" "$state" "$cache" "$config"
mkdir -p "$upgrade/bin" "$upgrade/lib/nazorashi/fonts" "$upgrade/lib/nazorashi/pictures" "$upgrade/share/applications" "$upgrade/share/icons/hicolor/scalable/apps" "$upgrade/share/licenses/nazorashi"
for name in nozarashi nozarashi-engine nozarashi-catalog nozarashi-transfer; do
    old="nazorashi${name#nozarashi}"
    printf old >"$upgrade/lib/nazorashi/$old"
    ln -s "../lib/nazorashi/$old" "$upgrade/bin/$old"
done
printf old >"$upgrade/lib/nazorashi/libwgpu_native.so"
printf old >"$upgrade/lib/nazorashi/fonts/old.ttf"
printf old >"$upgrade/lib/nazorashi/pictures/old.jpg"
printf old >"$upgrade/share/applications/io.github.nazorashi.Nazorashi.desktop"
printf old >"$upgrade/share/icons/hicolor/scalable/apps/io.github.nazorashi.Nazorashi.svg"
for notice in packaging/notices/*; do
    cp "$notice" "$upgrade/share/licenses/nazorashi/${notice##*/}"
done
cp LICENSE "$upgrade/share/licenses/nazorashi/NAZORASHI-LICENSE"
printf '%s\n' '#!/bin/sh' 'exit 0' >"$stage/Old Game"
chmod +x "$stage/Old Game"
HOME="$home" XDG_DATA_HOME="$data" XDG_STATE_HOME="$state" XDG_CACHE_HOME="$cache" XDG_CONFIG_HOME="$config" build/nozarashi-engine add "$stage/Old Game" "Old Game" "" ""
game_id=$(HOME="$home" XDG_DATA_HOME="$data" XDG_STATE_HOME="$state" XDG_CACHE_HOME="$cache" XDG_CONFIG_HOME="$config" build/nozarashi-engine list | jq -er '.[0].id')
HOME="$home" XDG_DATA_HOME="$data" XDG_STATE_HOME="$state" XDG_CACHE_HOME="$cache" XDG_CONFIG_HOME="$config" build/nozarashi-engine shortcut "$game_id"
shortcut=$(find "$data/applications" -maxdepth 1 -name 'nozarashi-*.desktop' -print -quit)
shortcut_key=$(basename "$shortcut" .desktop)
shortcut_key=${shortcut_key#nozarashi-}
old_shortcut="$data/applications/nazorashi-$shortcut_key.desktop"
mv "$shortcut" "$old_shortcut"
shortcut=$old_shortcut
sed "s|$PWD/build/nozarashi-engine|$upgrade/lib/nazorashi/nazorashi-engine|g" "$shortcut" >"$shortcut.new"
mv "$shortcut.new" "$shortcut"
printf 'X-Keep=line\n' >>"$shortcut"
mkdir -p "$data/nazorashi"
printf saved >"$data/nazorashi/settings.json"
printf keep >"$state/keep"
printf keep >"$cache/keep"
HOME="$home" XDG_DATA_HOME="$data" XDG_STATE_HOME="$state" XDG_CACHE_HOME="$cache" XDG_CONFIG_HOME="$config" make install-files PREFIX="$upgrade" DESTDIR= BLOOD=false
test ! -L "$upgrade/bin/nazorashi"
test ! -L "$upgrade/bin/nazorashi-engine"
test ! -L "$upgrade/bin/nazorashi-catalog"
test ! -L "$upgrade/bin/nazorashi-transfer"
test ! -e "$upgrade/lib/nazorashi/nazorashi"
test ! -d "$upgrade/lib/nazorashi"
test ! -e "$upgrade/lib/nozarashi/fonts/old.ttf"
test ! -e "$upgrade/lib/nozarashi/pictures/old.jpg"
test ! -d "$upgrade/share/licenses/nazorashi"
test ! -e "$upgrade/share/applications/io.github.nazorashi.Nazorashi.desktop"
test ! -e "$upgrade/share/icons/hicolor/scalable/apps/io.github.nazorashi.Nazorashi.svg"
test -L "$upgrade/bin/nozarashi"
test -x "$upgrade/bin/nozarashi-engine"
grep -Fq "$upgrade/lib/nazorashi/nazorashi-engine" "$shortcut"
test -e "$shortcut"
HOME="$home" XDG_DATA_HOME="$data" XDG_STATE_HOME="$state" XDG_CACHE_HOME="$cache" XDG_CONFIG_HOME="$config" "$upgrade/lib/nozarashi/nozarashi-engine" tidy
grep -Fq "Exec=\"$upgrade/lib/nozarashi/nozarashi-engine\" play \"$game_id\"" "$shortcut"
grep -Fq "X-Nazorashi-Id=" "$shortcut"
grep -Fq 'X-Keep=line' "$shortcut"
test -e "$shortcut"
test "$(find "$upgrade/share/applications" -type f | wc -l)" -eq 1
test "$(cat "$data/nazorashi/settings.json")" = saved
test "$(cat "$state/keep")" = keep
test "$(cat "$cache/keep")" = keep
HOME="$home" XDG_DATA_HOME="$data" XDG_STATE_HOME="$state" XDG_CACHE_HOME="$cache" XDG_CONFIG_HOME="$config" build/nozarashi-engine list | jq -e --arg id "$game_id" '.[0].id == $id' >/dev/null
HOME="$home" XDG_DATA_HOME="$data" XDG_STATE_HOME="$state" XDG_CACHE_HOME="$cache" XDG_CONFIG_HOME="$config" build/nozarashi-engine remove "$game_id"
test ! -e "$shortcut"
make uninstall PREFIX="$upgrade"
test ! -L "$upgrade/bin/nozarashi"
test ! -d "$upgrade/lib/nozarashi"
test ! -d "$upgrade/share/licenses/nozarashi"
test ! -e "$upgrade/share/applications/io.github.aarsh21.Nozarashi.desktop"
test ! -e "$upgrade/share/icons/hicolor/scalable/apps/io.github.aarsh21.Nozarashi.svg"
test "$(cat "$data/nazorashi/settings.json")" = saved
echo 'Release archive installation, upgrade from the old layout and removal passed.'
