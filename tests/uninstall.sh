#!/bin/sh
set -eu
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export HOME="$root" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache"
export PATH="$root/bin:$PATH"
engine=$(realpath "${NOZARASHI_ENGINE:-build/nozarashi-engine}")
mkdir -p "$root/bin" "$root/Games" "$root/Prefix"
add() {
    "$engine" add "$1" "$2" "${3-}" ""
    id=$("$engine" list | jq -er --arg path "$1" '.[] | select(.path == $path) | .id')
}
plan() {
    proposal=$("$engine" uninstall-plan "$id")
    printf '%s\n' "$proposal" | jq -e --arg kind "$1" --arg path "${2-}" '.kind == $kind and .path == $path and (if $kind == "none" then .reason != "" and .token == "" else .token != "" end)' >/dev/null || { echo "$proposal" >&2; exit 1; }
    token=$(printf '%s\n' "$proposal" | jq -r .token)
}
refuse() {
    if "$engine" uninstall "$id" "$1" 2>"$root/log"; then exit 1; fi
    grep -Fq "$2" "$root/log" || { cat "$root/log" >&2; exit 1; }
    "$engine" list | jq -e --arg id "$id" 'any(.[]; .id == $id)' >/dev/null
}
finish() {
    "$engine" uninstall "$id" "$token"
    "$engine" list | jq -e --arg id "$id" 'all(.[]; .id != $id)' >/dev/null
}
add "$(realpath /usr/bin/true)" System
plan none
"$engine" remove "$id"
image="$root/Games/Orbit.AppImage"
cp /usr/bin/true "$image"
add "$image" Orbit
"$engine" remove "$id"
test -x "$image"
add "$image" Orbit
plan trash "$image"
refuse '' 'target changed'
cp /usr/bin/true "$root/new"
mv "$root/new" "$image"
refuse "$token" 'target changed'
touch "$image"
proposal=$("$engine" uninstall-plan "$id")
printf changed >>"$image"
refuse "$(printf '%s\n' "$proposal" | jq -er .token)" 'target changed'
plan trash "$image"
finish
test -x "$XDG_DATA_HOME/Trash/files/Orbit.AppImage"
echo 'Remove kept files. Uninstall refused stale confirmation and moved only the reviewed AppImage to Trash.'
album="$root/Games/Orbit"
mkdir "$album"
touch "$album/Orbit.nes" "$album/Orbit.sav" "$album/Orbit.cue" "$album/Orbit.bin"
cp /usr/bin/false "$album/uninstall.sh"
add "$album/Orbit.nes" Orbit
plan trash "$album/Orbit.nes"
finish
test -f "$XDG_DATA_HOME/Trash/files/Orbit.nes"
test -f "$album/Orbit.sav"
add "$album/Orbit.cue" Orbit
plan none
"$engine" remove "$id"
test -f "$album/Orbit.cue" && test -f "$album/Orbit.bin"
echo 'ROM removal preserved adjacent saves and ignored unrelated uninstallers and multi-file discs.'
dir="$root/Games/Far Shore"
mkdir -p "$dir/bin"
cp /usr/bin/true "$dir/bin/launch"
cp /usr/bin/true "$dir/another"
add "$dir/bin/launch" "Far Shore"
main=$id
add "$dir/another" Other
other=$id
id=$main
plan none
"$engine" remove "$other"
ln -s /usr/bin/true "$dir/uninstall"
plan none
rm "$dir/uninstall"
mkdir "$dir/saves"
printf saved > "$dir/saves/slot"
cp /usr/bin/true "$root/Other"
add "$root/Other" Other
other=$id
id=$main
plan folder "$dir"
"$engine" library-save "$other" "$(jq -cn --arg path "$dir/saves" '{saves:$path}')"
refuse "$token" 'save'
plan none
ln -s "$dir/saves" "$root/save-link"
if "$engine" library-save "$other" "$(jq -cn --arg path "$root/save-link" '{remote:$path}')" >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && test -s "$root/err"
meta="$HOME/.local/state/nozarashi/library-meta.json"
jq --arg id "$other" --arg path "$root/save-link" 'map(if .id == $id then .saves = "" | .remote = $path else . end)' "$meta" >"$root/meta.json"
cat "$root/meta.json" >"$meta"
plan none
test "$(cat "$dir/saves/slot")" = saved
"$engine" remove "$other"
if "$engine" library-save "$main" "$(jq -cn --arg path "$dir/saves" '{remote:$path}')" >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && test -s "$root/err"
"$engine" library-save "$main" '{}'
jq --arg id "$main" --arg path "$dir/saves" 'map(if .id == $id then .remote = $path else . end)' "$meta" >"$root/meta.json"
cat "$root/meta.json" >"$meta"
plan none
"$engine" library-save "$main" '{}'
plan folder "$dir"
finish
test -x "$XDG_DATA_HOME/Trash/files/Far Shore/bin/launch"
test -x "$XDG_DATA_HOME/Trash/files/Far Shore/another"
echo 'Shared folders and linked uninstallers were refused. The dedicated folder was recoverable in Trash.'
dir="$root/Another Game"
mkdir "$dir"
cat > "$dir/run" <<'SH'
#!/bin/sh
touch "$HOME/started"
for step in $(seq 1 100); do
    if test -f "$HOME/done"; then exit 0; fi
    sleep 0.1
