#!/bin/sh
set -eu
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export HOME="$root" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache"
engine=$(realpath "${NAZORASHI_ENGINE:-build/nazorashi-engine}")
pack="$root/A Game ' ; &"
other="$root/Other folder"
prefix="$root/custom prefix"
mkdir -p "$pack" "$other" "$root/bin" "$root/late"
export PATH="$root/bin:$PATH" KEEP=inherited WINEPREFIX="$root/ambient"
unset MODE EMPTY

cat > "$root/bin/record" <<'SH'
#!/bin/sh
out="$HOME/run-$1"
shift
{
    printf 'cwd=%s\n' "$PWD"
    printf 'keep=%s\n' "${KEEP-unset}"
    printf 'mode=%s\n' "${MODE-unset}"
    printf 'empty=%s\n' "${EMPTY-unset}"
    printf 'prefix=%s\n' "${WINEPREFIX-unset}"
    printf 'argc=%s\n' "$#"
    for arg; do printf 'arg=%s\n' "$arg"; done
} > "$out"
SH
cat > "$pack/Run Game" <<'SH'
#!/bin/sh
exec "$HOME/bin/record" game "$@"
SH
cat > "$root/bin/wine" <<'SH'
#!/bin/sh
if [ "${1-}" = "--version" ]; then echo wine-test; exit; fi
exec "$HOME/bin/record" game "$@"
SH
cat > "$root/bin/gamemoderun" <<'SH'
#!/bin/sh
"$HOME/bin/record" wrapper "$@"
exec "$@"
SH
cat > "$root/bin/options" <<'SH'
#!/bin/sh
"$HOME/bin/record" wrapper "$@"
while [ "$1" != "--" ]; do shift; done
shift
exec "$@"
SH
cp "$root/bin/gamemoderun" "$pack/local wrap"
cp "$root/bin/gamemoderun" "$root/late/late-wrap"
chmod +x "$root/bin/"* "$root/late/late-wrap" "$pack/Run Game" "$pack/local wrap"
touch "$pack/Game.EXE" "$root/bin/plain-file"
chmod -x "$root/bin/plain-file"

native="$pack/Run Game"
windows="$pack/Game.EXE"
"$engine" add "$native" Native '' '' '' ''
id=$("$engine" list | jq -er '.[0].id')

launch() {
    rm -f "$root/run-game" "$root/run-wrapper"
    "$engine" edit "$id" "$1" Game "$prefix" '' "$2" "${3-}"
    "$engine" list | jq -e --arg launch "$2" '.[0].launch == $launch' >/dev/null
    "$engine" play "$id"
}
expect_args() {
    file=$1
    shift
    printf 'argc=%s\n' "$#" > "$root/expected"
    for arg; do printf 'arg=%s\n' "$arg"; done >> "$root/expected"
    sed -n '/^argc=/,$p' "$root/run-$file" > "$root/actual"
    diff -u "$root/expected" "$root/actual"
}
expect_value() {
    grep -qxF -- "$2" "$root/run-$1" || { echo "Expected $2 in $1:" >&2; cat "$root/run-$1" >&2; exit 1; }
}

launch "$native" ''
expect_args game
expect_value game "cwd=$pack"
expect_value game 'keep=inherited'
launch "$native" "-windowed 'two words' \"a \\\"b\\\"\" c\\ d '' 雪"
expect_args game -windowed 'two words' 'a "b"' 'c d' '' '雪'
launch "$native" 'KEEP=changed MODE="two words" EMPTY= %command% -windowed NAME=value'
expect_args game -windowed NAME=value
expect_value game 'keep=changed'
expect_value game 'mode=two words'
expect_value game 'empty='
launch "$native" 'MODE=first MODE=second -novid'
expect_args game -novid
expect_value game 'mode=second'
launch "$native" "MODE='say \"hi\" 東京' EMPTY=\"\" KEEP=a\\ b=c %command% 'naïve café' \"it's\" ''"
expect_args game 'naïve café' "it's" ''
expect_value game 'mode=say "hi" 東京'
expect_value game 'empty='
expect_value game 'keep=a b=c'
launch "$native" "'%command%' -quoted"
expect_args game -quoted
echo 'Native arguments, quoting and environment variables passed.'

