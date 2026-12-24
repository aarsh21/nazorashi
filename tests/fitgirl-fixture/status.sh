#!/bin/sh
set -eu
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
root=${1:-${FITGIRL_ROOT:-"$repo/build/fitgirl-fixture"}}
case "$root" in
    /*) ;;
    *) root="$PWD/$root" ;;
esac
if [ ! -d "$root" ]; then
    printf 'No fixture at %s. Run make fitgirl-fixture first.\n' "$root" >&2
    exit 1
fi
root=$(cd "$root" && pwd)
FITGIRL_REPO=$repo
FITGIRL_ROOT=$root
export FITGIRL_REPO FITGIRL_ROOT
. "$here/env.sh"
printf 'Fixture root: %s\n' "$root"
printf 'HOME: %s\n' "$HOME"
printf 'Catalog query: Summit\n'
printf 'Magnet: %s\n' "$(head -n 1 "$root/state/magnet-link" 2>/dev/null || true)"
printf '\nSeed files:\n'
for name in setup.exe data.bin fg-01.bin fg-optional-extra.bin; do
    if [ -f "$root/seed/Summit/$name" ]; then
        printf '  %s %s bytes\n' "$name" "$(stat -c %s "$root/seed/Summit/$name")"
    else
        printf '  %s missing\n' "$name"
    fi
done
printf '\nDownloaded files:\n'
downloaded=$(find "$root/home" \( -path "$root/home/.cache" -o -path "$root/home/.local/share/nazorashi/prefixes" \) -prune -o -type f \( -name setup.exe -o -name data.bin -o -name fg-01.bin -o -name fg-optional-extra.bin \) -print 2>/dev/null | sort)
if [ -z "$downloaded" ]; then
    printf '  (none under HOME yet)\n'
else
    printf '%s\n' "$downloaded" | while IFS= read -r file; do
        base=$(basename "$file")
        if cmp -s "$root/seed/Summit/$base" "$file"; then state=match; else state=differs; fi
        printf '  %s %s (%s bytes)\n' "$state" "$file" "$(stat -c %s "$file")"
    done
fi
printf '\nTransfer progress:\n'
progress_files=$(find "$root/home" "$root/state" -type f -name '*.json' -print 2>/dev/null | sort)
progress_found=false
if [ -n "$progress_files" ]; then
    while IFS= read -r file; do
        if jq -e 'type == "object" and has("phase") and has("done") and has("total")' "$file" >/dev/null 2>&1; then
            progress_found=true
            printf '  %s %s\n' "$file" "$(jq -c . "$file")"
        fi
    done <<EOF
$progress_files
EOF
fi
if [ "$progress_found" = false ]; then
    printf '  (none yet)\n'
fi
printf '\nLibrary:\n'
library="$root/home/.local/share/nazorashi/library.json"
if [ -s "$library" ]; then
    if jq -e 'type == "array" and length > 0' "$library" >/dev/null 2>&1; then
        jq -r '.[] | "  \(.id)  \(.title)  \(.path)"' "$library"
    else
        printf '  (empty)\n'
    fi
else
    printf '  (no library.json yet)\n'
fi
printf '\nWine setup files:\n'
prefixes="$root/home/.local/share/nazorashi/prefixes"
if [ -d "$prefixes" ]; then
    prefix_files=$(find "$prefixes" -maxdepth 8 -type f \( -name play.exe -o -name played.txt -o -name unins000.exe \) -print 2>/dev/null | sort)
    if [ -z "$prefix_files" ]; then
        printf '  (no game files yet)\n'
    else
        printf '%s\n' "$prefix_files" | while IFS= read -r file; do
            printf '  %s (%s bytes)\n' "$file" "$(stat -c %s "$file")"
        done
    fi
else
    printf '  (no prefixes yet)\n'
fi
printf '\nServed catalog requests:\n'
if [ -s "$root/state/curl.log" ]; then
    sort -u "$root/state/curl.log" | sed 's/^/  /'
else
    printf '  (none yet)\n'
fi
if [ -s "$root/state/curl-denied.log" ]; then
    printf '\nBlocked external requests:\n'
    sort -u "$root/state/curl-denied.log" | sed 's/^/  /'
fi
if [ -s "$root/state/curl.log" ] && grep -Ev '^https://fitgirl-repacks\.site/|^https://i[0-9]+\.imageban\.ru/out/' "$root/state/curl.log" > "$root/state/unexpected-requests" 2>/dev/null; then
    printf '\nUnexpected served requests:\n'
    sed 's/^/  /' "$root/state/unexpected-requests"
    exit 1
fi
rm -f "$root/state/unexpected-requests"
