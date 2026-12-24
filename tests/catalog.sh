#!/bin/sh
set -eu
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export HOME="$root" XDG_CACHE_HOME="$root/cache" PATH="$root:$PATH"
app=${CATALOG:-"$PWD/build/nazorashi-catalog"}
cat > "$root/curl" <<'SH'
#!/bin/sh
for arg do url=$arg; done
printf '%s\n' "$url" >> "$HOME/requests"
case "$url" in
    'https://fitgirl-repacks.site/?s=A%20%26%20B&feed=rss2&cat=5')
        cat <<'FEED'
<rss version="2.0"><channel><item>
    <title>A &#038; B</title><link>https://fitgirl-repacks.site/a-b/</link>
    <category><![CDATA[Lossless Repack]]></category>
    <img class="alignleft" src="https://imageban.ru.attacker.example/logo.jpg">
</item></channel></rss>
FEED
        ;;
    'https://fitgirl-repacks.site/?s=A%20%26%20B&feed=rss2&cat=5&paged=2')
        echo '<rss version="2.0"><item><title>Another</title><link>https://fitgirl-repacks.site/another/</link><category><![CDATA[Lossless Repack]]></category></item></rss>' ;;
    'https://fitgirl-repacks.site/category/lossless-repack/page/2/')
        echo '<article class="category-lossless-repack"><h1 class="entry-title"><a href="https://fitgirl-repacks.site/second/">Second</a></h1></article>' ;;
    'https://fitgirl-repacks.site/category/lossless-repack/page/3/')
        printf 404 >&2
        exit 22 ;;
    'https://fitgirl-repacks.site/?s=offline&feed=rss2&cat=5')
        exit 28 ;;
    'https://fitgirl-repacks.site/?s=fallback&feed=rss2&cat=5')
        echo '<html></html>' ;;
    'https://fitgirl-repacks.site/?s=fallback&cat=5')
        echo '<article class="category-lossless-repack"><h1 class="entry-title"><a href="https://fitgirl-repacks.site/alternate/">Alternate</a></h1></article>' ;;
    'https://fitgirl-repacks.site/a-b/')
        echo '<article id="test"><a href="magnet:?xt=urn:btih:0123456789abcdef0123456789abcdef01234567&#038;ws=http://localhost/">Magnet</a></article>' ;;
    *) exit 22 ;;
esac
SH
cat > "$root/xdg-open" <<'SH'
#!/bin/sh
test "$#" -eq 1
printf '%s\n' "$1" > "$HOME/handoff"
SH
chmod +x "$root/curl" "$root/xdg-open"
"$app" search 'A & B' | jq -e 'length == 1 and .[0].cover == "" and .[0].title == "A & B"' >/dev/null
test "$(wc -l < "$root/requests")" -eq 1
for bad in 0 -1 10001 '2&extra'; do
    if "$app" search '' "$bad" 2>/dev/null; then exit 1; fi
done
test "$(wc -l < "$root/requests")" -eq 1
"$app" search 'A & B' 2 | jq -e 'length == 1 and .[0].title == "Another"' >/dev/null
"$app" search '' 2 | jq -e 'length == 1 and .[0].title == "Second"' >/dev/null
"$app" search '' 3 | jq -e 'length == 0' >/dev/null
"$app" search fallback | jq -e 'length == 1 and .[0].title == "Alternate"' >/dev/null
test "$("$app" resolve 'https://fitgirl-repacks.site/a-b/')" = 'magnet:?xt=urn:btih:0123456789abcdef0123456789abcdef01234567'
test ! -e "$root/handoff"
"$app" open 'https://fitgirl-repacks.site/a-b/'
test "$(cat "$root/handoff")" = https://fitgirl-repacks.site/a-b/
"$app" magnet 'https://fitgirl-repacks.site/a-b/'
test "$(cat "$root/handoff")" = 'magnet:?xt=urn:btih:0123456789abcdef0123456789abcdef01234567'
rm "$root/handoff"
if "$app" open https://fitgirl-repacks.site.example/a-b/ 2>/dev/null; then exit 1; fi
if "$app" magnet 'https://fitgirl-repacks.site/missing/' 2>/dev/null; then exit 1; fi
if "$app" search 'offline' 2>/dev/null; then exit 1; fi
test ! -f "$root/handoff"
echo 'Catalog search, filtering, failure and desktop handoff passed.'
