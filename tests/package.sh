#!/bin/sh
set -eu
archive="nazorashi-linux-$(uname -m)"
(cd dist && sha256sum --check "$archive.tar.gz.sha256" install.sh.sha256)
if test "$(id -u)" -ne 0; then sh tests/bootstrap.sh; fi
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "dist/$archive.tar.gz" -C "$stage"
cd "$stage/$archive"
prefix="$stage/Install Root"
mkdir -p "$prefix/bin"
ln -s unrelated "$prefix/bin/nazorashi"
if make install PREFIX="$prefix" BLOOD=false >"$stage/collision" 2>&1; then exit 1; fi
test "$(readlink "$prefix/bin/nazorashi")" = unrelated
rm "$prefix/bin/nazorashi"
make install PREFIX="$prefix" BLOOD=false
desktop-file-validate "$prefix/share/applications/io.github.nazorashi.Nazorashi.desktop"
test -x "$prefix/bin/nazorashi"
test -f "$prefix/share/icons/hicolor/scalable/apps/io.github.nazorashi.Nazorashi.svg"
for image in cartridge disc lens; do
    cmp "build/art/$image.png" "$prefix/lib/nazorashi/art/$image.png"
done
for notice in packaging/notices/*; do
    cmp "$notice" "$prefix/share/licenses/nazorashi/${notice##*/}"
done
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
echo 'Release archive installation and removal passed.'
