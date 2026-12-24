#!/bin/sh
set -eu
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export HOME="$root/home" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache"
engine=$(realpath "${ENGINE:-build/nazorashi-engine}")
data="$XDG_DATA_HOME/nazorashi"
mkdir -p "$HOME" "$root/bin"
export PATH="$root/bin:$PATH"
cat > "$root/bin/wine" <<'RUN'
#!/bin/bash
if test "$1" = --version; then echo wine-test; exit; fi
. "$(dirname "$1")/steps"
RUN
chmod +x "$root/bin/wine"
installer() {
    mkdir -p "$root/$1"
    printf '%s' "$1" > "$root/$1/setup.exe"
    cat > "$root/$1/steps"
}
run() { "$engine" install "$root/$1/setup.exe" "${2:-}" "{\"title\":\"$3\"}"; }
expect() {
    got=$1
    shift
    printf '%s' "$got" | jq -e "$@" >/dev/null || { printf 'Unexpected report: %s\n' "$got" >&2; exit 1; }
}
installer one <<'RUN'
dir="$WINEPREFIX/drive_c/Games/Summit"
mkdir -p "$dir"
printf game > "$dir/Summit.exe"
printf launcher > "$dir/Launcher.exe"
printf gone > "$dir/unins000.exe"
printf crash > "$dir/CrashReporter.exe"
touch -d 2020-01-01 "$dir"/*
RUN
first="$data/prefixes/summit"
want=$(run one '' Summit)
expect "$want" --arg p "$first" '.prefix == $p and .best == $p + "/drive_c/Games/Summit/Summit.exe" and (.programs | length) == 2'
expect "$(run one '' Summit)" --argjson want "$want" '. == $want'
installer two <<'RUN'
mkdir -p "$WINEPREFIX/drive_c/Tide"
printf a > "$WINEPREFIX/drive_c/Tide/alpha.exe"
printf b > "$WINEPREFIX/drive_c/Tide/beta.exe"
RUN
expect "$(run two '' Summit)" --arg p "$first-2" '.prefix == $p and .best == "" and (.programs | length) == 2'
installer nothing </dev/null
expect "$(run nothing '' Nothing)" '.programs == [] and .best == ""'
installer broken <<'RUN'
exit 7
RUN
if run broken '' Broken 2>"$root/wrong"; then exit 1; fi
grep -q 'code 7' "$root/wrong"
installer late <<'RUN'
mkdir -p "$WINEPREFIX/drive_c/Late"
( exec -a 'C:\users\p\Temp\is-1.tmp\setup.tmp' sleep 1.5 ) &
( sleep 1; printf late > "$WINEPREFIX/drive_c/Late/late.exe" ) &
( exec -a 'C:\windows\system32\services.exe' sleep 20 ) &
RUN
start=$(date +%s)
expect "$(run late '' Late)" '.best | endswith("/late.exe")'
test $(($(date +%s) - start)) -lt 10
installer odd <<'RUN'
mkdir -p "$WINEPREFIX/drive_c/Odd"
printf odd > "$WINEPREFIX/drive_c/Odd/odd.exe"
exit 5
RUN
expect "$(run odd '' Odd)" '.best == "" and (.programs | length) == 1 and (.problem | contains("code 5"))'
printf '{"own_prefix":false}' > "$data/settings.json"
expect "$(run one '' Summit)" --arg p "$data/wineprefix" '.prefix == $p and (.programs | length) == 2'
expect "$(run two '' Tide)" --arg p "$data/wineprefix" '.prefix == $p and all(.programs[]; contains("/Tide/"))'
expect "$(run two "$root/chosen" Tide)" --arg p "$root/chosen" '.prefix == $p'
installer stuck <<'RUN'
( exec -a 'Z:\setup\child.exe' sleep 60 ) &
echo $! > "$HOME/child"
RUN
run stuck '' Stuck >"$root/out" 2>&1 & job=$!
sleep 1.5
test "$(cat "$data/install-phase")" = finish
"$engine" stop installer
code=0
wait "$job" || code=$?
test "$code" = 3
sleep 0.2
left=$(sed -n 's/^State:[[:space:]]*\(.\).*/\1/p' "/proc/$(cat "$HOME/child")/status" 2>/dev/null || true)
case "$left" in "" | Z | X) ;; *) echo "The setup child is still running ($left)" >&2; exit 1 ;; esac
test ! -e "$data/install-phase"
echo 'Separate prefixes, installed programs, late setup children, errors and stopping passed.'
