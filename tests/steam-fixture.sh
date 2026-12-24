#!/bin/sh
set -eu
while [ "$#" -gt 1 ]; do
    if [ "$1" = --output ]; then output=$2; fi
    shift
done
printf '%s\n' "$1" >> "$HOME/requests"
found() {
    printf '{"response":{"metadata":{},"store_items":['
    printf '{"appid":7,"name":"Summit","release":{"steam_release_date":1487959251},"basic_info":{"short_description":"Climb.","developers":[{"name":"Ridge Works"}]},"assets":{"library_capsule":"cover.png"}},'
    printf '{"appid":8,"name":"Valley"},{"appid":9,"name":"Silent"}]}}'
}
case "$1" in
    https://api.steampowered.com/IStoreQueryService/*Nothing*)
        printf '%s' '{"response":{"metadata":{}}}' ;;
    https://api.steampowered.com/IStoreQueryService/*)
        found ;;
    https://api.steampowered.com/IStoreBrowseService/GetItems/v1/*appid%22%3A7%7D*)
        cat <<'JSON'
{"response":{"store_items":[{"appid":7,"success":1,"name":"Summit","tagids":[492,19,21],"platforms":{"windows":true,"steamos_linux":true},"reviews":{"summary_filtered":{"review_count":1284,"percent_positive":96}},"screenshots":{"all_ages_screenshots":[{"filename":"steam/apps/7/ss_1.jpg?t=1"},{"filename":"steam/apps/7/ss_2.jpg?t=1"},{"filename":"steam/apps/7/ss_3.jpg?t=1"},{"filename":"steam/apps/7/ss_4.jpg?t=1"},{"filename":"steam/apps/7/ss_5.jpg?t=1"},{"filename":"../../../evil.jpg"}],"mature_content_screenshots":[{"filename":"steam/apps/7/ss_mature.jpg"}]},"full_description_bbcode":"[h2]The climb[/h2][p][img src=\"x\"][/img]Reach the <b>summit</b> &amp; return. [script][/p][list][*][p]Ropes[/p][/*][*][p]Ice[/p][/*][/list][h2]The descent[/h2][p]A long way down.[/p]"}]}}
JSON
        ;;
    https://api.steampowered.com/IStoreBrowseService/GetItems/v1/*appid%22%3A8%7D*)
        if test ! -e "$HOME/offline"; then touch "$HOME/offline"; echo 'curl: (28) Connection timed out' >&2; exit 28; fi
        printf '%s' '{"response":{"store_items":[{"appid":8,"success":1,"name":"Valley"}]}}' ;;
    https://api.steampowered.com/IStoreBrowseService/GetItems/v1/*appid%22%3A9%7D*)
        touch "$HOME/slow-started"
        sleep 1.5
        printf '%s' '{"response":{"store_items":[{"appid":9,"success":1,"name":"Silent","screenshots":{"all_ages_screenshots":[{"filename":"steam/apps/9/late.jpg"}]}}]}}'
        touch "$HOME/slow-done" ;;
    https://shared.steamstatic.com/store_item_assets/steam/apps/7/cover.png | https://shared.steamstatic.com/store_item_assets/steam/apps/7/ss_[1-4].600x338.jpg | https://shared.steamstatic.com/store_item_assets/steam/apps/7/ss_[1245].1920x1080.jpg)
        cp "$TEST_ART" "$output" ;;
    *) echo 'curl: (22) The requested URL returned error: 404' >&2; exit 22 ;;
esac
