#!/bin/sh
set -eu
root=$(mktemp -d)
cleanup() {
    chmod -R u+rwx "$root" 2>/dev/null || true
    rm -rf -- "$root"
}
trap cleanup EXIT
export HOME="$root/home" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache" XDG_STATE_HOME="$root/state"
export XDG_DATA_DIRS="$root/share"
export PATH="$root/bin:/usr/bin:/bin"
export WINEPREFIX="$root/envprefix"
engine=${ENGINE:-build/nozarashi-engine}
mkdir -p "$HOME" "$XDG_DATA_HOME/applications" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME" "$root/share/applications" "$root/systembin" "$root/bin"

make_exec() {
    mkdir -p "$(dirname "$1")"
    printf '%s\n' "${2:-#!/bin/sh}" > "$1"
    chmod 755 "$1"
}
make_file() {
    mkdir -p "$(dirname "$1")"
    printf '%s' "${2:-x}" > "$1"
}
make_desktop() {
    mkdir -p "$(dirname "$1")"
    cat > "$1"
}
expect_ok() {
    if ! "$@" >"$root/out" 2>"$root/err"; then
        cat "$root/err" >&2
        echo "Command failed: $*" >&2
        exit 1
    fi
}
expect_fail() {
    if "$@" >"$root/out" 2>"$root/err"; then
        echo "Command should have failed: $*" >&2
        exit 1
    fi
    test ! -s "$root/out"
    test -s "$root/err"
}
has_game() {
    printf '%s' "$1" | jq -e --arg path "$2" 'any(.games[]; .path == $path)' >/dev/null
}
has_source_path() {
    printf '%s' "$1" | jq -e --arg source "$2" --arg path "$3" 'any(.games[]; .source == $source and .path == $path)' >/dev/null
}
has_prefix() {
    printf '%s' "$1" | jq -e --arg path "$2" --arg prefix "$3" 'any(.games[]; .path == $path and .prefix == $prefix)' >/dev/null
}
no_path() {
    printf '%s' "$1" | jq -e --arg path "$2" 'all(.games[]; .path != $path)' >/dev/null
}

expect_ok "$engine" discovery auto
report=$(cat "$root/out")
printf '%s' "$report" | jq -e '.automatic == true and .folders == [] and (.games | type) == "array"' >/dev/null
printf '%s' "$report" | jq -e 'all(.games[]; (.source|type)=="string" and (.title|type)=="string" and (.path|type)=="string" and (.prefix|type)=="string" and (.cover|type)=="string")' >/dev/null

custom="$root/custom library"
make_exec "$custom/Standalone Game" '#!/bin/sh'
make_exec "$custom/Standalone App.AppImage" '#!/bin/sh'
make_exec "$custom/Alpha Game/Alpha Game" '#!/bin/sh'
make_exec "$custom/Beta Game/bin/Beta Game" '#!/bin/sh'
make_file "$custom/Alpha Game/setup.exe"
make_file "$custom/Alpha Game/helper.exe"
make_file "$custom/Alpha Game/UnityCrashHandler64.exe"
make_file "$custom/Alpha Game/CrashReportClient.exe"
make_file "$custom/Alpha Game/unins000.exe"
make_file "$custom/Alpha Game/vcredist_x64.exe"
make_file "$custom/Alpha Game/data.dll"
make_file "$custom/roms/Chrono Trigger.sfc"
make_file "$custom/roms/nes/Metroid.nes"
make_file "$custom/roms/readme.txt"
make_exec "$root/outside-game" '#!/bin/sh'
ln -s "$root/outside-game" "$custom/Linked Game"
ln -s "$root/outside-game" "$custom/Linked.exe"

make_file "$HOME/Games/Common Game/Common Game.exe"
make_file "$HOME/Games/Star Racer/StudioPrelauncher.exe"
make_file "$HOME/Games/Star Racer/bin/x64/StarRacer.exe"
make_file "$HOME/Games/Star Racer/tools/export.exe"
make_file "$HOME/Games/Blue Night Sky/ProjectBNS/Binaries/Win64/8za_v2.exe"
make_file "$HOME/Games/Blue Night Sky/steam/BNS.exe"
make_file "$HOME/Games/Blue Night Sky/platform/steam/BNS.exe"
make_file "$HOME/Games/Common Game/helper.exe"
make_file "$HOME/Games/Common Game/CrashHandler.exe"
make_file "$HOME/Games/Common Game/setup.exe"
make_file "$HOME/Games/Common Game/uninstall.exe"
make_file "$HOME/Games/Common Game/UnityCrashHandler.exe"
make_desktop "$XDG_DATA_HOME/applications/duplicate.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Common Game
Exec="$HOME/Games/Common Game/Common Game.exe"
Categories=Game;
DESK
make_exec "$HOME/Games/Registered Game/Registered Game" '#!/bin/sh'
make_file "$HOME/Games/Broken Link Game/Broken Link Game.exe"
ln -s "$root/outside-game" "$HOME/Games/Broken Link Game/link-game"
if test "$(id -u)" != 0; then
    make_file "$HOME/Games/No Access/No Access.exe"
    chmod 000 "$HOME/Games/No Access"
