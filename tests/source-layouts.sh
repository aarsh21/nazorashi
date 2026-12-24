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
unset WINEPREFIX || true
engine=${ENGINE:-build/nazorashi-engine}
mkdir -p "$HOME" "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME" "$root/share" "$root/bin"

make_file() {
    mkdir -p "$(dirname "$1")"
    printf '%s' "${2:-x}" > "$1"
}
make_exec() {
    mkdir -p "$(dirname "$1")"
    printf '%s\n' "${2:-#!/bin/sh}" > "$1"
    chmod 755 "$1"
}
make_manifest() {
    make_file "$1" "\"AppState\"
{
    \"appid\" \"$2\"
    \"name\" \"$3\"
    \"installdir\" \"$4\"
}
"
}
expect_ok() {
    if ! "$@" >"$root/out" 2>"$root/err"; then
        cat "$root/err" >&2
        echo "Command failed: $*" >&2
        exit 1
    fi
}
entries_jq='(if type == "array" then . else .games end)'
has_entry() {
    printf '%s' "$1" | jq -e --arg source "$2" --arg title "$3" --arg path "$4" --arg prefix "$5" \
        "$entries_jq | any(.[]; .source == \$source and .title == \$title and .path == \$path and .prefix == \$prefix)" >/dev/null
}
has_title_path() {
    printf '%s' "$1" | jq -e --arg title "$2" --arg path "$3" \
        "$entries_jq | any(.[]; .title == \$title and .path == \$path)" >/dev/null
}
no_under() {
    printf '%s' "$1" | jq -e --arg dir "$2" \
        "$entries_jq | all(.[]; (.path | startswith(\$dir)) | not)" >/dev/null
}
no_compat_prefix() {
    printf '%s' "$1" | jq -e "$entries_jq | all(.[]; (.prefix | contains(\"/compatdata/\")) | not)" >/dev/null
}
no_tool_title() {
    printf '%s' "$1" | jq -e "$entries_jq | all(.[]; (.title | test(\"^(Proton|Steam Linux Runtime|Steam Runtime|Runtime Tool|Tool Game)\")) | not)" >/dev/null
}

steam="$HOME/.local/share/Steam"
steamapps="$steam/steamapps"
make_file "$steamapps/common/Steam Windows/Steam Windows.exe"
make_file "$steamapps/compatdata/100/pfx/system.reg" 'original steam prefix metadata'
make_file "$steamapps/compatdata/100/pfx/user.reg" 'original user metadata'
make_manifest "$steamapps/appmanifest_100.acf" 100 "Steam Windows" "Steam Windows"
make_exec "$steamapps/common/Native Quest/run.sh" '#!/bin/sh'
make_file "$steamapps/compatdata/500/pfx/system.reg" 'native prefix metadata'
make_manifest "$steamapps/appmanifest_500.acf" 500 "Native Quest" "Native Quest"

alt1="$root/alt library"
alt1apps="$alt1/steamapps"
make_file "$alt1apps/common/Alt Quest/Alt Quest.exe"
make_file "$alt1apps/compatdata/202/pfx/system.reg" 'alt prefix metadata'
make_manifest "$alt1apps/appmanifest_202.acf" 202 "Alt Quest" "Alt Quest"
alt2="$root/alt-old"
alt2apps="$alt2/steamapps"
make_file "$alt2apps/common/Old Library/Old Library.exe"
make_manifest "$alt2apps/appmanifest_203.acf" 203 "Old Library" "Old Library"
make_file "$steamapps/libraryfolders.vdf" "\"libraryfolders\"
{
    \"0\"
    {
        \"path\" \"$alt1\"
    }
}
"
make_file "$alt1apps/libraryfolders.vdf" "\"libraryfolders\"
{
    \"1\" \"$alt2\"
}
"

snapapps="$HOME/snap/steam/common/.local/share/Steam/steamapps"
make_file "$snapapps/common/Snap Game/Snap Game.exe"
make_file "$snapapps/compatdata/303/pfx/system.reg" 'snap prefix metadata'
make_manifest "$snapapps/appmanifest_303.acf" 303 "Snap Game" "Snap Game"
flatpakapps="$HOME/.var/app/com.valvesoftware.Steam/data/Steam/steamapps"
make_file "$flatpakapps/common/Flatpak Game/Flatpak Game.exe"
make_manifest "$flatpakapps/appmanifest_404.acf" 404 "Flatpak Game" "Flatpak Game"

