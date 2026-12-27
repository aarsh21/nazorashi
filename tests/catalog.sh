#!/bin/sh
set -eu
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export HOME="$root" XDG_CACHE_HOME="$root/cache" PATH="$root:$PATH"
app=${CATALOG:-"$PWD/build/nozarashi-catalog"}
rejects() {
    status=0
    "$app" "$@" > "$root/rejected" 2>/dev/null || status=$?
    test "$status" -eq 2
    test ! -s "$root/rejected"
}
cat > "$root/curl" <<'SH'
#!/bin/sh
jpeg='/9j/4AAQSkZJRgABAgAAAQABAAD//gAPTGF2YzYzLjEuMTAyAP/bAEMACAQEBAQEBQUFBQUFBgYGBgYGBgYGBgYGBgcHBwgICAcHBwYGBwcICAgICQkJCAgICAkKCgoKDAwLCw4ODhERFP/EAE0AAQEAAAAAAAAAAAAAAAAAAAAFAQEBAQAAAAAAAAAAAAAAAAAABgcQAQAAAAAAAAAAAAAAAAAAAAARAQAAAAAAAAAAAAAAAAAAAAD/wAARCACAAGADASIAAhEAAxEA/9oADAMBAAIRAxEAPwCYAk2ngAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/2Q=='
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
    'https://fitgirl-repacks.site/?s=Hollow%20Knight&feed=rss2&cat=5')
        cat <<'FEED'
<rss version="2.0"><channel>
    <item><title>Hollow Knight: Silksong – v1.0.28322 + 4 DLCs</title><link>https://fitgirl-repacks.site/hollow-knight-silksong/</link><category><![CDATA[Lossless Repack]]></category><description><![CDATA[<p>Genres/Tags: Arcade, Action, Adventure, Jump and run, Side, 2D Company: Team Cherry Languages: RUS/ENG/MULTI10 Original Size: 4.5 GB Repack Size: 2.25 GB</p>]]></description></item>
    <item><title>Hollow Knight – v1.5.78.11833 + 3 DLCs</title><link>https://fitgirl-repacks.site/hollow-knight/</link><category><![CDATA[Lossless Repack]]></category><description>&lt;p&gt;Genres/Tags: Arcade, Action, Metroidvania, 2D Company: Team Cherry Languages: RUS/ENG/MULTI10 Original Size: 3 GB Repack Size: from 1.5 GB&lt;/p&gt;</description></item>
</channel></rss>
FEED
        ;;
    'https://fitgirl-repacks.site/?s=htmlmeta&feed=rss2&cat=5')
        echo '<html></html>' ;;
    'https://fitgirl-repacks.site/?s=htmlmeta&cat=5')
        cat <<'HTML'
<article class="category-lossless-repack"><h1 class="entry-title"><a href="https://fitgirl-repacks.site/htmlmeta/">Html Meta</a></h1><div class="entry-content"><p>Genres/Tags: Puzzle, Casual Company: Test Languages: ENG Original Size: 500 MB Repack Size: 100 MB</p></div></article>
HTML
        ;;
    'https://fitgirl-repacks.site/?s=covercheck&feed=rss2&cat=5')
        cat <<'FEED'
<rss version="2.0"><channel>
    <item><title>First Cover</title><link>https://fitgirl-repacks.site/first-cover/</link><category><![CDATA[Lossless Repack]]></category><img class="alignleft" src="https://i1.imageban.ru/out/2026/05/01/fedcba9876543210fedcba9876543210.jpg"></item>
    <item><title>Second Cover</title><link>https://fitgirl-repacks.site/second-cover/</link><category><![CDATA[Lossless Repack]]></category><img class="alignleft" src="https://imageban.ru.attacker.example/out/2026/05/01/fedcba9876543210fedcba9876543210.jpg"></item>
    <item><title>Third Cover</title><link>https://fitgirl-repacks.site/third-cover/</link><category><![CDATA[Lossless Repack]]></category><img class="alignleft" src="http://i1.imageban.ru/out/2026/05/01/fedcba9876543210fedcba9876543210.jpg"></item>