fi

steamapps="$HOME/.local/share/Steam/steamapps"
make_file "$steamapps/common/Steam Game/Steam Game.exe"
make_file "$steamapps/common/Steam Game/Steam Game/helper.exe"
mkdir -p "$steamapps/compatdata/123/pfx"
cat > "$steamapps/appmanifest_123.acf" <<'ACF'
"AppState"
{
    "appid" "123"
    "name" "Steam Game"
    "installdir" "Steam Game"
}
ACF

make_file "$HOME/Games/Heroic/Hero Game/Hero.exe"
mkdir -p "$HOME/Games/Heroic/Prefixes/Hero Game"
make_desktop "$XDG_CONFIG_HOME/heroic/GamesConfig/hero.json" <<HERO
{"app_name":"Hero Game","title":"Heroic Game","install_path":"$HOME/Games/Heroic/Hero Game","runner":"legendary"}
HERO

make_file "$HOME/.wine/drive_c/Games/Wine Game/Wine Game.exe"
make_file "$HOME/.wine/drive_c/Root Game/play.exe"
make_file "$HOME/.wine/drive_c/Program Files/Windows NT/Accessories/wordpad.exe"
make_file "$HOME/.wine/drive_c/Program Files (x86)/Internet Explorer/iexplore.exe"
make_file "$HOME/.wine/drive_c/Program Files/Windows Media Player/wmplayer.exe"
make_file "$HOME/.wine/drive_c/Program Files (x86)/Wine PF Game/WinePF.exe"
make_file "$XDG_DATA_HOME/nozarashi/wineprefix/drive_c/Program Files/Nazo Game/Nazo.exe"
make_file "$HOME/.local/share/bottles/bottles/TestBottle/drive_c/Games/Bottle Game/Bottle Game.exe"
make_file "$HOME/.local/share/wineprefixes/PrefixSet/drive_c/Games/Prefix Game/Prefix Game.exe"
make_file "$root/envprefix/drive_c/Games/Env Game/Env Game.exe"

make_file "$HOME/ROMs/snes/Chrono Trigger.sfc"
make_file "$HOME/ROMs/nes/Metroid.nes"
make_file "$HOME/ROMs/nes/Metroid.nes.bak"
ln -s "$root/outside-game" "$HOME/ROMs/nes/linked.nes"

make_exec "$root/systembin/system-game" '#!/bin/sh'
make_file "$root/systembin/icon.png" 'icon'
make_desktop "$root/share/applications/system-game.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=System Game
Exec="$root/systembin/system-game"
Icon=$root/systembin/icon.png
Categories=Game;
DESK
make_exec "$root/systembin/system-utility" '#!/bin/sh'
make_desktop "$root/share/applications/system-utility.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=System Utility
Exec="$root/systembin/system-utility"
Categories=Utility;
DESK
make_desktop "$root/share/applications/system-tool.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=System Tool
Exec="$root/systembin/system-utility"
DESK
make_exec "$root/systembin/nozarashi" '#!/bin/sh'
make_exec "$root/systembin/nazorashi" '#!/bin/sh'
make_exec "$root/systembin/nazorashi-engine" '#!/bin/sh'
make_desktop "$root/share/applications/io.github.aarsh21.Nozarashi.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Nozarashi
Exec="$root/systembin/nozarashi"
Categories=Game;
DESK
make_desktop "$root/share/applications/io.github.nazorashi.Nazorashi.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Nazorashi
Exec="$root/systembin/nazorashi"
Categories=Game;
DESK
make_exec "$root/systembin/user-game" '#!/bin/sh'
make_desktop "$XDG_DATA_HOME/applications/user-game.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=User Game
Exec="$root/systembin/user-game"
Categories=Game;
DESK
make_desktop "$XDG_DATA_HOME/applications/user-utility.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=User Utility
Exec="$root/systembin/user-game"
Categories=Utility;
DESK
make_desktop "$XDG_DATA_HOME/applications/io.github.aarsh21.Nozarashi.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Nozarashi
Exec="$root/systembin/nozarashi"
Categories=Game;
DESK
make_desktop "$XDG_DATA_HOME/applications/nozarashi.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Nozarashi
Exec="$root/systembin/nozarashi"
Categories=Game;
DESK
make_desktop "$XDG_DATA_HOME/applications/nazorashi-aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Nozarashi
Exec="$root/systembin/nazorashi"
Categories=Game;
DESK
make_desktop "$XDG_DATA_HOME/applications/nazorashi-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Tide Pool
Exec="$root/systembin/nazorashi-engine" play "game"
X-Nazorashi-Id=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
Terminal=false
Categories=Game;
DESK
ln -s /bin/sh "$root/systembin/unsafe-link"
make_desktop "$root/share/applications/unsafe.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Unsafe Game
Exec="$root/systembin/unsafe-link"
Categories=Game;
DESK