make_exec "$steamapps/common/Proton - Experimental/proton" '#!/bin/sh'
make_file "$steamapps/common/Proton - Experimental/compatibilitytool.vdf" 'tool'
make_manifest "$steamapps/appmanifest_1493710.acf" 1493710 "Proton Experimental" "Proton - Experimental"
make_exec "$steamapps/common/SteamLinuxRuntime_sniper/sniper-entry" '#!/bin/sh'
make_file "$steamapps/common/SteamLinuxRuntime_sniper/toolmanifest.vdf" 'tool'
make_manifest "$steamapps/appmanifest_1628350.acf" 1628350 "Steam Linux Runtime 3.0 (sniper)" "SteamLinuxRuntime_sniper"

library_common="$HOME/SteamLibrary/steamapps/common"
make_exec "$library_common/Proton 9.0/proton" '#!/bin/sh'
make_file "$library_common/Proton 9.0/toolmanifest.vdf" 'tool'
make_exec "$library_common/SteamLinuxRuntime_sniper/runtime-bin" '#!/bin/sh'
make_file "$library_common/SteamLinuxRuntime_sniper/toolmanifest.vdf" 'tool'
make_file "$library_common/Steam Runtime Content/Tool Game.exe"
make_file "$library_common/Steam Runtime Content/toolmanifest.vdf" 'tool'

custom="$root/custom"
make_exec "$custom/Custom OK/Custom.exe"
make_file "$custom/Runtime Bundle/toolmanifest.vdf" 'tool'
make_file "$custom/Runtime Bundle/Runtime.exe"
make_file "$custom/Proton Tool/Proton.exe"

heroic="$XDG_CONFIG_HOME/heroic"
make_file "$HOME/Games/Heroic/Heroic Legend/Binaries/Heroic.exe"
mkdir -p "$HOME/Games/Heroic/Prefixes/Heroic Custom"
make_file "$heroic/GamesConfig/hero-leg.json" "{\"appName\":\"hero-leg\",\"title\":\"Wrong Title\",\"winePrefix\":\"$HOME/Games/Heroic/Prefixes/Heroic Custom\"}"
make_file "$HOME/Games/Heroic/Heroic Shared/Heroic.exe"
make_file "$heroic/GamesConfig/hero-shared.json" "{\"appName\":\"hero-shared\",\"winePrefix\":\"$steamapps/compatdata/100/pfx\"}"
make_file "$HOME/Games/Heroic/Heroic Fallback/Heroic.exe"
mkdir -p "$HOME/Games/Heroic/Prefixes/default/hero-fallback"
ln -s "$steamapps/compatdata/100/pfx" "$HOME/heroic-steam-link"
make_file "$HOME/Games/Heroic/Heroic Linked/Heroic.exe"
make_file "$heroic/GamesConfig/hero-link.json" "{\"appName\":\"hero-link\",\"winePrefix\":\"$HOME/heroic-steam-link\"}"
make_file "$heroic/legendaryConfig/legendary/installed.json" "{
  \"hero-leg\": {\"title\": \"Heroic Legend\", \"install_path\": \"$HOME/Games/Heroic/Heroic Legend\", \"executable\": \"Binaries/Heroic.exe\"},
  \"hero-shared\": {\"title\": \"Heroic Shared\", \"install_path\": \"$HOME/Games/Heroic/Heroic Shared\", \"executable\": \"Heroic.exe\"},
  \"hero-fallback\": {\"title\": \"Heroic Fallback\", \"install_path\": \"$HOME/Games/Heroic/Heroic Fallback\", \"executable\": \"Heroic.exe\"},
  \"hero-link\": {\"title\": \"Heroic Linked\", \"install_path\": \"$HOME/Games/Heroic/Heroic Linked\", \"executable\": \"Heroic.exe\"}
}"
flat_heroic="$HOME/.var/app/com.heroicgameslauncher.hgl/config/heroic"
make_file "$HOME/Games/Heroic/Flatpak Hero/Flatpak.exe"
mkdir -p "$HOME/Games/Heroic/Prefixes/Flatpak Prefix"
make_file "$flat_heroic/GamesConfig/flat-leg.json" "{\"appName\":\"flat-leg\",\"winePrefix\":\"$HOME/Games/Heroic/Prefixes/Flatpak Prefix\"}"
make_file "$flat_heroic/legendaryConfig/legendary/installed.json" "{
  \"flat-leg\": {\"title\": \"Flatpak Hero\", \"install_path\": \"$HOME/Games/Heroic/Flatpak Hero\", \"executable\": \"Flatpak.exe\"}
}"

