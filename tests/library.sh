#!/bin/sh
set -eu
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export HOME="$root/home" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache" XDG_STATE_HOME="$root/state"
mkdir -p "$HOME"
engine=${ENGINE:-$PWD/build/nazorashi-engine}

make_exec() {
    mkdir -p "$(dirname "$1")"
    printf '%s\n' "$2" > "$1"
    chmod +x "$1"
}

"$engine" library-meta | jq -e 'length == 0' >/dev/null

steamapps="$HOME/.local/share/Steam/steamapps"
steam_game="$steamapps/common/Steam Game"
mkdir -p "$steam_game" "$steamapps/compatdata/123/pfx"
printf 'x' > "$steam_game/Steam Game.exe"
cat > "$steamapps/appmanifest_123.acf" <<'EOF'
"AppState"
{
    "appid" "123"
    "name" "Steam Game"
    "installdir" "Steam Game"
}
EOF

extra_lib="$root/steamlib"
mkdir -p "$extra_lib/steamapps/common/Extra Quest"
printf 'x' > "$extra_lib/steamapps/common/Extra Quest/Extra Quest.exe"
cat > "$extra_lib/steamapps/appmanifest_456.acf" <<'EOF'
"AppState"
{
    "appid" "456"
    "name" "Extra Quest"
    "installdir" "Extra Quest"
}
EOF
cat > "$steamapps/libraryfolders.vdf" <<EOF
"libraryfolders"
{
    "0"
    {
        "path" "$root/steamlib"
    }
}
EOF

make_exec "$HOME/GOG Games/Dusk GOG/dusk.sh" '#!/bin/sh'
mkdir -p "$HOME/GOG Games/Dusk GOG/prefix"

mkdir -p "$HOME/Games/Heroic/Hero Game" "$HOME/Games/Heroic/Prefixes/Hero Game"
printf 'x' > "$HOME/Games/Heroic/Hero Game/Hero.exe"
mkdir -p "$XDG_CONFIG_HOME/heroic/GamesConfig"
cat > "$XDG_CONFIG_HOME/heroic/GamesConfig/hero.json" <<EOF
{"app_name":"Hero Game","title":"Heroic Game","install_path":"$HOME/Games/Heroic/Hero Game","runner":"legendary"}
EOF

mkdir -p "$HOME/Legendary Game/Binaries" "$XDG_CONFIG_HOME/legendary/Prefixes/leg"
printf 'x' > "$HOME/Legendary Game/Binaries/Legendary.exe"
cat > "$XDG_CONFIG_HOME/legendary/installed.json" <<EOF
{"leg":{"title":"Legendary Game","install_path":"$HOME/Legendary Game","executable":"Binaries/Legendary.exe"}}
EOF

mkdir -p "$HOME/Lutris Game" "$XDG_CONFIG_HOME/lutris/games"
make_exec "$HOME/Lutris Game/run.sh" '#!/bin/sh'
cat > "$XDG_CONFIG_HOME/lutris/games/lutris-game-1.yml" <<EOF
game:
  exe: $HOME/Lutris Game/run.sh
  prefix: $HOME/Lutris Game
game_name: Lutris Game
EOF

mkdir -p "$XDG_DATA_HOME/applications" "$HOME/Desktop Game"
make_exec "$HOME/Desktop Game/desk.sh" '#!/bin/sh'
printf 'icon' > "$HOME/Desktop Game/icon.png"
cat > "$XDG_DATA_HOME/applications/desk.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Desktop Game
Exec="$HOME/Desktop Game/desk.sh" %U
Icon=$HOME/Desktop Game/icon.png
Categories=Game;
EOF
cat > "$XDG_DATA_HOME/applications/unsafe.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Shell
Exec=/bin/sh -c true
Categories=Game;
EOF
cat > "$XDG_DATA_HOME/applications/hidden.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Hidden Game
Exec="$HOME/Desktop Game/desk.sh"
NoDisplay=true
Categories=Game;
EOF

custom="$root/custom"
make_exec "$custom/Custom Game/Custom Game" '#!/bin/sh'
make_exec "$custom/Nested Game/bin/Nested Game" '#!/bin/sh'
mkdir -p "$custom/roms"
printf 'rom' > "$custom/roms/Chrono Trigger.sfc"
ln -s "$root" "$custom/loop"

