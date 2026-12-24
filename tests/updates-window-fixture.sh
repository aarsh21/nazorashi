#!/bin/sh
set -eu
mock=${UPDATE_MOCK:?}
case "${1:-}" in
    update-*) ;;
    *) exec "$UPDATE_ENGINE" "$@" ;;
esac
printf '%s %s %s\n' "$(basename "$(dirname "$0")")" "$1" "${2:-}" >> "$mock/calls"
report() {
    jq "$1" "$mock/report" > "$mock/report.$$"
    mv "$mock/report.$$" "$mock/report"
}
step="$1"
test "$step" != update-check || step="$1-${2:-}"
while test -e "$mock/hold-$step"; do sleep 0.05; done
if test -e "$mock/fail-$step"; then
    cat "$mock/fail-$step" >&2
    test ! -e "$mock/lose-archive" || report '.ready = false'
    exit 1
fi
case "$step" in
    update-check-local)
        cat "$mock/report"
        report '.fresh = false'
        exit 0 ;;
    update-check-auto) test ! -e "$mock/auto" || cp "$mock/auto" "$mock/report" ;;
    update-check-manual) test ! -e "$mock/manual" || cp "$mock/manual" "$mock/report" ;;
    update-auto) if test "$2" = on; then report '.automatic = true'; else report '.automatic = false'; fi ;;
    update-stage) report '.ready = true' ;;
    update-apply)
        report '.current = .latest | .current_notes = .notes | .latest = "" | .notes = "" | .ready = false | .bytes = 0 | .fresh = true'
        cat "$mock/next"
        exit 0 ;;
esac
cat "$mock/report"