make_file "$HOME/GOG Games/Shared GOG/GOG.exe"
mkdir -p "$HOME/GOG Games/Shared GOG/prefix"
make_file "$HOME/Lutris Shared/Lutris.exe"
make_file "$XDG_CONFIG_HOME/lutris/games/shared.yml" "game:
  exe: $HOME/Lutris Shared/Lutris.exe
  prefix: $steamapps/compatdata/100/pfx
game_name: Lutris Shared
"

art="$steam/appcache/librarycache"
make_file "$art/100_library_600x900.jpg" flat-cover
make_file "$art/100_library_hero.jpg" flat-hero
make_file "$art/202/library_600x900.jpg" folder-cover
make_file "$art/202/library_hero.jpg" folder-hero
make_file "$art/203/0123456789abcdef/library_capsule.jpg" old-cover
make_file "$art/203/fedcba9876543210/library_capsule.jpg" new-cover
touch -d '2020-01-01' "$art/203/0123456789abcdef/library_capsule.jpg"
make_file "$art/203/aaaaaaaaaaaaaaaa/library_hero.jpg" hashed-hero
make_file "$HOME/snap/steam/common/.local/share/Steam/appcache/librarycache/303/library_600x900.jpg" snap-cover
make_file "$HOME/.var/app/com.valvesoftware.Steam/data/Steam/appcache/librarycache/404_library_600x900.jpg" flatpak-cover

snapshot() {
    for dir in "$HOME" "$alt1" "$alt2" "$custom" "$XDG_CONFIG_HOME/lutris"; do
        if test -d "$dir"; then
            find "$dir" -printf '%y %m %s %p\n'
            find "$dir" -type f -exec sha256sum {} +
        fi
    done | sort
}
snapshot > "$root/before.sha"

expect_ok "$engine" sources
sources=$(cat "$root/out")
steam_prefix_100="$XDG_DATA_HOME/nazorashi/prefixes/steam-100"
has_entry "$sources" "Steam" "Steam Windows" "$steamapps/common/Steam Windows/Steam Windows.exe" "$steam_prefix_100"
has_entry "$sources" "Steam" "Native Quest" "$steamapps/common/Native Quest/run.sh" ""
has_entry "$sources" "Steam" "Alt Quest" "$alt1apps/common/Alt Quest/Alt Quest.exe" "$XDG_DATA_HOME/nazorashi/prefixes/steam-202"
has_entry "$sources" "Steam" "Old Library" "$alt2apps/common/Old Library/Old Library.exe" "$XDG_DATA_HOME/nazorashi/prefixes/steam-203"
has_entry "$sources" "Steam" "Snap Game" "$snapapps/common/Snap Game/Snap Game.exe" "$XDG_DATA_HOME/nazorashi/prefixes/steam-303"
has_entry "$sources" "Steam" "Flatpak Game" "$flatpakapps/common/Flatpak Game/Flatpak Game.exe" "$XDG_DATA_HOME/nazorashi/prefixes/steam-404"
has_entry "$sources" "Heroic" "Heroic Legend" "$HOME/Games/Heroic/Heroic Legend/Binaries/Heroic.exe" "$HOME/Games/Heroic/Prefixes/Heroic Custom"
has_entry "$sources" "Heroic" "Heroic Shared" "$HOME/Games/Heroic/Heroic Shared/Heroic.exe" "$steam_prefix_100"
has_entry "$sources" "Heroic" "Heroic Fallback" "$HOME/Games/Heroic/Heroic Fallback/Heroic.exe" "$HOME/Games/Heroic/Prefixes/default/hero-fallback"
has_entry "$sources" "Heroic" "Heroic Linked" "$HOME/Games/Heroic/Heroic Linked/Heroic.exe" "$steam_prefix_100"
has_entry "$sources" "Heroic" "Flatpak Hero" "$HOME/Games/Heroic/Flatpak Hero/Flatpak.exe" "$HOME/Games/Heroic/Prefixes/Flatpak Prefix"
has_entry "$sources" "GOG" "Shared GOG" "$HOME/GOG Games/Shared GOG/GOG.exe" "$HOME/GOG Games/Shared GOG/prefix"
has_entry "$sources" "Lutris" "Lutris Shared" "$HOME/Lutris Shared/Lutris.exe" "$steam_prefix_100"
has_art() {
    printf '%s' "$1" | jq -e --arg appid "$2" --arg cover "$3" --arg hero "$4" \
        "$entries_jq | any(.[]; .source == \"Steam\" and .appid == \$appid and .cover == \$cover and .hero == \$hero)" >/dev/null
}
check_art() {
    has_art "$1" 100 "$art/100_library_600x900.jpg" "$art/100_library_hero.jpg"
    has_art "$1" 202 "$art/202/library_600x900.jpg" "$art/202/library_hero.jpg"
    has_art "$1" 203 "$art/203/fedcba9876543210/library_capsule.jpg" "$art/203/aaaaaaaaaaaaaaaa/library_hero.jpg"
    has_art "$1" 303 "$HOME/snap/steam/common/.local/share/Steam/appcache/librarycache/303/library_600x900.jpg" ''
    has_art "$1" 404 "$HOME/.var/app/com.valvesoftware.Steam/data/Steam/appcache/librarycache/404_library_600x900.jpg" ''
    has_art "$1" 500 '' ''
}
check_art "$sources"
no_compat_prefix "$sources"
no_tool_title "$sources"
no_under "$sources" "$steamapps/common/Proton - Experimental"
no_under "$sources" "$steamapps/common/SteamLinuxRuntime_sniper"
no_under "$sources" "$library_common/Proton 9.0"
no_under "$sources" "$library_common/SteamLinuxRuntime_sniper"
no_under "$sources" "$library_common/Steam Runtime Content"

