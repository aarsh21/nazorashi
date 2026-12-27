#!/bin/sh
set -eu
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export HOME="$root/home" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache"
engine=$(realpath "${ENGINE:-build/nozarashi-engine}")
data="$XDG_DATA_HOME/nozarashi"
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
native() { sh "$(dirname "$0")/linux-setup.sh" "$root/$1.sh" "$2 (GOG.com)"; }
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
mkdir -p "$WINEPREFIX/drive_c"
exit 7
RUN
if run broken '' Broken >"$root/end" 2>"$root/wrong"; then exit 1; fi
expect "$(cat "$root/end")" --arg p "$data/prefixes/broken" '.step == "setup" and .folder == $p and .left == 0'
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
expect "$("$engine" install-progress)" '.step == "finish" and .seconds >= 1 and .total == 0'
"$engine" stop installer
code=0
wait "$job" || code=$?
test "$code" = 3
sleep 0.2
left=$(sed -n 's/^State:[[:space:]]*\(.\).*/\1/p' "/proc/$(cat "$HOME/child")/status" 2>/dev/null || true)
case "$left" in "" | Z | X) ;; *) echo "The setup child is still running ($left)" >&2; exit 1 ;; esac
test ! -e "$data/install-progress.json"
installer owned <<'RUN'
dir="$WINEPREFIX/drive_c/GOG Games/Tide"
mkdir -p "$dir/DOSBOX"
printf game > "$dir/Tide.exe"
printf dos > "$dir/DOSBOX/dosbox.exe"
cat > "$dir/goggame-7.info" <<'INFO'
{"gameId":"7","rootGameId":"7","name":"Tide: Gold","playTasks":[{"type":"FileTask","isPrimary":true,"path":"DOSBOX\\dosbox.exe","workingDir":"DOSBOX","arguments":"-conf \"..\\my tide.conf\" -c exit"}]}
INFO
RUN
own=$(run owned "$root/owned prefix" Tide)
expect "$own" --arg d "$root/owned prefix/drive_c/GOG Games/Tide/DOSBOX" '.title == "Tide: Gold" and .best == $d + "/dosbox.exe" and .cwd == $d and (.launch | startswith("%command% ")) and (.launch | endswith("\"-c\" \"exit\""))'
native tide 'Tide Pool' <<'RUN'
test -t 0 && test "$MOJOSETUP_UI" = stdio || exit 9
for word do case $word in --destination=*) to=${word#*=} ;; esac; done
printf '%s\n' "$@" > "$HOME/words"
mkdir -p "$to"
cp "$HOME/plain/start.sh" "$to"
RUN
mkdir "$HOME/plain"
printf '#!/bin/sh\ntouch "$HOME/played"\n' > "$HOME/plain/start.sh"
chmod +x "$HOME/plain/start.sh"
expect "$("$engine" install "$root/tide.sh" '' '{}')" --arg d "$HOME/Games/Tide Pool" '.best == $d + "/start.sh" and .programs == [.best] and .prefix == "" and .problem == ""'
test "$(sed '$d' "$HOME/words" | tr '\n' ' ')" = '--i-agree-to-all-licenses --noreadme --nooptions --noprompt '
odd="$root/It's \$(touch $root/bad)  *"
expect "$("$engine" install "$root/tide.sh" '' "$(jq -cn --arg f "$odd" '{folder: $f}')")" --arg d "$(realpath -m "$odd")" '.best == $d + "/start.sh"'
test ! -e "$root/bad"
if "$engine" install "$root/tide.sh" '' "$(jq -cn --arg f "$odd" '{folder: $f}')" >"$root/end" 2>"$root/wrong"; then exit 1; fi
grep -q 'already has files' "$root/wrong"
expect "$(cat "$root/end")" '.step == "prepare" and .left == 0'
expect "$("$engine" install "$root/tide.sh" '' "$(jq -cn --arg f "$root/Tide Pool" '{title: "Tide Pool Deluxe", folder: $f}')")" --arg d "$root/Tide Pool" '.best == $d + "/start.sh"'
native window 'Own Window' <<'RUN'
test -t 0 && exit 9
test -z "${MOJOSETUP_UI:-}" && test $# = 1 || exit 8
to=${1#*=}
mkdir -p "$to"
cp "$HOME/plain/start.sh" "$to"
RUN
expect "$("$engine" install "$root/window.sh" '' '{"window":true}')" '.best | endswith("/Own Window/start.sh")'
native asks 'Asking' <<'RUN'
printf 'NOTICE: The disk went away\n[hit enter]\n'
read -r answer || true
exit 4
RUN
if timeout 20 "$engine" install "$root/asks.sh" '' '{}' >"$root/end" 2>"$root/wrong"; then exit 1; fi
grep -q 'The disk went away' "$root/wrong"
expect "$(cat "$root/end")" --arg l "$data/logs/installer.log" '.step == "setup" and .left == 0 and .log == $l'
native slow 'Slow Copy' <<'RUN'
to=${5#*=}
mkdir -p "$to"
head -c 100000 /dev/zero > "$to/half.dat"
exec sleep 60
RUN
"$engine" install "$root/slow.sh" '' '{}' >"$root/end" 2>/dev/null & job=$!
sleep 1
expect "$("$engine" install-progress)" '.step == "setup" and .written == 100000 and .total > 200000 and .seconds >= 1'
"$engine" stop installer
code=0
wait "$job" || code=$?
test "$code" = 3
expect "$(cat "$root/end")" --arg d "$HOME/Games/Slow Copy" '.step == "setup" and .folder == $d and .left == 100000'
expect "$("$engine" inspect "$root/slow.sh" '')" --arg d "$HOME/Games/Slow Copy 2" '.folder == $d and .occupied == false'
kept() { "$engine" install "$1" '' "$(jq -cn --arg t "$2" '{title: $t, store: "Shop", keep: true}')"; }
wait_for() {
    tries=0
    until "$@" >/dev/null 2>&1; do
        tries=$((tries + 1))
        test "$tries" -lt 100 || { echo "Gave up waiting for: $*" >&2; exit 1; }
        sleep 0.1
    done
}
pending() { "$engine" install-pending | jq -e "$@" >/dev/null; }
rm "$data/settings.json"
pending '. == []'
installer left <<'RUN'
touch "$HOME/left-started"
while test ! -e "$HOME/left-go"; do sleep 0.05; done
mkdir -p "$WINEPREFIX/drive_c/Left"
printf game > "$WINEPREFIX/drive_c/Left/Left.exe"
RUN
setup="$root/left/setup.exe"
mkfifo "$root/pipe"
kept "$setup" Left >"$root/pipe" & job=$!
exec 3<"$root/pipe"
wait_for test -e "$HOME/left-started"
exec 3<&-
pending --arg s "$setup" '. == [{setup: $s, title: "Left", store: "Shop", kind: "windows", window: false}]'
if kept "$setup" Left 2>"$root/wrong"; then exit 1; fi
grep -q 'already running' "$root/wrong"
"$engine" install-forget "$setup"
pending 'length == 1'
"$engine" install-wait "$setup" >"$root/rejoined" & again=$!
touch "$HOME/left-go"
wait "$job" || true
wait "$again"
best="$data/prefixes/left/drive_c/Left/Left.exe"
expect "$(cat "$root/rejoined")" --arg b "$best" '.best == $b and .problem == ""'
expect "$("$engine" install-wait "$setup")" --arg b "$best" '.best == $b'
for turn in first second; do "$engine" add "$best" Left "$data/prefixes/left" '' '' '' Shop '' ''; done
expect "$("$engine" list)" --arg b "$best" '[.[] | select(.path == $b)] | length == 1'
pending '. == []'
installer crashed <<'RUN'
( exec -a 'Z:\\setup\\copy.exe' sh -c 'touch "$HOME/crash-started"; while test ! -e "$HOME/crash-go"; do sleep 0.05; done; mkdir -p "$WINEPREFIX/drive_c/Crashed"; printf game > "$WINEPREFIX/drive_c/Crashed/Crashed.exe"' ) &
wait
RUN
setup="$root/crashed/setup.exe"
crash() {
    rm -f "$HOME/crash-started" "$HOME/crash-go"
    "$engine" install "$setup" '' '{"title":"Crashed","keep":true}' >/dev/null 2>&1 & job=$!
    wait_for test -e "$HOME/crash-started"
    kill -KILL "$job"
    wait "$job" 2>/dev/null || true
    pending 'length == 1'
}
crash
"$engine" install-wait "$setup" >"$root/rejoined" & again=$!
wait_for sh -c '"$0" install-progress | jq -e ".step == \"setup\""' "$engine"
touch "$HOME/crash-go"
wait "$again"
expect "$(cat "$root/rejoined")" '.best == "" and (.programs | length) == 1 and (.problem | contains("interrupted"))'
pending 'length == 1'
"$engine" install-forget "$setup"
pending '. == []'
rm -rf "$data/prefixes/crashed"
crash
"$engine" install-wait "$setup" >/dev/null 2>&1 & again=$!
wait_for "$engine" stop installer
code=0
wait "$again" || code=$?
test "$code" = 3
pending '. == []'
installer gone </dev/null
mkdir -p "$data/setups"
printf 'not json' > "$data/setups/damaged.json"
if kept "$root/gone/setup.exe" Gone >/dev/null; then pending 'length == 1'; else exit 1; fi
native cut 'Cut Short' <<'RUN'
kill -KILL "$(cat "$HOME/cut-engine")"
exit 4
RUN
sh -c 'echo $$ > "$HOME/cut-engine"; exec "$0" install "$1" "" "{\"title\":\"Cut Short\",\"keep\":true}"' "$engine" "$root/cut.sh" >/dev/null 2>&1 || true
pending --arg s "$root/cut.sh" '.[0] | .setup == $s and .kind == "linux"'
if "$engine" install-wait "$root/cut.sh" >"$root/end" 2>"$root/wrong"; then exit 1; fi
expect "$(cat "$root/end")" --arg d "$HOME/Games/Cut Short" '.step == "setup" and .folder == $d and .left == 0'
grep -q 'interrupted' "$root/wrong"
"$engine" install-forget "$root/cut.sh"
pending 'length == 1'
echo 'Separate prefixes, installed programs, late setup children, GOG start tasks, a stand-in Linux installer, progress, errors, stopping and unfinished setups passed.'