sources=$("$engine" sources "$custom")
printf '%s' "$sources" | jq -e --arg steam_prefix "$XDG_DATA_HOME/nazorashi/prefixes/steam-123" '
    length >= 9 and
    all(.[]; (keys | sort) == ["appid","cover","hero","path","prefix","source","title"] and (.source|type)=="string" and (.title|type)=="string" and (.path|type)=="string" and (.prefix|type)=="string" and (.cover|type)=="string") and
    any(.[]; .source == "Steam" and .title == "Steam Game" and .prefix == $steam_prefix) and
    any(.[]; .source == "Steam" and .title == "Extra Quest") and
    any(.[]; .source == "GOG" and .title == "Dusk GOG") and
    any(.[]; .source == "Heroic" and .title == "Heroic Game" and (.prefix|endswith("/Games/Heroic/Prefixes/Hero Game"))) and
    any(.[]; .source == "Legendary" and .title == "Legendary Game" and (.prefix|endswith("/config/legendary/Prefixes/leg"))) and
    any(.[]; .source == "Lutris" and .title == "Lutris Game") and
    any(.[]; .source == "Desktop" and .title == "Desktop Game" and (.cover|endswith("/Desktop Game/icon.png"))) and
    any(.[]; .source == "Folder" and .title == "Chrono Trigger" and (.path|endswith("/roms/Chrono Trigger.sfc"))) and
    any(.[]; .source == "Folder" and .title == "Custom Game") and
    any(.[]; .source == "Folder" and .title == "Nested Game") and
    all(.[]; .path != "/bin/sh") and
    all(.[]; .title != "Shell") and
    all(.[]; .title != "Hidden Game")
' >/dev/null
printf '%s' "$sources" | jq -r '.[].path' | while IFS= read -r path; do test -e "$path"; done
printf '%s' "$sources" | jq -r '.[].prefix' | while IFS= read -r prefix; do
    if [ -n "$prefix" ]; then
        if ! test -d "$prefix"; then
            case "$prefix" in
                "$XDG_DATA_HOME/nazorashi/prefixes/"*) ;;
                *) exit 1 ;;
            esac
        fi
    fi
done

default_sources=$("$engine" sources)
printf '%s' "$default_sources" | jq -e 'any(.[]; .source == "Steam") and all(.[]; .source != "Folder") and all(.[]; .title != "Shell")' >/dev/null
if "$engine" sources "$root/missing" >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && test -s "$root/err"

saves="$root/saves"
remote="$root/remote"
mkdir -p "$saves/profile"
printf 'local' > "$saves/slot1.sav"
printf 'cfg' > "$saves/profile/settings.cfg"
"$engine" library-save game-1 "{\"id\":\"game-1\",\"collections\":[\"RPG\",\" RPG \",\"Favorites\"],\"saves\":\"$saves\",\"remote\":\"$remote\"}"
"$engine" library-meta | jq -e --arg saves "$saves" --arg remote "$remote" 'length == 1 and .[0].id == "game-1" and .[0].collections == ["RPG","Favorites"] and .[0].saves == $saves and .[0].remote == $remote' >/dev/null
test "$(stat -c %a "$XDG_STATE_HOME/nazorashi/library-meta.json")" = 600
test "$(stat -c %a "$XDG_STATE_HOME/nazorashi")" = 700
"$engine" library-save game-1 "{\"id\":\"game-1\",\"collections\":[\"Favorites\"],\"saves\":\"$saves\",\"remote\":\"$remote\"}"
"$engine" library-meta | jq -e 'length == 1 and .[0].collections == ["Favorites"]' >/dev/null
"$engine" collections game-1 '["RPG"," RPG ","Co-op"]'
"$engine" library-meta | jq -e --arg saves "$saves" --arg remote "$remote" 'length == 1 and .[0].collections == ["RPG","Co-op"] and .[0].saves == $saves and .[0].remote == $remote' >/dev/null
if "$engine" collections game-1 '{"RPG":true}' >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && test -s "$root/err"
"$engine" library-save game-2 '{"id":"game-2"}'
"$engine" library-meta | jq -e 'length == 2 and any(.[]; .id == "game-2" and .collections == [] and .saves == "" and .remote == "")' >/dev/null
if "$engine" library-save game-1 '{"id":"other","collections":[],"saves":"","remote":""}' >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && test -s "$root/err"
if "$engine" library-save game-3 "{\"id\":\"game-3\",\"saves\":\"relative/saves\",\"remote\":\"\"}" >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && test -s "$root/err"
if "$engine" library-save game-3 "{\"id\":\"game-3\",\"saves\":\"/\",\"remote\":\"\"}" >"$root/out" 2>"$root/err"; then exit 1; fi
if "$engine" library-save game-3 "{\"id\":\"game-3\",\"saves\":\"\",\"remote\":\"relative\"}" >"$root/out" 2>"$root/err"; then exit 1; fi