expect_ok "$engine" sources "$custom"
custom_report=$(cat "$root/out")
has_entry "$custom_report" "Folder" "Custom OK" "$custom/Custom OK/Custom.exe" ""
no_under "$custom_report" "$custom/Runtime Bundle"
no_under "$custom_report" "$custom/Proton Tool"
no_tool_title "$custom_report"

expect_ok "$engine" discovery scan
report=$(cat "$root/out")
check_art "$report"
has_entry "$report" "Steam" "Steam Windows" "$steamapps/common/Steam Windows/Steam Windows.exe" "$steam_prefix_100"
has_entry "$report" "Steam" "Alt Quest" "$alt1apps/common/Alt Quest/Alt Quest.exe" "$XDG_DATA_HOME/nazorashi/prefixes/steam-202"
has_entry "$report" "Steam" "Snap Game" "$snapapps/common/Snap Game/Snap Game.exe" "$XDG_DATA_HOME/nazorashi/prefixes/steam-303"
has_entry "$report" "Heroic" "Heroic Legend" "$HOME/Games/Heroic/Heroic Legend/Binaries/Heroic.exe" "$HOME/Games/Heroic/Prefixes/Heroic Custom"
has_entry "$report" "Heroic" "Heroic Shared" "$HOME/Games/Heroic/Heroic Shared/Heroic.exe" "$steam_prefix_100"
has_entry "$report" "Heroic" "Flatpak Hero" "$HOME/Games/Heroic/Flatpak Hero/Flatpak.exe" "$HOME/Games/Heroic/Prefixes/Flatpak Prefix"
has_title_path "$report" "Heroic Legend" "$HOME/Games/Heroic/Heroic Legend/Binaries/Heroic.exe"
no_compat_prefix "$report"
no_tool_title "$report"
no_under "$report" "$steamapps/common/Proton - Experimental"
no_under "$report" "$steamapps/common/SteamLinuxRuntime_sniper"
no_under "$report" "$library_common/Proton 9.0"
no_under "$report" "$library_common/SteamLinuxRuntime_sniper"
no_under "$report" "$library_common/Steam Runtime Content"

expect_ok "$engine" add "$alt1apps/common/Alt Quest/Alt Quest.exe" "Alt Quest" "$XDG_DATA_HOME/nazorashi/prefixes/steam-202" ""
expect_ok "$engine" discovery scan
report=$(cat "$root/out")
no_compat_prefix "$report"
no_tool_title "$report"
no_under "$report" "$library_common/Proton 9.0"
no_under "$report" "$library_common/SteamLinuxRuntime_sniper"
no_under "$report" "$library_common/Steam Runtime Content"

steam_exe="$steamapps/common/Steam Windows/Steam Windows.exe"
expect_ok "$engine" add "$steam_exe" 'Steam Windows' "$steam_prefix_100" '' '' '' Steam 100 ''
expect_ok "$engine" add "$steam_exe" 'Steam Windows' "$steam_prefix_100" '' '' '' Steam 100 ''
expect_ok "$engine" list
jq -e '[.[] | select(.appid == "100")] | length == 1' "$root/out" >/dev/null
expect_ok "$engine" discovery scan
jq -e 'all(.games[]; .appid != "100")' "$root/out" >/dev/null

snapshot > "$root/after.sha"
cmp "$root/before.sha" "$root/after.sha"
echo 'Steam layouts, tools, prefixes, Heroic records and untouched source metadata passed.'