done
exit 1
SH
chmod +x "$dir/run"
add "$dir/run" Example
plan none
cat > "$dir/uninstall.sh" <<'SH'
#!/bin/sh
set -eu
test "$PWD" = "$HOME/Another Game"
test "$#" = 0
test -z "${WRAPPED-}"
touch "$HOME/invoked"
case "$(cat "$HOME/choice")" in
    cancel) exit 0 ;;
    error) exit 2 ;;
    proceed) rm ./run ;;
esac
SH
chmod +x "$dir/uninstall.sh"
cp "$dir/uninstall.sh" "$dir/uninstall"
plan none
rm "$dir/uninstall"
"$engine" edit "$id" "$dir/run" Example "" "" "WRAPPED=yes %command% -foo" "$root"
plan native "$dir/uninstall.sh"
"$engine" play "$id" &
runner=$!
for step in $(seq 1 100); do
    if test -f "$root/started"; then break; fi
    sleep 0.05
done
test -f "$root/started"
refuse "$token" 'still running'
test ! -f "$root/invoked"
touch "$root/done"
wait "$runner"
plan native "$dir/uninstall.sh"
echo cancel >"$root/choice"
refuse "$token" 'still present'
echo error >"$root/choice"
refuse "$token" "didn't finish"
echo proceed >"$root/choice"
finish
test ! -e "$dir/run"
echo 'A running game blocked uninstall. Cancelled and failed uninstallers preserved the entry.'
cat > "$root/bin/wine" <<'SH'
#!/bin/sh
set -eu
if test "$1" = --version; then echo wine-test; exit; fi
test "$WINEPREFIX" = "$HOME/Prefix"
test "$PWD" = "$HOME/Another Game"
test "$1" = "$PWD/Unins000.EXE"
test "$#" = 1
rm ./Play.exe
SH
chmod +x "$root/bin/wine"
touch "$dir/Play.exe" "$dir/Unins000.EXE"
add "$dir/Play.exe" Windows "$root/Prefix"
rmdir "$root/Prefix"
plan none
test ! -d "$root/Prefix"
mkdir "$root/Prefix"
plan wine "$dir/Unins000.EXE"
finish
test ! -e "$dir/Play.exe" && test -d "$root/Prefix"
echo 'Wine uninstall used the registered prefix, game folder and correct program.'
touch "$dir/Play.exe"
add "$dir/Play.exe" Windows "$root/Prefix"
plan wine "$dir/Unins000.EXE"
cp "$root/bin/wine" "$root/bin/custom-wine"
printf '%s\n' 'touch "$HOME/custom-used"' >>"$root/bin/custom-wine"
config=$("$engine" runtime-list "$id" | jq -c --arg runner "$root/bin/custom-wine" '.config | .runner = $runner')
"$engine" runtime-save "$id" "$config"
refuse "$token" 'target changed'
rm "$root/bin/custom-wine"
plan none
mv "$root/bin/wine" "$root/bin/custom-wine"
printf '%s\n' 'touch "$HOME/custom-used"' >>"$root/bin/custom-wine"
PATH="$root/bin" "$engine" uninstall-plan "$id" | jq -e '.kind == "wine"' >/dev/null
plan wine "$dir/Unins000.EXE"
finish
test -f "$HOME/custom-used"
echo 'Save folders, local backups and runner changes are protected. Custom Wine uninstall passed.'
touch "$dir/Play.exe"
add "$dir/Play.exe" Proton "$root/Prefix"
mkdir "$root/Proton build"
cp /usr/bin/true "$root/Proton build/proton"
cat > "$root/bin/umu-run" <<'SH'
#!/bin/sh
set -eu
test "$WINEPREFIX" = "$HOME/Prefix"
test "$PROTONPATH" = "$HOME/Proton build"
test "$PWD" = "$HOME/Another Game"
test "$#" = 1 && test "$1" = "$PWD/Unins000.EXE"
test -z "${WRAPPED-}"
rm ./Play.exe
SH
chmod +x "$root/bin/umu-run"
"$engine" edit "$id" "$dir/Play.exe" Proton "$root/Prefix" "" "WRAPPED=yes %command% --fullscreen" "$root"
cfg=$(printf '%s' "$config" | jq -c --arg runner "$root/Proton build/proton" '.runner = $runner')
"$engine" runtime-save "$id" "$cfg"
plan wine "$dir/Unins000.EXE"
finish
test ! -e "$dir/Play.exe"
echo 'Proton uninstall used the selected umu runner without game wrappers or launch options.'
