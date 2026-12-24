#!/bin/sh
set -eu
engine=$(realpath "${ENGINE:-build/nazorashi-engine}")
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export HOME="$root/home" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_STATE_HOME="$root/state" XDG_DATA_DIRS="$root/share" XDG_CACHE_HOME="$root/cache"
unset WINEPREFIX
export NAZORASHI_OFFLINE=1
dir="$HOME/Archive/Disks/2024/Keep"
mkdir -p "$dir" "$XDG_DATA_HOME/nazorashi"
printf '%s\n' '{"automatic":true,"folders":[]}' > "$XDG_DATA_HOME/nazorashi/discovery.json"
game() {
    mkdir -p "$(dirname "$1")"
    printf '%s\n' '#!/bin/sh' 'touch "$HOME/started"' > "$1"
    chmod +x "$1"
}
place() {
    mkdir -p "$(dirname "$1")"
    touch "$1"
}
pair() {
    game "$dir/$1/$2"
    place "$dir/$1/$3"
}
check() {
    jq -e --arg path "$dir/$1" --arg why "$2" '[.games[] | select(.path==$path and .source==$why)] | length==1' "$root/report" >/dev/null || { echo "Missing $1 ($2)"; exit 1; }
}
pair "Lake" Lake.x86_64 Lake_Data/globalgamemanagers
game "$dir/Lake/UnityCrashHandler64.exe"
game "$dir/Lake/another.exe"
pair "B/静かな海" 星.exe 星.pck
pair Tale Tale.sh renpy/common/script.rpy
place "$dir/Tale/game/script.rpa"
pair Moon Moon.exe data.win
pair Town Game.exe Game.rgss3a
pair Cloud Cloud.exe steam_api64.dll
game "$dir/Cloud/unins000.exe"
game "$dir/Cloud/CrashReportClient.exe"
game "$dir/Cloud/setup.exe"
game "$dir/Sun/Binaries/Win64/Sun-Win64-Shipping.exe"
pair "Wine Box/drive_c/Not Named Games/Meadow" Meadow.exe UnityPlayer.dll
place "$dir/Wine Box/system.reg"
pair "Two" Dawn.exe Dawn.pck
pair "Two" Dusk.exe Dusk.pck
place "$dir/Old/Ember.sfc"
game "$dir/Work/Notes/notes.exe"
pair "Maybe" Maybe.exe data/level.dat
game "$dir/Rack/Existing/Existing"
game "$dir/Rack/Second/Second"
"$engine" add "$dir/Rack/Existing/Existing" Existing '' ''
game "$dir/.hidden/Hidden.exe"
place "$dir/.hidden/Hidden.pck"
pair "Work/project" editor.exe editor.pck
mkdir "$dir/Work/project/.git"
pair "Work/node_modules" helper.exe steam_api.dll
pair "Work/browser" browser resources.pak
place "$dir/Work/browser/chrome-sandbox"
game "$dir/Work/whatever.exe"
place "$dir/Work/disk.iso"
place "$dir/Work/installer/setup.exe"
game "$root/outside/Leak.exe"
place "$root/outside/Leak.pck"
ln -s "$root/outside" "$dir/Link"
ln -s "$dir" "$dir/Loop"
ln -s "$root/outside/Leak.exe" "$dir/Work/Leak.exe"
place "$dir/Work/Leak.pck"
"$engine" discovery auto >"$root/report"
jq -e '.wide and .automatic' "$root/report" >/dev/null
check 'Lake/Lake.x86_64' Unity
check 'B/静かな海/星.exe' Godot
check Tale/Tale.sh 'Ren’Py'
check Moon/Moon.exe GameMaker
check Town/Game.exe 'RPG Maker'
check Cloud/Cloud.exe 'Steam files'
check Sun/Binaries/Win64/Sun-Win64-Shipping.exe 'Unreal Engine'
check 'Wine Box/drive_c/Not Named Games/Meadow/Meadow.exe' Unity
check Two/Dawn.exe Godot
check Two/Dusk.exe Godot
check Old/Ember.sfc ROM
check Maybe/Maybe.exe 'Possible game'
check Rack/Second/Second 'Game folder'
jq -e --arg dir "$dir" '(.games | map(select(.path|startswith($dir))) | length)==13 and any(.games[]; .prefix==($dir+"/Wine Box")) and all(.games[]; (.path|endswith("/Leak.exe")|not))' "$root/report" >/dev/null || { jq '.games | map(.title)' "$root/report"; exit 1; }
"$engine" discovery standard | jq -e '.automatic and (.wide|not)' >/dev/null
"$engine" discovery auto | jq -e --arg dir "$dir" 'all(.games[]; .path|startswith($dir)|not)' >/dev/null
"$engine" discovery off >/dev/null
"$engine" discovery wider | jq -e '.wide and (.automatic|not)' >/dev/null
"$engine" discovery auto | jq -e '.wide and .games==[]' >/dev/null
"$engine" discovery scan >"$root/report"
check 'Lake/Lake.x86_64' Unity
"$engine" add "$dir/Lake/Lake.x86_64" Lake '' ''
"$engine" discovery scan |jq -e --arg dir "$dir" 'all(.games[]; .path|startswith($dir+"/Lake/")|not)' >/dev/null
test ! -e "$HOME/started"
echo 'Unusual locations, game signatures, nearby installs, exclusions, settings and review-only discovery passed.'
export HOME="$root/other" XDG_DATA_HOME="$root/other-data"
mkdir -p "$HOME/Collection"
for n in $(seq 125); do
    : > "$HOME/Collection/Island$n.exe"
    : > "$HOME/Collection/Island$n.pck"
done
"$engine" discovery scan | jq -e --arg dir "$HOME/Collection/" '[.games[] | select(.path | startswith($dir))] | length == 125' >/dev/null
for n in $(seq 550); do : > "$HOME/Collection/Game$n.nes"; done
"$engine" discovery scan >"$root/first"
jq -e '.games | length == 512' "$root/first" >/dev/null
owned=$(jq -er '[.games[] | select(.source == "ROM")][0].path' "$root/first")
"$engine" add "$owned" Example '' ''
"$engine" discovery scan | jq -e --arg owned "$owned" '(.games | length == 512) and all(.games[]; .path != $owned)' >/dev/null
echo 'Large collections offer more matches after import.'
