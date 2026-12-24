#!/bin/sh
set -eu
if test "${1:-}" != discovery; then exec "$REAL_ENGINE" "$@"; fi
shift
state="$HOME/discovery"
mkdir -p "$state"
test -f "$state/automatic" || echo true > "$state/automatic"
test -f "$state/folders" || echo '[]' > "$state/folders"
test -f "$state/games" || echo '[]' > "$state/games"
echo "$*" >> "$state/calls"
games='[]'
if test -s "$state/fail"; then
    cat "$state/fail" >&2
    exit 1
fi
case "$1" in
    auto)
        sleep "$(cat "$state/delay" 2>/dev/null || echo 0)"
        if test "$(cat "$state/automatic")" = true; then games=$(cat "$state/games"); fi
        ;;
    scan)
        sleep "$(cat "$state/delay" 2>/dev/null || echo 0)"
        games=$(cat "$state/games")
        ;;
    on) echo true > "$state/automatic" ;;
    off) echo false > "$state/automatic" ;;
    add) jq -c --arg path "$2" '. + [$path]' "$state/folders" > "$state/next"; mv "$state/next" "$state/folders" ;;
    remove) jq -c --arg path "$2" '. - [$path]' "$state/folders" > "$state/next"; mv "$state/next" "$state/folders" ;;
    *) exit 2 ;;
esac
jq -cn --argjson automatic "$(cat "$state/automatic")" --argjson folders "$(cat "$state/folders")" --argjson games "$games" '{automatic:$automatic,folders:$folders,games:$games}'