expect_ok "$engine" add "$HOME/Games/Registered Game/Registered Game" "Registered Game" "" ""

expect_ok "$engine" discovery off
report=$(cat "$root/out")
printf '%s' "$report" | jq -e '.automatic == false and .folders == [] and .games == []' >/dev/null
test "$(stat -c %a "$XDG_DATA_HOME/nozarashi/discovery.json")" = 600
expect_ok "$engine" discovery auto
report=$(cat "$root/out")
printf '%s' "$report" | jq -e '.automatic == false and .games == []' >/dev/null
expect_ok "$engine" discovery scan
report=$(cat "$root/out")
printf '%s' "$report" | jq -e '.automatic == false and (.games | length) > 0' >/dev/null
test "$(printf '%s' "$report" | jq '[.games[] | select(.title == "Common Game")] | length')" = 1

expect_ok "$engine" discovery on
report=$(cat "$root/out")
printf '%s' "$report" | jq -e '.automatic == true and .games == []' >/dev/null
expect_ok "$engine" discovery add "$custom"
report=$(cat "$root/out")
printf '%s' "$report" | jq -e --arg folder "$custom" '.automatic == true and .folders == [$folder] and .games == []' >/dev/null
expect_ok "$engine" discovery add "$custom"
report=$(cat "$root/out")
printf '%s' "$report" | jq -e --arg folder "$custom" '.folders == [$folder]' >/dev/null
expect_ok "$engine" discovery auto
report=$(cat "$root/out")
printf '%s' "$report" | jq -e --arg folder "$custom" '.automatic == true and .folders == [$folder]' >/dev/null
has_game "$report" "$custom/Standalone Game"
has_game "$report" "$custom/Standalone App.AppImage"
has_game "$report" "$custom/Alpha Game/Alpha Game"
has_game "$report" "$custom/Beta Game/bin/Beta Game"
has_game "$report" "$custom/roms/Chrono Trigger.sfc"
has_game "$report" "$custom/roms/nes/Metroid.nes"
no_path "$report" "$custom/Alpha Game/setup.exe"
no_path "$report" "$custom/Alpha Game/helper.exe"
no_path "$report" "$custom/Alpha Game/UnityCrashHandler64.exe"
no_path "$report" "$custom/Alpha Game/CrashReportClient.exe"
no_path "$report" "$custom/Alpha Game/unins000.exe"
no_path "$report" "$custom/Alpha Game/vcredist_x64.exe"
no_path "$report" "$custom/Linked Game"
no_path "$report" "$custom/Linked.exe"
no_path "$report" "$custom/roms/readme.txt"
has_game "$report" "$HOME/Games/Common Game/Common Game.exe"
has_game "$report" "$HOME/Games/Star Racer/bin/x64/StarRacer.exe"
no_path "$report" "$HOME/Games/Star Racer/StudioPrelauncher.exe"
no_path "$report" "$HOME/Games/Star Racer/tools/export.exe"
no_path "$report" "$HOME/Games/Blue Night Sky/ProjectBNS/Binaries/Win64/8za_v2.exe"
no_path "$report" "$HOME/Games/Blue Night Sky/steam/BNS.exe"
printf '%s' "$report" | jq -e 'any(.games[]; .title == "Blue Night Sky" and (.path | endswith("/platform/steam/BNS.exe")))' >/dev/null
has_source_path "$report" "Steam" "$steamapps/common/Steam Game/Steam Game.exe"
has_prefix "$report" "$steamapps/common/Steam Game/Steam Game.exe" "$XDG_DATA_HOME/nozarashi/prefixes/steam-123"
has_source_path "$report" "Heroic" "$HOME/Games/Heroic/Hero Game/Hero.exe"
has_prefix "$report" "$HOME/Games/Heroic/Hero Game/Hero.exe" "$HOME/Games/Heroic/Prefixes/Hero Game"
has_prefix "$report" "$HOME/.wine/drive_c/Games/Wine Game/Wine Game.exe" "$HOME/.wine"
has_prefix "$report" "$HOME/.wine/drive_c/Root Game/play.exe" "$HOME/.wine"
no_path "$report" "$HOME/.wine/drive_c/Program Files/Windows NT/Accessories/wordpad.exe"
no_path "$report" "$HOME/.wine/drive_c/Program Files (x86)/Internet Explorer/iexplore.exe"
no_path "$report" "$HOME/.wine/drive_c/Program Files/Windows Media Player/wmplayer.exe"
has_prefix "$report" "$HOME/.wine/drive_c/Program Files (x86)/Wine PF Game/WinePF.exe" "$HOME/.wine"
has_prefix "$report" "$XDG_DATA_HOME/nozarashi/wineprefix/drive_c/Program Files/Nazo Game/Nazo.exe" "$XDG_DATA_HOME/nozarashi/wineprefix"
has_prefix "$report" "$HOME/.local/share/bottles/bottles/TestBottle/drive_c/Games/Bottle Game/Bottle Game.exe" "$HOME/.local/share/bottles/bottles/TestBottle"
has_prefix "$report" "$HOME/.local/share/wineprefixes/PrefixSet/drive_c/Games/Prefix Game/Prefix Game.exe" "$HOME/.local/share/wineprefixes/PrefixSet"
has_prefix "$report" "$root/envprefix/drive_c/Games/Env Game/Env Game.exe" "$root/envprefix"
has_game "$report" "$HOME/ROMs/snes/Chrono Trigger.sfc"
has_game "$report" "$HOME/ROMs/nes/Metroid.nes"
no_path "$report" "$HOME/ROMs/nes/Metroid.nes.bak"
no_path "$report" "$HOME/ROMs/nes/linked.nes"
has_source_path "$report" "Desktop" "$root/systembin/system-game"
printf '%s' "$report" | jq -e --arg path "$root/systembin/system-game" 'any(.games[]; .path == $path and .title == "System Game" and (.cover|endswith("/systembin/icon.png")))' >/dev/null
has_source_path "$report" "Desktop" "$root/systembin/user-game"
no_path "$report" "$root/systembin/system-utility"
no_path "$report" "$root/systembin/nozarashi"
no_path "$report" "$root/systembin/nazorashi"
no_path "$report" "$root/systembin/nazorashi-engine"
no_path "$report" "$root/systembin/unsafe-link"
expect_ok "$engine" sources
printf '%s' "$(cat "$root/out")" | jq -e --arg new "$root/systembin/nozarashi" --arg old "$root/systembin/nazorashi" --arg engine "$root/systembin/nazorashi-engine" 'all(.[]; .path != $new and .path != $old and .path != $engine and .title != "Tide Pool" and .title != "Nazorashi")' >/dev/null
no_path "$report" "$HOME/Games/Common Game/helper.exe"
no_path "$report" "$HOME/Games/Common Game/CrashHandler.exe"
no_path "$report" "$HOME/Games/Common Game/setup.exe"
no_path "$report" "$HOME/Games/Common Game/uninstall.exe"
no_path "$report" "$HOME/Games/Common Game/UnityCrashHandler.exe"
no_path "$report" "$HOME/Games/Registered Game/Registered Game"
if test "$(id -u)" != 0; then
    no_path "$report" "$HOME/Games/No Access/No Access.exe"
    chmod 755 "$HOME/Games/No Access"
