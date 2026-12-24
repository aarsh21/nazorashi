#!/bin/sh
set -eu
if test "${1:-}" != discovery; then exec "$REAL_ENGINE" "$@"; fi
shift
state="$HOME/discovery"
mkdir -p "$state"
test -f "$state/automatic" || echo true > "$state/automatic"
test -f "$state/folders" || echo '[]' > "$state/folders"
test -f "$state/games" || echo '[]' > "$state/games"
test -f "$state/wide" || echo true > "$state/wide"
test -f "$state/wider-games" || echo '[]' > "$state/wider-games"
found() {
    if test "$(cat "$state/wide")" = true; then jq -cs add "$state/games" "$state/wider-games"; else cat "$state/games"; fi
}
echo "$*" >> "$state/calls"
games='[]'
if test -s "$state/fail"; then
    cat "$state/fail" >&2
    exit 1
fi
case "$1" in
    auto)
        sleep "$(cat "$state/delay" 2>/dev/null || echo 0)"
        if test "$(cat "$state/automatic")" = true; then games=$(found); fi
        ;;
    scan)
        sleep "$(cat "$state/delay" 2>/dev/null || echo 0)"
        games=$(found)
        ;;
    on) echo true > "$state/automatic" ;;
    wider) echo true > "$state/wide" ;;
    standard) echo false > "$state/wide" ;;
    off) echo false > "$state/automatic" ;;
    add) jq -c --arg path "$2" '. + [$path]' "$state/folders" > "$state/next"; mv "$state/next" "$state/folders" ;;
    remove) jq -c --arg path "$2" '. - [$path]' "$state/folders" > "$state/next"; mv "$state/next" "$state/folders" ;;
    *) exit 2 ;;
esac
jq -cn --argjson automatic "$(cat "$state/automatic")" --argjson wide "$(cat "$state/wide")" --argjson folders "$(cat "$state/folders")" --argjson games "$games" '{automatic:$automatic,wide:$wide,folders:$folders,games:$games}'