"$engine" save-copy game-1 push
test "$(cat "$remote/slot1.sav")" = local
test "$(cat "$remote/profile/settings.cfg")" = cfg
printf 'outside' > "$root/protected"
ln -s "$root/protected" "$remote/link"
printf 'new' > "$saves/link"
if "$engine" save-copy game-1 push >"$root/out" 2>"$root/err"; then exit 1; fi
test "$(cat "$root/protected")" = outside
rm "$remote/link" "$saves/link"
printf 'remote-only' > "$remote/remote-only.sav"
printf 'remote' > "$remote/slot1.sav"
printf 'from-remote' > "$remote/from-remote.sav"
printf 'local-2' > "$saves/slot1.sav"
printf 'keep' > "$saves/keep.sav"
"$engine" save-copy game-1 pull
test "$(cat "$saves/slot1.sav")" = remote
test "$(cat "$saves/from-remote.sav")" = from-remote
test "$(cat "$saves/keep.sav")" = keep
test "$(cat "$remote/remote-only.sav")" = remote-only
backups=$(find "$XDG_STATE_HOME/nazorashi/save-backups" -name slot1.sav -print)
test -n "$backups"
found_backup=0
for backup in $backups; do
    if [ "$(cat "$backup")" = local-2 ]; then found_backup=1; fi
done
test "$found_backup" = 1
find "$XDG_STATE_HOME/nazorashi/save-backups" -name keep.sav | grep -q .
if command -v flock >/dev/null 2>&1; then
    mkdir -p "$XDG_DATA_HOME/nazorashi"
    touch "$XDG_DATA_HOME/nazorashi/maintenance.lock"
    (flock -n 9 && sleep 4) 9>"$XDG_DATA_HOME/nazorashi/maintenance.lock" &
    holder=$!
    sleep 0.3
    if "$engine" save-copy game-1 push >"$root/out" 2>"$root/err"; then kill "$holder" 2>/dev/null || true; exit 1; fi
    test ! -s "$root/out" && test -s "$root/err"
    kill "$holder" 2>/dev/null || true
    wait "$holder" 2>/dev/null || true
fi
if "$engine" save-copy game-1 bogus >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && test -s "$root/err"
if "$engine" save-copy missing push >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && test -s "$root/err"

mkdir -p "$root/same"
"$engine" library-save game-5 "{\"id\":\"game-5\",\"saves\":\"$root/same\",\"remote\":\"$root/same\"}"
printf 'untouched' > "$root/same/file.sav"
if "$engine" save-copy game-5 push >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && test -s "$root/err"
test "$(cat "$root/same/file.sav")" = untouched

mkdir -p "$root/bin" "$root/emptybin" "$root/rclone-saves"
make_exec "$root/bin/rclone" '#!/bin/sh
printf "%s\n" "$*" >> "$HOME/rclone.log"
if [ -e "$HOME/offline" ]; then exit 1; fi
if [ "$1" = lsf ]; then
    [ -d "$HOME/rclone-cloud" ] || exit 3
    test "$TZ" = UTC && cd "$HOME/rclone-cloud" && find . -type f -printf "%P;%s;%T+\n"
    exit
fi
if [ "$1" != "copy" ]; then exit 2; fi
src=$2
dst=$3
case "$dst" in
    cloud:*) mkdir -p "$HOME/rclone-cloud"; cp -R "$src"/. "$HOME/rclone-cloud"/ ;;
