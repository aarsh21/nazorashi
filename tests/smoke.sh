#!/bin/sh
set -eu
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export HOME="$root" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache"
engine="$PWD/build/nazorashi-engine"
catalog="$PWD/build/nazorashi-catalog"
pack="$root/A Game [FitGirl Repack] ' ; &"
mkdir -p "$pack" "$root/bin"
export PATH="$root/bin:$PATH"
cat > "$root/bin/wine" <<'SH'
#!/bin/sh
if [ "$1" = "--version" ]; then echo wine-test; exit; fi
test -f "$1" && printf '%s\n%s\n%s\n' "$WINEPREFIX" "$PWD" "$1" > "$HOME/wine-run"
SH
cat > "$pack/Run Game" <<'SH'
#!/bin/sh
pwd > "$HOME/started"
SH
chmod +x "$root/bin/wine" "$pack/Run Game"
touch "$pack/setup.exe" "$pack/Game.exe"
"$engine" space "$pack/Missing folder/Another" | jq -e '.bytes > 0' >/dev/null
test ! -d "$pack/Missing folder"
if "$engine" space relative 2>/dev/null; then exit 1; fi
if "$engine" space "$pack/setup.exe" 2>/dev/null; then exit 1; fi
for suffix in BAT msi lnk; do
    cp /usr/bin/true "$pack/Game.$suffix"
    if "$engine" add "$pack/Game.$suffix" Unsupported '' '' 2>"$root/wrong-format"; then exit 1; fi
    grep -q 'Windows .exe' "$root/wrong-format"
done
ln -s "$root" "$pack/loop"
"$engine" list | jq -e 'length == 0' >/dev/null
"$engine" scan "$root" | jq -e --arg expected "$pack/setup.exe" 'index($expected) != null' >/dev/null
"$engine" install "$pack/setup.exe" "$root/custom prefix"
test "$(sed -n '1p' "$root/wine-run")" = "$root/custom prefix"
test "$(sed -n '2p' "$root/wine-run")" = "$pack"
"$engine" add "$pack/Run Game" '雪' '' ''
id=$("$engine" list | jq -er '.[0].id')
"$engine" favorite "$id"
"$engine" play "$id"
test "$(cat "$root/started")" = "$pack"
"$engine" list | jq -e 'length == 1 and .[0].favorite and .[0].last_played > 0 and .[0].title == "雪"' >/dev/null
"$engine" edit "$id" "$pack/Game.exe" "Edited" "$root/custom prefix" ""
rm "$root/wine-run"
"$engine" play "$id"
test "$(head -1 "$root/wine-run")" = "$root/custom prefix"
mv "$root/bin/wine" "$root/bin/wine64"
PATH="$root/bin" "$engine" doctor | jq -e '.wine == "wine-test"' >/dev/null
PATH="$root/bin" "$engine" install "$pack/setup.exe" "$root/custom prefix"
test "$(tail -1 "$root/wine-run")" = "$pack/setup.exe"
PATH="$root/bin" "$engine" play "$id"
test "$(tail -1 "$root/wine-run")" = "$pack/Game.exe"
mv "$root/bin/wine64" "$root/bin/wine"
"$engine" remove "$id"
test -e "$pack/Game.exe"
"$engine" list | jq -e 'length == 0' >/dev/null
if "$engine" play "$id" 2>/dev/null; then exit 1; fi
if "$engine" add "$root/missing" '' '' '' 2>/dev/null; then exit 1; fi
if "$catalog" open 'file:///tmp/game' 2>/dev/null; then exit 1; fi
echo "Library, scanner, launch, Wine arguments and removal passed."
pids=''
for n in 1 2 3 4 5 6; do
    cp "$pack/Run Game" "$pack/Game $n"
    "$engine" add "$pack/Game $n" "Concurrent $n" "" "" &
    pids="$pids $!"
done
for pid in $pids; do wait "$pid"; done
"$engine" list | jq -e 'length == 6 and (map(.id) | unique | length) == 6' >/dev/null
echo "Concurrent library writes passed."
cat > "$pack/Long Game" <<'SH'
#!/bin/sh
touch "$HOME/running"
timeout 8 sh -c 'until test -e "$HOME/finished"; do sleep 0.02; done'
SH
chmod +x "$pack/Long Game"
"$engine" add "$pack/Long Game" Old '' ''
old=$("$engine" list | jq -er '.[] | select(.title=="Old") | .id')
"$engine" play "$old" &
player=$!
timeout 5 sh -c 'until test -e "$HOME/running"; do sleep 0.02; done'
"$engine" remove "$old"
"$engine" add "$pack/Run Game" New '' ''
touch "$HOME/finished"
wait "$player"
"$engine" list | jq -e --arg old "$old" '.[] | select(.title=="New") | .id != $old and .last_played == 0 and .play_seconds == 0' >/dev/null
echo 'Replaced entries retain independent play history.'
