#!/bin/sh
set -eu
root=${FITGIRL_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}
mkdir -p "$root/state"
printf '%s\n' "$*" >> "$root/state/xdg-open.log"
exit 0