esac
case "$src" in
    cloud:*) mkdir -p "$dst"; cp -R "$HOME/rclone-cloud"/. "$dst"/ ;;
esac'
printf 'cloud' > "$root/rclone-saves/slot.sav"
"$engine" library-save game-3 "{\"id\":\"game-3\",\"saves\":\"$root/rclone-saves\",\"remote\":\"cloud:games/Dusk\"}"
PATH="$root/bin:$PATH" "$engine" save-copy game-3 push
grep -q "copy $root/rclone-saves cloud:games/Dusk" "$HOME/rclone.log"
test "$(cat "$HOME/rclone-cloud/slot.sav")" = cloud
printf 'cloud-new' > "$HOME/rclone-cloud/slot.sav"
printf 'local-old' > "$root/rclone-saves/slot.sav"
PATH="$root/bin:$PATH" "$engine" save-copy game-3 pull
test "$(cat "$root/rclone-saves/slot.sav")" = cloud-new
grep -q "copy cloud:games/Dusk $root/rclone-saves" "$HOME/rclone.log"
find "$XDG_STATE_HOME/nazorashi/save-backups" -name slot.sav -exec sh -c 'grep -q local-old "$1"' sh {} \;
"$engine" library-save game-4 "{\"id\":\"game-4\",\"saves\":\"$root/rclone-saves\",\"remote\":\"cloud:games/Missing\"}"
if PATH="$root/emptybin" "$engine" save-copy game-4 push >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && grep -q rclone "$root/err"

