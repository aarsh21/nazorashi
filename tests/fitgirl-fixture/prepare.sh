#!/bin/sh
set -eu
repo=$(cd "$(dirname "$0")/../.." && pwd)
if [ "$#" -gt 1 ]; then
    printf 'Usage: %s [ROOT]\n' "$0" >&2
    exit 2
fi
root=${1:-${FITGIRL_ROOT:-"$repo/build/fitgirl-fixture"}}
case "$root" in
    /*) ;;
    *) root="$PWD/$root" ;;
esac
if [ -e "$root" ] && [ ! -d "$root" ]; then
    printf 'Fixture root is not a directory: %s\n' "$root" >&2
    exit 1
fi
if [ -d "$root" ] && [ -n "$(ls -A "$root" 2>/dev/null)" ] && [ ! -f "$root/state/repo-root" ]; then
    printf 'Refusing to use a non-empty directory that is not a fixture root: %s\n' "$root" >&2
    exit 1
fi
for path in build/nazorashi build/nazorashi-engine build/nazorashi-catalog build/nazorashi-transfer build/loopback build/windows-test/setup.exe; do
    if [ ! -f "$repo/$path" ]; then
        printf 'Missing %s/%s. Run make fitgirl-fixture first.\n' "$repo" "$path" >&2
        exit 1
    fi
done
mkdir -p "$root"
root=$(cd "$root" && pwd)
mkdir -p "$root/home" "$root/seed/Summit" "$root/bin" "$root/path" "$root/state" "$root/site" "$root/tmp"
printf '%s\n' "$repo" > "$root/state/repo-root"
ln -sfn "$repo/build/nazorashi" "$root/bin/nazorashi"
ln -sfn "$repo/build/nazorashi-engine" "$root/bin/nazorashi-engine"
ln -sfn "$repo/build/nazorashi-catalog" "$root/bin/nazorashi-catalog"
install -m755 "$repo/tests/fitgirl-fixture/transfer.sh" "$root/bin/nazorashi-transfer"
ln -sfn "$repo/build/fonts" "$root/bin/fonts"
ln -sfn "$repo/build/libwgpu_native.so" "$root/bin/libwgpu_native.so"
install -m755 "$repo/tests/fitgirl-fixture/curl.sh" "$root/path/curl"
install -m755 "$repo/tests/fitgirl-fixture/xdg-open.sh" "$root/path/xdg-open"
if [ ! -f "$root/seed/Summit/setup.exe" ] || [ ! -f "$root/seed/Summit/data.bin" ] || [ ! -f "$root/seed/Summit/fg-01.bin" ] || [ ! -f "$root/seed/Summit/fg-optional-extra.bin" ]; then
    cp "$repo/build/windows-test/setup.exe" "$root/seed/Summit/setup.exe"
    cp "$repo/build/windows-test/setup.exe" "$root/seed/Summit/data.bin"
    head -c 3145728 /dev/zero > "$root/seed/Summit/fg-01.bin"
    head -c 65536 /dev/zero > "$root/seed/Summit/fg-optional-extra.bin"
fi
magnet_link='magnet:?xt=urn:btih:0123456789abcdef0123456789abcdef01234567'
printf '%s\n' "$magnet_link" > "$root/state/magnet-link"
base64 -d "$repo/tests/fitgirl-fixture/poster.jpg.b64" > "$root/site/poster.jpg"
cat > "$root/site/search.rss" <<EOF
<rss version="2.0"><channel>
<item>
<title>Summit</title>
<link>https://fitgirl-repacks.site/summit/</link>
<pubDate>Thu, 24 Dec 2026 12:00:00 +0000</pubDate>
<category><![CDATA[Lossless Repack]]></category>
<description><![CDATA[<p>Genres/Tags: Adventure, Puzzle Company: Fixture Studio Languages: ENG Original Size: 48 MB Repack Size: 24 MB</p>]]></description>
<img class="alignleft" src="https://i1.imageban.ru/out/2026/12/24/0123456789abcdef0123456789abcdef.jpg" />
</item>
</channel></rss>
EOF
cat > "$root/site/search.html" <<EOF
<html><body>
<article class="category-lossless-repack">
<h1 class="entry-title"><a href="https://fitgirl-repacks.site/summit/">Summit</a></h1>
<time datetime="2026-12-24T12:00:00"></time>
<div class="entry-content"><p>Genres/Tags: Adventure, Puzzle Company: Fixture Studio Languages: ENG Original Size: 48 MB Repack Size: 24 MB</p></div>
<img class="alignleft" src="https://i1.imageban.ru/out/2026/12/24/0123456789abcdef0123456789abcdef.jpg" />
</article>
</body></html>
EOF
cat > "$root/site/summit.html" <<EOF
<!doctype html>
<html><head><meta name="description" content="A tiny local test game for the FitGirl fixture."></head><body>
<article class="category-lossless-repack">
<h1 class="entry-title"><a href="https://fitgirl-repacks.site/summit/">Summit</a></h1>
<div class="entry-content">
<p>Genres/Tags: Adventure, Puzzle<br>Company: Fixture Studio<br>Languages: English<br>Original Size: 48 MB<br>Repack Size: 24 MB</p>
<p>Summit is a tiny local test game. It copies one BIN file to a Windows program so the Wine setup can be checked without a real game.</p>
<img src="https://i1.imageban.ru/out/2026/12/24/fedcba9876543210fedcba9876543210.jpg">
<a href="$magnet_link">Download</a>
</div>
</article>
</body></html>
EOF
printf '<rss version="2.0"><channel></channel></rss>\n' > "$root/site/empty.rss"
printf '<html><body>no-results</body></html>\n' > "$root/site/empty.html"
printf 'Prepared %s\n' "$root"
printf 'HOME=%s\n' "$root/home"
printf 'Seed=%s\n' "$root/seed/Summit"
printf 'Magnet=%s\n' "$magnet_link"
printf 'Catalog query: Summit\n'
