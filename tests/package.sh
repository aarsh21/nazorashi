#!/bin/sh
set -eu
archive="nazorashi-linux-$(uname -m)"
(cd dist && sha256sum --check "$archive.tar.gz.sha256" install.sh.sha256)
if test "$(id -u)" -ne 0; then sh tests/bootstrap.sh; fi
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "dist/$archive.tar.gz" -C "$stage"
tar -tzf "dist/$archive.tar.gz" >"$stage/files"
sed -n 1p "$stage/files" | grep -Fxq "$archive/build/libwgpu_native.so"
for image in cartridge disc lens; do grep -Fxq "$archive/build/art/$image.png" "$stage/files"; done
cd "$stage/$archive"
prefix="$stage/Install Root"
mkdir -p "$prefix/bin"
ln -s unrelated "$prefix/bin/nazorashi"
if make install PREFIX="$prefix" BLOOD=false >"$stage/collision" 2>&1; then exit 1; fi
test "$(readlink "$prefix/bin/nazorashi")" = unrelated
rm "$prefix/bin/nazorashi"
mkdir -p "$prefix/lib/nazorashi/art"
touch "$prefix/lib/nazorashi/art/cartridge.png"
make install PREFIX="$prefix" BLOOD=false
desktop-file-validate "$prefix/share/applications/io.github.nazorashi.Nazorashi.desktop"
test -x "$prefix/bin/nazorashi"
test -f "$prefix/share/icons/hicolor/scalable/apps/io.github.nazorashi.Nazorashi.svg"
cmp build/libwgpu_native.so "$prefix/lib/nazorashi/libwgpu_native.so"
test ! -e "$prefix/lib/nazorashi/art"
for font in build/fonts/*; do
    test ! -f "$font" || cmp "$font" "$prefix/lib/nazorashi/fonts/${font##*/}"
done
for theme in dark light; do
    cmp "build/pictures/empty-$theme.jpg" "$prefix/lib/nazorashi/pictures/empty-$theme.jpg"
done
readelf -d "$prefix/lib/nazorashi/nazorashi" | grep -E 'R(UN)?PATH' | grep -Fq '[$ORIGIN]'
LC_ALL=C ldd -r "$prefix/lib/nazorashi/nazorashi" >"$stage/libraries" 2>&1
grep -Fq "$prefix/lib/nazorashi/libwgpu_native.so" "$stage/libraries"
if grep -E 'not found|undefined symbol' "$stage/libraries"; then exit 1; fi
for notice in packaging/notices/*; do
    cmp "$notice" "$prefix/share/licenses/nazorashi/${notice##*/}"
done
cmp LICENSE "$prefix/share/licenses/nazorashi/NAZORASHI-LICENSE"
for name in nazorashi nazorashi-engine nazorashi-catalog nazorashi-transfer; do
    cmp "build/$name" "$prefix/lib/nazorashi/$name"
    test -x "$prefix/bin/$name"
    test "$(readlink "$prefix/bin/$name")" = "../lib/nazorashi/$name"
done
HOME="$stage" XDG_DATA_HOME="$stage/data" "$prefix/bin/nazorashi-engine" list | jq -e 'length == 0' >/dev/null
code=0
"$prefix/bin/nazorashi-transfer" 2>/dev/null || code=$?
test "$code" -eq 2
make uninstall PREFIX="$prefix"
test ! -L "$prefix/bin/nazorashi"
test ! -L "$prefix/bin/nazorashi-catalog"
test ! -L "$prefix/bin/nazorashi-engine"
test ! -L "$prefix/bin/nazorashi-transfer"
test ! -d "$prefix/lib/nazorashi"
test ! -d "$prefix/share/licenses/nazorashi"
echo 'Release archive installation and removal passed.'
