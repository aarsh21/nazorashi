#!/bin/sh
set -eu
if [ "$#" -gt 0 ]; then
    printf 'Usage: FITGIRL_ROOT=DIR %s\n' "$0" >&2
    exit 2
fi
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
root=${FITGIRL_ROOT:-"$repo/build/fitgirl-fixture"}
sh "$here/prepare.sh" "$root" >/dev/null
FITGIRL_REPO=$repo
FITGIRL_ROOT=$root
export FITGIRL_REPO FITGIRL_ROOT
. "$here/env.sh"
printf 'Fixture root: %s\n' "$root" >&2
printf 'HOME: %s\n' "$HOME" >&2
printf 'Search the catalog for Summit.\n' >&2
printf 'Magnet: %s\n' "$(head -n 1 "$root/state/magnet-link")" >&2
printf 'Check results with: sh %s %s\n' "$here/status.sh" "$root" >&2
exec "$repo/build/nazorashi"