fi
printf '%s' "$report" | jq -e --arg title "Common Game" '[.games[] | select(.title == $title)] | length == 1' >/dev/null

expect_fail "$engine" discovery add "$HOME"
expect_fail "$engine" discovery add "$root/missing"
ln -s "$custom" "$root/linked-custom"
expect_fail "$engine" discovery add "$root/linked-custom"
ln -s /usr "$root/linked-usr"
expect_fail "$engine" discovery add "$root/linked-usr/share"
mkdir -p "$root/disk/Shelf"
ln -s "$root/disk" "$root/current"
expect_ok "$engine" discovery add "$root/current/Shelf"
jq -e --arg dir "$root/disk/Shelf" '.folders | index($dir) != null' "$root/out" >/dev/null
expect_ok "$engine" discovery remove "$root/current/Shelf"
expect_fail "$engine" discovery remove "$root/not-listed"
expect_fail "$engine" discovery
expect_fail "$engine" discovery nope
expect_fail "$engine" discovery add

expect_ok "$engine" discovery remove "$custom"
report=$(cat "$root/out")
printf '%s' "$report" | jq -e '.automatic == true and .folders == [] and .games == []' >/dev/null
expect_ok "$engine" discovery auto
report=$(cat "$root/out")
no_path "$report" "$custom/Standalone Game"
has_game "$report" "$HOME/Games/Common Game/Common Game.exe"

printf 'not json' > "$XDG_DATA_HOME/nozarashi/discovery.json"
expect_fail "$engine" discovery auto
test "$(wc -l < "$root/err")" -le 2
printf '%s\n' '{"automatic":true,"folders":[]}' > "$XDG_DATA_HOME/nozarashi/discovery.json"
expect_ok "$engine" discovery auto
printf 'Discovery scanning, custom roots, helpers, prefixes, duplicates, settings and failures passed.\n'