</channel></rss>
FEED
        ;;
    'https://fitgirl-repacks.site/?s=covercheck&feed=rss2&cat=5&paged=2')
        echo '<rss version="2.0"><item><title>Page Two</title><link>https://fitgirl-repacks.site/page-two/</link><category><![CDATA[Lossless Repack]]></category><img class="alignleft" src="https://i1.imageban.ru/out/2026/05/01/abcdef0123456789abcdef0123456789.jpg"></item></rss>' ;;
    'https://fitgirl-repacks.site/a-b/')
        echo '<article id="test"><a href="magnet:?xt=urn:btih:0123456789abcdef0123456789abcdef01234567&#038;ws=http://localhost/">Magnet</a></article>' ;;
    'https://fitgirl-repacks.site/hollow-knight/')
        cat <<'HTML'
<article class="category-lossless-repack"><h1 class="entry-title"><a href="https://fitgirl-repacks.site/hollow-knight/">Hollow Knight</a></h1><div class="entry-content"><p>Genres/Tags: Arcade, Action, Metroidvania, 2D Company: Team Cherry Languages: RUS/ENG/MULTI10 Original Size: 3 GB Repack Size: from 1.5 GB</p><p>A tiny knight explores a ruined kingdom.</p><script>window.alert("x")</script><img src="https://i1.imageban.ru/out/2026/05/01/fedcba9876543210fedcba9876543210.jpg"><img src="https://i1.imageban.ru.evil.example/out/2026/05/01/fedcba9876543210fedcba9876543210.jpg"><img src="http://i1.imageban.ru/out/2026/05/01/fedcba9876543210fedcba9876543210.jpg"></div></article>
HTML
        ;;
    'https://fitgirl-repacks.site/sparse/')
        echo '<article><div class="entry-content"><p>Just a note.</p></div></article>' ;;
    'https://i1.imageban.ru/out/2026/05/01/fedcba9876543210fedcba9876543210.jpg'|'https://i1.imageban.ru/out/2026/05/01/abcdef0123456789abcdef0123456789.jpg')
        printf '%s' "$jpeg" | base64 -d ;;
    'https://i1.imageban.ru/out/2026/05/01/11111111111111111111111111111111.jpg')
        printf '<html>' ;;
    *) exit 22 ;;