make_exec "$HOME/Shortcut Game" '#!/bin/sh'
printf 'cover' > "$HOME/shortcut.png"
"$engine" add "$HOME/Shortcut Game" "Shortcut Game" "" "$HOME/shortcut.png"
game_id=$("$engine" list | jq -er '.[] | select(.title == "Shortcut Game") | .id')
"$engine" shortcut "$game_id"
desktop=$(find "$XDG_DATA_HOME/applications" -maxdepth 1 -name 'nazorashi-*.desktop' -print)
test "$(printf '%s\n' "$desktop" | wc -l)" -eq 1
grep -q '^Name=Shortcut Game$' "$desktop"
grep -q '^Categories=Game;$' "$desktop"
shortcut_key=$(basename "$desktop" .desktop)
shortcut_key=${shortcut_key#nazorashi-}
grep -q "^X-Nazorashi-Id=$shortcut_key$" "$desktop"
grep -q "^Icon=$HOME/shortcut.png$" "$desktop"
grep -q "play \"$game_id\"" "$desktop"
grep -q "$PWD/build" "$desktop" || grep -q '/' "$desktop"
"$engine" shortcut "$game_id"
test "$(find "$XDG_DATA_HOME/applications" -maxdepth 1 -name 'nazorashi-*.desktop' -print | wc -l)" -eq 1
if command -v desktop-file-validate >/dev/null 2>&1; then desktop-file-validate "$desktop"; fi
if "$engine" shortcut missing >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && test -s "$root/err"

mkdir -p "$XDG_CACHE_HOME/nazorashi/covers" "$XDG_CACHE_HOME/nazorashi/steam" "$XDG_DATA_HOME/nazorashi/covers"
printf '0123456789' > "$XDG_CACHE_HOME/nazorashi/covers/abc.jpg"
printf '01234567890123456789' > "$XDG_CACHE_HOME/nazorashi/steam/1.png"
printf 'other' > "$XDG_CACHE_HOME/nazorashi/other.txt"
printf 'saved' > "$XDG_DATA_HOME/nazorashi/covers/saved.jpg"
ln -s "$XDG_DATA_HOME/nazorashi/covers/saved.jpg" "$XDG_CACHE_HOME/nazorashi/covers/link.jpg"
"$engine" cache-info | jq -e '.bytes == 30 and .files == 2' >/dev/null
"$engine" cache-clear
"$engine" cache-info | jq -e '.bytes == 0 and .files == 0' >/dev/null
test ! -e "$XDG_CACHE_HOME/nazorashi/covers"
test ! -e "$XDG_CACHE_HOME/nazorashi/steam"
test "$(cat "$XDG_CACHE_HOME/nazorashi/other.txt")" = other
test "$(cat "$XDG_DATA_HOME/nazorashi/covers/saved.jpg")" = saved
"$engine" cache-clear
"$engine" cache-info | jq -e '.bytes == 0 and .files == 0' >/dev/null

if XDG_CACHE_HOME="$XDG_DATA_HOME" "$engine" cache-clear 2>/dev/null; then exit 1; fi
ln -s "$XDG_DATA_HOME/nazorashi/covers" "$XDG_CACHE_HOME/nazorashi/covers"
if "$engine" cache-clear 2>/dev/null; then exit 1; fi
test "$(cat "$XDG_DATA_HOME/nazorashi/covers/saved.jpg")" = saved

shared="$root/shared"
on_pc() {
    pc=$1
    shift
    HOME="$root/$pc" XDG_DATA_HOME="$root/$pc/data" XDG_STATE_HOME="$root/$pc/state" XDG_CONFIG_HOME="$root/$pc/config" XDG_CACHE_HOME="$root/$pc/cache" "$@"
}
play_on() { on_pc "$1" "$engine" play "$(on_pc "$1" "$engine" list | jq -er '.[0].id')"; }
note_on() { on_pc "$1" "$engine" library-meta | jq -r '.[0].note'; }
for pc in desk deck; do
    make_exec "$root/$pc/Diary" '#!/bin/sh
if [ -e "$HOME/line" ]; then mkdir -p "$HOME/saves"; cat "$HOME/line" >> "$HOME/saves/diary"; rm "$HOME/line"; fi'
    on_pc "$pc" "$engine" add "$root/$pc/Diary" Diary "" ""
    on_pc "$pc" "$engine" library-save "$(on_pc "$pc" "$engine" list | jq -er '.[0].id')" "{\"saves\":\"$root/$pc/saves\",\"remote\":\"$shared\",\"auto\":true}"
done
play_on desk
test ! -e "$shared" && test -z "$(note_on desk)"
echo one > "$root/desk/line"
play_on desk
test "$(cat "$shared/diary")" = one
echo two > "$root/deck/line"
play_on deck
test "$(tr '\n' ' ' < "$shared/diary")" = "one two "
play_on desk
test "$(tr '\n' ' ' < "$root/desk/saves/diary")" = "one two "
echo away >> "$root/deck/saves/diary"
echo three > "$root/desk/line"
play_on desk
play_on deck
test "$(tr '\n' ' ' < "$root/deck/saves/diary")" = "one two away "
test "$(tr '\n' ' ' < "$shared/diary")" = "one two three "
note_on deck | grep -q "both changed"
on_pc deck "$engine" save-copy "$(on_pc deck "$engine" list | jq -er '.[0].id')" pull
test -z "$(note_on deck)"
echo four > "$root/deck/line"
play_on deck
test "$(tr '\n' ' ' < "$shared/diary")" = "one two three four "
mv "$shared" "$root/unplugged"
echo five > "$root/deck/line"
play_on deck
test ! -e "$shared"
note_on deck | grep -q "empty or missing"
mv "$root/unplugged" "$shared"
play_on deck
test "$(tail -n 1 "$shared/diary")" = five && test -z "$(note_on deck)"
rm -r "$root/deck/saves"
play_on deck
test "$(tail -n 1 "$root/deck/saves/diary")" = five

online() { PATH="$root/bin:$PATH" play_on far; }
rm -rf "$root/far" "$HOME/rclone-cloud"
make_exec "$root/far/Diary" '#!/bin/sh
echo line >> "$HOME/saves/diary"'
mkdir -p "$root/far/saves"
on_pc far "$engine" add "$root/far/Diary" Diary "" ""
on_pc far "$engine" library-save "$(on_pc far "$engine" list | jq -er '.[0].id')" "{\"saves\":\"$root/far/saves\",\"remote\":\"cloud:games/Diary\",\"auto\":true}"
online
test "$(wc -l < "$root/far/rclone-cloud/diary")" = 1
touch "$root/far/offline"
online
test "$(wc -l < "$root/far/saves/diary")" = 2
note_on far | grep -q "couldn't be reached"
rm "$root/far/offline"
online
test "$(wc -l < "$root/far/rclone-cloud/diary")" = 3 && test -z "$(note_on far)"
echo 'Library metadata, save copies, backups and syncing, shortcuts, artwork cache and source detection passed.'
