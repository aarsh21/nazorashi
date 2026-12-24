#!/bin/sh
set -eu
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export HOME="$root" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache"
export PATH="$root/bin:$PATH"
engine=$(realpath "${NAZORASHI_ENGINE:-build/nazorashi-engine}")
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
plan trash "$image"
finish
test -x "$XDG_DATA_HOME/Trash/files/Orbit.AppImage"
echo 'Remove kept files. Uninstall refused stale confirmation and moved only the reviewed AppImage to Trash.'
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
