#!/bin/sh
set -eu
case "$(uname -m)" in
    x86_64) arch=amd64 ;;
    aarch64) arch=arm64 ;;
    *) echo "Unsupported Debian architecture" >&2; exit 1 ;;
esac
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
make install-files PREFIX=/usr DESTDIR="$stage"
install -d -m755 "$stage/DEBIAN"
sed "s/@ARCH@/$arch/" packaging/debian.control > "$stage/DEBIAN/control"
chmod 755 "$stage"
mkdir -p dist
file="nazorashi_$(awk '/^Version:/ { print $2 }' packaging/debian.control)_$arch.deb"
dpkg-deb --root-owner-group --build "$stage" "dist/$file"
cd dist
sha256sum "$file" > "$file.sha256"