launch "$native" 'MODE=wrapped gamemoderun %command% -windowed'
expect_args wrapper "$native" -windowed
expect_args game -windowed
expect_value wrapper 'mode=wrapped'
expect_value game 'mode=wrapped'
launch "$native" 'options --fps "60 max" -- "%command%" -w 1920'
expect_args wrapper --fps '60 max' -- "$native" -w 1920
expect_args game -w 1920
launch "$native" '"./local wrap" %command%'
expect_args wrapper "$native"
expect_value wrapper "cwd=$pack"
launch "$native" 'PATH="'"$root/late:$PATH"'" late-wrap %command%'
expect_args wrapper "$native"
launch "$native" '%command% -here' "$other"
expect_args game -here
expect_value game "cwd=$other"
echo 'Wrappers and working folders passed.'

launch "$windows" ''
expect_args game "$windows"
expect_value game "prefix=$prefix"
expect_value game "cwd=$pack"
launch "$windows" 'MODE=dx gamemoderun %command% -dx11 "C:\Save Games"' "$other"
expect_args wrapper "$root/bin/wine" "$windows" -dx11 'C:\Save Games'
expect_args game "$windows" -dx11 'C:\Save Games'
expect_value wrapper "prefix=$prefix"
expect_value game "prefix=$prefix"
expect_value game 'mode=dx'
expect_value game "cwd=$other"
launch "$windows" '-windowed'
expect_args game "$windows" -windowed
echo 'Wine arguments, prefix and wrappers passed.'

launch "$native" 'MODE=$(touch$HOME/hacked) %command% ; touch $HOME/hacked && $(touch $HOME/hacked) `touch $HOME/hacked` | tee > $HOME/hacked * ~ #end'
expect_value game 'mode=$(touch$HOME/hacked)'
expect_args game ';' touch '$HOME/hacked' '&&' '$(touch' '$HOME/hacked)' '`touch' '$HOME/hacked`' '|' tee '>' '$HOME/hacked' '*' '~' '#end'
test ! -e "$root/hacked"
echo 'Shell punctuation stayed literal.'

library=$("$engine" doctor | jq -er '.library')
cp "$library" "$root/original"
reject() {
    if "$engine" edit "$id" "$native" Game "$prefix" '' "$1" '' 2>"$root/error"; then echo "Accepted: $1" >&2; exit 1; fi
    grep -qF -- "$2" "$root/error" || { cat "$root/error" >&2; exit 1; }
    if "$engine" add "$native" Bad '' '' "$1" '' 2>/dev/null; then echo "Accepted: $1" >&2; exit 1; fi
    cmp "$root/original" "$library"
}
reject "'open" 'unclosed quote'
reject '"open' 'unclosed quote'
reject 'end\' 'unfinished backslash'
reject '%command% %command%' 'only once'
reject "sh -c 'exec %command%'" 'spaces around %command%'
reject 'MODE=%command%' 'spaces around %command%'
reject '"" %command%' 'wrapper before %command% is empty'
reject 'WINEPREFIX=/tmp/other %command%' 'Wine prefix'
reject "$(printf '%8193s' '' | tr ' ' a)" 'too long'

missing() {
    rm -f "$root/run-game"
    "$engine" edit "$id" "$1" Game "$prefix" '' "$2 %command%" ''
    if "$engine" play "$id" 2>"$root/error"; then echo "Launched with $2" >&2; exit 1; fi
    grep -qF 'was not found or is not executable' "$root/error" || { cat "$root/error" >&2; exit 1; }
    grep -qF -- "$2" "$root/error"
    test ! -e "$root/run-game"
    "$engine" runtime-log "$id" | diff -u "$root/error" -
}
echo 'from an earlier run' > "$("$engine" runtime-list "$id" | jq -er .log)"
missing "$native" no-such-wrapper
missing "$windows" no-such-wrapper
missing "$native" plain-file
missing "$native" ./no-such-wrapper
echo 'Invalid launch options and missing wrappers were refused, without showing an older log.'

