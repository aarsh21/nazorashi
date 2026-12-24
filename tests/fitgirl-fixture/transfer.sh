#!/bin/sh
set -eu
root=${FITGIRL_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}
repo=$(cat "$root/state/repo-root")
loopback="$repo/build/loopback"
seed="$root/seed"
expected=$(head -n 1 "$root/state/magnet-link")
expected_hash=${expected#magnet:?xt=urn:btih:}
if [ ! -x "$loopback" ]; then
    printf 'Missing %s. Run make fitgirl-fixture first.\n' "$loopback" >&2
    exit 1
fi
check_magnet() {
    case "$1" in
        "magnet:?xt=urn:btih:$expected_hash"|"magnet:?xt=urn:btih:$expected_hash&"*)
            return 0
            ;;
        *)
            printf 'Unexpected magnet for this fixture. Expected %s\n' "$expected" >&2
            return 1
            ;;
    esac
}
if [ "${1:-}" = "files" ]; then
    if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
        printf 'Expected files MAGNET [STOP_PATH].\n' >&2
        exit 2
    fi
    source_arg=$2
    stop_path=${3:-}
    if [ -z "$source_arg" ]; then
        printf 'Expected files MAGNET [STOP_PATH].\n' >&2
        exit 2
    fi
    check_magnet "$source_arg" || exit 1
    if [ -n "$stop_path" ] && [ -e "$stop_path" ]; then
        exit 3
    fi
    listing="$root/state/files-$$.json"
    trap 'rm -f -- "$listing"' EXIT HUP INT TERM
    HOME="$seed" "$loopback" files "$listing" || exit $?
    if [ -n "$stop_path" ] && [ -e "$stop_path" ]; then
        exit 3
    fi
    cat "$listing"
    printf '\n'
    exit 0
fi
if [ "$#" -ne 3 ] && [ "$#" -ne 4 ]; then
    printf 'Expected a magnet, destination and progress file.\n' >&2
    exit 2
fi
source_arg=$1
dest=$2
progress=$3
if [ -z "$source_arg" ] || [ -z "$dest" ] || [ -z "$progress" ]; then
    printf 'Expected a magnet, destination and progress file.\n' >&2
    exit 2
fi
check_magnet "$source_arg" || exit 1
opts=""
if [ "$#" -eq 4 ]; then
    opts=$4
    if [ -z "$opts" ]; then
        printf 'Expected valid transfer options.\n' >&2
        exit 2
    fi
fi
rate=${FITGIRL_RATE:-524288}
case "$rate" in
    ''|*[!0-9]*) rate=524288 ;;
esac
if [ -z "$opts" ]; then
    opts="{\"download\":$rate}"
elif [ "$rate" -gt 0 ] && printf '%s' "$opts" | jq -e 'type == "object"' >/dev/null 2>&1; then
    opts=$(printf '%s' "$opts" | jq -c --argjson rate "$rate" 'if (.download // 0) == 0 then .download = $rate else . end')
fi
HOME="$seed" "$loopback" "$source_arg" "$dest" "$progress" "$opts"
