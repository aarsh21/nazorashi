#!/bin/sh
set -eu
while [ "$#" -gt 1 ]; do
    if [ "$1" = --output ]; then output=$2; fi
    shift
done
printf "%s\n" "$1" >> "$HOME/requests"
case "$1" in
    'https://fitgirl-repacks.site/?s=Delayed&feed=rss2&cat=5')
        touch "$HOME/started"
        sleep 1
        printf '%s\n' '<rss version="2.0"><item><title>Stale</title><link>https://fitgirl-repacks.site/stale/</link><category><![CDATA[Lossless Repack]]></category></item></rss>'
        touch "$HOME/late" ;;
    'https://fitgirl-repacks.site/?s=Offline&feed=rss2&cat=5')
        if test ! -e "$HOME/offline"; then touch "$HOME/offline"; exit 28; fi
        printf '%s\n' '<rss version="2.0"><channel></channel></rss>'
        touch "$HOME/empty" ;;
    'https://fitgirl-repacks.site/?s=Summit&feed=rss2&cat=5')
        printf '%s\n' '<rss version="2.0"><item><title>Summit – v1.2 + 4 DLCs</title><link>https://fitgirl-repacks.site/summit/</link><category><![CDATA[Lossless Repack]]></category><pubDate>Fri, 01 May 2026 12:00:00 +0000</pubDate><img class="alignleft" src="https://i1.imageban.ru/out/2026/05/01/0123456789abcdef0123456789abcdef.jpg"></item></rss>'
        touch "$HOME/page1" ;;
    'https://fitgirl-repacks.site/?s=Summit&feed=rss2&cat=5&paged=2')
        printf '%s\n' '<rss version="2.0"><item><title>Valley</title><link>https://fitgirl-repacks.site/valley/</link><category><![CDATA[Lossless Repack]]></category></item></rss>'
        touch "$HOME/page2" ;;
    'https://fitgirl-repacks.site/?s=Summit&feed=rss2&cat=5&paged=3')
        printf 404 >&2
        touch "$HOME/page3"
        exit 22 ;;
    'https://i1.imageban.ru/out/2026/05/01/0123456789abcdef0123456789abcdef.jpg')
        printf '%s' '/9j/4AAQSkZJRgABAgAAAQABAAD//gAPTGF2YzYzLjEuMTAyAP/bAEMACAQEBAQEBQUFBQUFBgYGBgYGBgYGBgYGBgcHBwgICAcHBwYGBwcICAgICQkJCAgICAkJCgoKDAwLCw4ODhERFP/EAE0AAQEAAAAAAAAAAAAAAAAAAAAFAQEBAQAAAAAAAAAAAAAAAAAABgcQAQAAAAAAAAAAAAAAAAAAAAARAQAAAAAAAAAAAAAAAAAAAAD/wAARCACAAGADASIAAhEAAxEA/9oADAMBAAIRAxEAPwCYAk2ngAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/2Q==' | base64 -d ;;
    'https://fitgirl-repacks.site/summit/')
        touch "$HOME/resolved"
        printf '%s\n' '<article id="test"><a href="magnet:?xt=urn:btih:0123456789abcdef0123456789abcdef01234567&#038;ws=http://localhost/">Magnet</a></article>' ;;
    https://api.steampowered.com/IStoreQueryService/SearchSuggestions/*Summit*)
        if test "${STORE_NO_COVER:-0}" = 1; then
            printf '%s' '{"response":{"metadata":{},"store_items":[{"appid":7,"name":"Summit"}]}}'
            touch "$HOME/no-cover"
        else
            printf '%s' '{"response":{"metadata":{},"store_items":[{"appid":7,"name":"Summit","assets":{"library_capsule":"cover.png"}}]}}'
        fi ;;
    https://shared.steamstatic.com/store_item_assets/steam/apps/7/cover.png)
        cp "$TEST_ART" "$output" ;;
    *) exit 22 ;;
esac