mkdir "$root/temporary"
"$engine" edit "$id" "$native" Backward '' '' '-preserve' "$root/temporary"
"$engine" edit "$id" "$native" Retitled '' ''
"$engine" list | jq -e --arg cwd "$root/temporary" '.[0].title == "Retitled" and .[0].launch == "-preserve" and .[0].cwd == $cwd' >/dev/null
rmdir "$root/temporary"
if "$engine" play "$id" 2>"$root/error"; then exit 1; fi
grep -q "working folder" "$root/error"
test ! -e "$root/run-game"
if "$engine" edit "$id" "$native" Game '' '' '-changed' "$native" 2>"$root/error"; then exit 1; fi
grep -q "must be a directory" "$root/error"
"$engine" list | jq -e '.[0].title == "Retitled" and .[0].launch == "-preserve"' >/dev/null
launch "$native" ''
expect_args game
expect_value game "cwd=$pack"
echo 'Older edits preserved launch options. Missing folders were refused and defaults restored.'

cat > "$pack/Broken Game" <<'SH'
#!/bin/sh
echo starting
echo '0024:fixme:ntdll:NtQuerySystemInformation info_class' >&2
echo 'libmissing.so.1: cannot open shared object file' >&2
echo '0024:trace:module:load_dll' >&2
exit "$1"
SH
chmod +x "$pack/Broken Game"
broken() {
    "$engine" edit "$id" "$pack/Broken Game" Broken '' '' "$1" ''
    code=0
    "$engine" play "$id" 2>"$root/error" || code=$?
    test "$code" = 1
    printf '%s\n' "$2" starting 'libmissing.so.1: cannot open shared object file' | diff -u - "$root/error"
}
broken 127 "The game couldn't start because a program or library it needs is missing."
broken 5 'The game exited with code 5.'
echo 'Play errors start with one plain line and keep the useful log lines.'

cat > "$pack/Broken Game" <<'SH'
#!/bin/sh
yes '0024:fixme:module:noise' | head -c 9437184
sleep 1
echo 'Could not open the audio device.' >&2
exit 2
SH
if "$engine" play "$id" 2>"$root/error"; then exit 1; fi
log=$("$engine" runtime-list "$id" | jq -er .log)
test "$(wc -c < "$log")" -lt 8388608
grep -qxF 'Could not open the audio device.' "$log"
grep -qxF 'Could not open the audio device.' "$root/error"
echo 'Noisy logs stayed small and kept errors written after trimming.'

folder="$root/Glass Harbor"
mkdir -p "$folder/bin/x64"
touch "$folder/StudioPrelauncher.exe" "$folder/bin/x64/GlassHarbor.exe"
"$engine" add "$folder/StudioPrelauncher.exe" 'Glass Harbor' '' '' '' '' Folder '' ''
old=$("$engine" list | jq -er '.[] | select(.source=="Folder") | .id')
"$engine" list | jq -e --arg id "$old" 'any(.[]; .id==$id and (.prefix | contains("/prefixes/folder-")))' >/dev/null
"$engine" play "$old"
expect_args game "$folder/bin/x64/GlassHarbor.exe"
expect_value game "cwd=$folder/bin/x64"
"$engine" runtime-log "$old" | grep -q 'GlassHarbor.exe'
"$engine" edit "$old" "$folder/StudioPrelauncher.exe" 'Glass Harbor' '' '' '--custom' ''
"$engine" play "$old"
expect_args game "$folder/StudioPrelauncher.exe" --custom

folder="$root/Blue Night Sky"
helper="$folder/ProjectBNS/Binaries/Win64/8za_v2.exe"
mkdir -p "$(dirname "$helper")" "$folder/platform/steam"
touch "$helper"
"$engine" add "$helper" 'Old title' "$prefix" '' '' '' Folder '' ''
old=$("$engine" list | jq -er '.[] | select(.title=="Old title") | .id')
if "$engine" play "$old" 2>"$root/error"; then exit 1; fi
grep -q 'utility' "$root/error"
touch "$folder/platform/steam/BNS.exe"
"$engine" play "$old"
expect_args game "$folder/platform/steam/BNS.exe"
expect_value game "prefix=$prefix"