esac
SH
cat > "$root/xdg-open" <<'SH'
#!/bin/sh
test "$#" -eq 1 || exit 1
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
"$app" search 'Hollow Knight' | jq -e 'length == 2 and .[0].title == "Hollow Knight – v1.5.78.11833 + 3 DLCs" and .[1].title == "Hollow Knight: Silksong – v1.0.28322 + 4 DLCs" and .[0].genre == "Arcade, Action, Metroidvania, 2D" and .[1].genre == "Arcade, Action, Adventure, Jump and run, Side, 2D" and .[0].packed == 1610612736 and .[0].original == 3221225472 and .[1].packed == 2415919104 and .[1].original == 4831838208' >/dev/null
"$app" search 'Hollow Knight' 1 '{"genre":"metroidvania"}' | jq -e 'length == 1 and (.[0].title | startswith("Hollow Knight –"))' >/dev/null
"$app" search 'Hollow Knight' 1 '{"min":2000000000,"max":2500000000}' | jq -e 'length == 1 and .[0].title == "Hollow Knight: Silksong – v1.0.28322 + 4 DLCs"' >/dev/null
"$app" search 'Hollow Knight' 1 '{"min":1000000000,"max":2000000000}' | jq -e 'length == 1 and .[0].genre == "Arcade, Action, Metroidvania, 2D"' >/dev/null
"$app" search 'Hollow Knight' 1 '{"min":3000000000,"max":3300000000,"original":true}' | jq -e 'length == 1 and .[0].title == "Hollow Knight – v1.5.78.11833 + 3 DLCs"' >/dev/null
"$app" search 'Hollow Knight' 1 '{"min":3000000000,"max":3300000000,"original":false}' | jq -e 'length == 0' >/dev/null
"$app" search 'Hollow Knight' 1 '{"genre":"action","min":3000000000,"max":3500000000,"original":true}' | jq -e 'length == 1 and .[0].title == "Hollow Knight – v1.5.78.11833 + 3 DLCs"' >/dev/null
"$app" search 'Hollow Knight' 1 '{"genre":"racing"}' | jq -e 'length == 0' >/dev/null
"$app" search 'Hollow Knight genre:Metroidvania min:500mb max:2GB' | jq -e 'length == 1 and .[0].packed == 1610612736' >/dev/null
"$app" search 'Hollow Knight size:original min:4GiB' | jq -e 'length == 1 and .[0].original == 4831838208' >/dev/null
before=$(wc -l < "$root/requests")
if "$app" search 'Hollow Knight min:3GB max:1GB' 2>/dev/null; then exit 1; fi
if "$app" search 'Hollow Knight max:3garbage' 2>/dev/null; then exit 1; fi
if "$app" search 'Hollow Knight' 1 '{"min":-1}' 2>/dev/null; then exit 1; fi
if "$app" search 'Hollow Knight' 1 '{' 2>/dev/null; then exit 1; fi
if "$app" search 'Hollow Knight' 1 '[]' 2>/dev/null; then exit 1; fi
test "$(wc -l < "$root/requests")" -eq "$before"
"$app" search htmlmeta | jq -e 'length == 1 and .[0].genre == "Puzzle, Casual" and .[0].packed == 104857600 and .[0].original == 524288000' >/dev/null
details=$("$app" details 'https://fitgirl-repacks.site/hollow-knight/')
printf '%s' "$details" | jq -e '.genre == "Arcade, Action, Metroidvania, 2D" and .packed == 1610612736 and .original == 3221225472 and (.screens | length == 1)' >/dev/null
printf '%s' "$details" | jq -e '.description | contains("A tiny knight explores a ruined kingdom.")' >/dev/null
printf '%s' "$details" | jq -e '(.description | contains("alert")) | not' >/dev/null
screen=$(printf '%s' "$details" | jq -r '.screens[0]')
test -f "$screen"
case "$screen" in "$root/cache/nozarashi/screens/"*) ;; *) exit 1 ;; esac
if grep -F -e 'evil.example' -e 'http://i1.imageban.ru' "$root/requests"; then exit 1; else test "$?" -eq 1; fi
"$app" details 'https://fitgirl-repacks.site/sparse/' | jq -e '.description == "Just a note." and .genre == "" and .packed == 0 and .original == 0 and .screens == []' >/dev/null
before=$(wc -l < "$root/requests")
if "$app" details 'https://fitgirl-repacks.site.example/a/' 2>/dev/null; then exit 1; fi
if "$app" details 'https://fitgirl-repacks.site/missing/' 2>/dev/null; then exit 1; fi
test "$(wc -l < "$root/requests")" -eq "$((before + 1))"
"$app" search-page 'Hollow Knight min:50GB' 1 | jq -e '.has_rows and .rows == []' >/dev/null
"$app" search-page 'Hollow Knight' 1 | jq -e '.has_rows and (.rows|length == 2)' >/dev/null
"$app" search-page '' 3 | jq -e '(.has_rows|not) and .rows == []' >/dev/null
cover1_url='https://i1.imageban.ru/out/2026/05/01/fedcba9876543210fedcba9876543210.jpg'
cover2_url='https://i1.imageban.ru/out/2026/05/01/abcdef0123456789abcdef0123456789.jpg'
before=$(wc -l < "$root/requests")
"$app" browse covercheck 1 | jq -e --arg cover "$cover1_url" '.has_rows and (.rows | length == 3) and .rows[0].title == "First Cover" and .rows[0].cover == $cover and .rows[1].cover == "" and .rows[2].cover == ""' >/dev/null
test "$(wc -l < "$root/requests")" -eq "$((before + 1))"
test "$(tail -n 1 "$root/requests")" = 'https://fitgirl-repacks.site/?s=covercheck&feed=rss2&cat=5'
"$app" browse covercheck 2 | jq -e --arg cover "$cover2_url" '.has_rows and (.rows | length == 1) and .rows[0].title == "Page Two" and .rows[0].cover == $cover' >/dev/null
test "$(wc -l < "$root/requests")" -eq "$((before + 2))"
test "$(tail -n 1 "$root/requests")" = 'https://fitgirl-repacks.site/?s=covercheck&feed=rss2&cat=5&paged=2'
before=$(wc -l < "$root/requests")
rejects browse covercheck 0
rejects browse covercheck 1 '{"min":-1}'
rejects browse "$(printf '%0513d' 0)"
test "$(wc -l < "$root/requests")" -eq "$before"
before=$(wc -l < "$root/requests")
rejects covers
rejects covers '[]' extra
rejects covers '{'
rejects covers '{}'
rejects covers '["",1]'
rejects covers '[] x'
rejects covers "$(jq -cn '[range(21) | "https://i1.imageban.ru/out/2026/05/01/0123456789abcdef0123456789abcdef.jpg"]')"
test "$(wc -l < "$root/requests")" -eq "$before"
test "$("$app" covers '[]')" = '[]'
"$app" covers "$(jq -cn '[range(20) | ""]')" | jq -e 'length == 20 and all(.[]; . == "")' >/dev/null
test "$(wc -l < "$root/requests")" -eq "$before"
long_cover="https://i1.imageban.ru/out/2026/05/01/$(printf '%0150d' 0).jpg"
"$app" covers "$(printf '["%s"]' "$long_cover")" | jq -e '. == [""]' >/dev/null
test "$(wc -l < "$root/requests")" -eq "$before"
cover1="$root/cache/nozarashi/covers/fedcba9876543210fedcba9876543210.jpg"
cover2="$root/cache/nozarashi/covers/abcdef0123456789abcdef0123456789.jpg"
cover_input='["https://imageban.ru.attacker.example/out/2026/05/01/fedcba9876543210fedcba9876543210.jpg","","http://i1.imageban.ru/out/2026/05/01/fedcba9876543210fedcba9876543210.jpg","https://i1.imageban.ru/out/2026/05/01/fedcba9876543210fedcba9876543210.jpg","https://i1.imageban.ru/out/2026/05/01/zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz.jpg","","https://i1.imageban.ru/out/2026/05/01/abcdef0123456789abcdef0123456789.jpg"]'
"$app" covers "$cover_input" | jq -e --arg cover1 "$cover1" --arg cover2 "$cover2" 'length == 7 and .[0] == "" and .[1] == "" and .[2] == "" and .[3] == $cover1 and .[4] == "" and .[5] == "" and .[6] == $cover2' >/dev/null
test -f "$cover1"
test -f "$cover2"
test "$(find "$root/cache/nozarashi/covers" -type f | wc -l)" -eq 2
test "$(wc -l < "$root/requests")" -eq "$((before + 2))"
before=$(wc -l < "$root/requests")
"$app" covers "$cover_input" | jq -e --arg cover1 "$cover1" --arg cover2 "$cover2" 'length == 7 and .[0] == "" and .[1] == "" and .[2] == "" and .[3] == $cover1 and .[4] == "" and .[5] == "" and .[6] == $cover2' >/dev/null
test "$(wc -l < "$root/requests")" -eq "$before"
invalid_image='https://i1.imageban.ru/out/2026/05/01/11111111111111111111111111111111.jpg'
before=$(wc -l < "$root/requests")
"$app" covers "[\"$invalid_image\"]" | jq -e '. == [""]' >/dev/null
test "$(wc -l < "$root/requests")" -eq "$((before + 1))"
test ! -e "$root/cache/nozarashi/covers/11111111111111111111111111111111.jpg"
rm "$cover1"
before=$(wc -l < "$root/requests")
"$app" covers "[\"$cover1_url\",\"$invalid_image\",\"$cover2_url\",\"$cover1_url\",\"$invalid_image\"]" | jq -e --arg a "$cover1" --arg b "$cover2" '. == [$a,"",$b,$a,""]' >/dev/null
test -f "$cover1"
test "$(wc -l < "$root/requests")" -eq "$((before + 2))"
old_cover_dir="$root/oldcache/nazorashi/covers"
mkdir -p "$old_cover_dir"
printf cached > "$old_cover_dir/fedcba9876543210fedcba9876543210.jpg"
XDG_CACHE_HOME="$root/oldcache" "$app" covers "[\"$cover1_url\"]" | jq -e --arg p "$old_cover_dir/fedcba9876543210fedcba9876543210.jpg" '. == [$p]' >/dev/null
mkdir -p "$root/oldcache/nozarashi/covers"
XDG_CACHE_HOME="$root/oldcache" "$app" covers "[\"$cover2_url\"]" | jq -e --arg p "$root/oldcache/nozarashi/covers/abcdef0123456789abcdef0123456789.jpg" '. == [$p]' >/dev/null
echo 'Catalog search, filtering, pagination, browse, covers, caching, failure and desktop handoff passed.'
