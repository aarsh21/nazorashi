#!/bin/sh
set -eu
root=${FITGIRL_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}
state="$root/state"
site="$root/site"
mkdir -p "$state"
out=""
url=""
while [ "$#" -gt 0 ]; do
    case "$1" in
        --output|-o)
            if [ "$#" -ge 2 ]; then out=$2; shift 2; else shift; fi
            ;;
        --write-out|-w|--max-time|-m|--connect-timeout|--max-filesize|--proto|--proto-redir|--retry|--retry-delay|--retry-max-time|--header|-H|--user-agent|-A|--max-redirs|--resolve|--connect-to|--limit-rate|--interface)
            if [ "$#" -ge 2 ]; then shift 2; else shift; fi
            ;;
        --compressed|--globoff|--fail|--silent|--show-error|-q|-s|-S|-f|-L|--location|--remove-on-error|--create-dirs)
            shift
            ;;
        --)
            shift
            if [ "$#" -gt 0 ]; then url=$1; shift; fi
            break
            ;;
        -*)
            shift
            ;;
        *)
            url=$1
            shift
            ;;
    esac
done
if [ -z "$url" ]; then
    printf 'curl: no URL specified\n' >&2
    exit 2
fi
emit() {
    printf '%s\n' "$url" >> "$state/curl.log"
    if [ -n "$out" ]; then
        mkdir -p "$(dirname "$out")"
        cp "$1" "$out"
    else
        cat "$1"
    fi
}
deny() {
    printf '%s\n' "$url" >> "$state/curl-denied.log"
    printf 'curl: (22) blocked by fixture: %s\n' "$url" >&2
    exit 22
}
lower=$(printf '%s' "$url" | tr 'ABCDEFGHIJKLMNOPQRSTUVWXYZ' 'abcdefghijklmnopqrstuvwxyz')
case "$lower" in
    "https://fitgirl-repacks.site/category/lossless-repack/"|"https://fitgirl-repacks.site/category/lossless-repack/page/1/")
        emit "$site/search.rss"
        ;;
    https://fitgirl-repacks.site/category/lossless-repack/page/*)
        emit "$site/empty.rss"
        ;;
    "https://fitgirl-repacks.site/summit/")
        emit "$site/summit.html"
        ;;
    "https://fitgirl-repacks.site/?s="*)
        page=1
        case "$lower" in
            *"&paged=1"*) page=1 ;;
            *"&paged="*) page=0 ;;
        esac
        if [ "$page" -eq 0 ]; then
            case "$lower" in
                *"feed=rss2"*) emit "$site/empty.rss" ;;
                *) emit "$site/empty.html" ;;
            esac
        else
            case "$lower" in
                *summit*|*fixture*)
                    case "$lower" in
                        *"feed=rss2"*) emit "$site/search.rss" ;;
                        *) emit "$site/search.html" ;;
                    esac
                    ;;
                *)
                    case "$lower" in
                        *"feed=rss2"*) emit "$site/empty.rss" ;;
                        *) emit "$site/empty.html" ;;
                    esac
                    ;;
            esac
        fi
        ;;
    https://i*.imageban.ru/out/*)
        emit "$site/poster.jpg"
        ;;
    *)
        deny
        ;;
esac
