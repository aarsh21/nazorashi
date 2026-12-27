#!/bin/sh
set -eu
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export HOME="$root/home" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache" XDG_STATE_HOME="$root/state"
mkdir -p "$HOME"
engine=${ENGINE:-$PWD/build/nozarashi-engine}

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
printf '%s' "$sources" | jq -e --arg steam_prefix "$XDG_DATA_HOME/nozarashi/prefixes/steam-123" '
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
                "$XDG_DATA_HOME/nozarashi/prefixes/"*) ;;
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
test "$(stat -c %a "$XDG_STATE_HOME/nozarashi/library-meta.json")" = 600
test "$(stat -c %a "$XDG_STATE_HOME/nozarashi")" = 700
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
backups=$(find "$XDG_STATE_HOME/nozarashi/save-backups" -name slot1.sav -print)
test -n "$backups"
found_backup=0
for backup in $backups; do
    if [ "$(cat "$backup")" = local-2 ]; then found_backup=1; fi
done
test "$found_backup" = 1
find "$XDG_STATE_HOME/nozarashi/save-backups" -name keep.sav | grep -q .
if command -v flock >/dev/null 2>&1; then
    mkdir -p "$XDG_DATA_HOME/nozarashi"
    touch "$XDG_DATA_HOME/nozarashi/maintenance.lock"
    (flock -n 9 && sleep 4) 9>"$XDG_DATA_HOME/nozarashi/maintenance.lock" &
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
if "$engine" library-save game-5 "{\"id\":\"game-5\",\"saves\":\"$root/same\",\"remote\":\"$root/same\"}" >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && test -s "$root/err"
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
find "$XDG_STATE_HOME/nozarashi/save-backups" -name slot.sav -exec sh -c 'grep -q local-old "$1"' sh {} \;
"$engine" library-save game-4 "{\"id\":\"game-4\",\"saves\":\"$root/rclone-saves\",\"remote\":\"cloud:games/Missing\"}"
if PATH="$root/emptybin" "$engine" save-copy game-4 push >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && grep -q rclone "$root/err"
mkdir -p "$root/cloud-conflict-saves"
printf 'local-cloud-new' > "$root/cloud-conflict-saves/slot.sav"
printf 'cloud-old' > "$HOME/rclone-cloud/slot.sav"
"$engine" library-save cloud-conflict "$(jq -cn --arg s "$root/cloud-conflict-saves" --arg r "cloud:games/Conflict" '{saves:$s,remote:$r}')"
if PATH="$root/bin:$PATH" "$engine" save-copy cloud-conflict push >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && grep -q "Choose which to keep" "$root/err"
test "$(cat "$HOME/rclone-cloud/slot.sav")" = cloud-old
PATH="$root/bin:$PATH" "$engine" save-compare cloud-conflict | jq -e '.local_changed > 0 and .backup_changed > 0' >/dev/null
PATH="$root/bin:$PATH" "$engine" save-copy cloud-conflict replace
test "$(cat "$HOME/rclone-cloud/slot.sav")" = local-cloud-new
find "$XDG_STATE_HOME/nozarashi/save-backups" -name slot.sav -exec sh -c 'grep -q cloud-old "$1"' sh {} \;
grep -q "copy cloud:games/Conflict " "$HOME/rclone.log"

make_exec "$HOME/Shortcut Game" '#!/bin/sh'
printf 'cover' > "$HOME/shortcut.png"
"$engine" add "$HOME/Shortcut Game" "Shortcut Game" "" "$HOME/shortcut.png"
game_id=$("$engine" list | jq -er '.[] | select(.title == "Shortcut Game") | .id')
"$engine" shortcut "$game_id"
desktop=$(find "$XDG_DATA_HOME/applications" -maxdepth 1 -name 'nozarashi-*.desktop' -print)
test "$(printf '%s\n' "$desktop" | wc -l)" -eq 1
grep -q '^Name=Shortcut Game$' "$desktop"
grep -q '^Categories=Game;$' "$desktop"
shortcut_key=$(basename "$desktop" .desktop)
shortcut_key=${shortcut_key#nozarashi-}
grep -q "^X-Nazorashi-Id=$shortcut_key$" "$desktop"
grep -q "^Icon=$HOME/shortcut.png$" "$desktop"
grep -q "play \"$game_id\"" "$desktop"
grep -q "$PWD/build" "$desktop" || grep -q '/' "$desktop"
"$engine" shortcut "$game_id"
test "$(find "$XDG_DATA_HOME/applications" -maxdepth 1 -name 'nozarashi-*.desktop' -print | wc -l)" -eq 1
if command -v desktop-file-validate >/dev/null 2>&1; then desktop-file-validate "$desktop"; fi
if "$engine" shortcut missing >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && test -s "$root/err"

mkdir -p "$XDG_CACHE_HOME/nozarashi/covers" "$XDG_CACHE_HOME/nozarashi/steam" "$XDG_DATA_HOME/nozarashi/covers"
printf '0123456789' > "$XDG_CACHE_HOME/nozarashi/covers/abc.jpg"
printf '01234567890123456789' > "$XDG_CACHE_HOME/nozarashi/steam/1.png"
printf 'other' > "$XDG_CACHE_HOME/nozarashi/other.txt"
printf 'saved' > "$XDG_DATA_HOME/nozarashi/covers/saved.jpg"
ln -s "$XDG_DATA_HOME/nozarashi/covers/saved.jpg" "$XDG_CACHE_HOME/nozarashi/covers/link.jpg"
"$engine" cache-info | jq -e '.bytes == 30 and .files == 2' >/dev/null
"$engine" cache-clear
"$engine" cache-info | jq -e '.bytes == 0 and .files == 0' >/dev/null
test ! -e "$XDG_CACHE_HOME/nozarashi/covers"
test ! -e "$XDG_CACHE_HOME/nozarashi/steam"
test "$(cat "$XDG_CACHE_HOME/nozarashi/other.txt")" = other
test "$(cat "$XDG_DATA_HOME/nozarashi/covers/saved.jpg")" = saved
"$engine" cache-clear
"$engine" cache-info | jq -e '.bytes == 0 and .files == 0' >/dev/null

if XDG_CACHE_HOME="$XDG_DATA_HOME" "$engine" cache-clear 2>/dev/null; then exit 1; fi
ln -s "$XDG_DATA_HOME/nozarashi/covers" "$XDG_CACHE_HOME/nozarashi/covers"
if "$engine" cache-clear 2>/dev/null; then exit 1; fi
test "$(cat "$XDG_DATA_HOME/nozarashi/covers/saved.jpg")" = saved

shared="$root/shared"
shared_dir="$shared/Diary"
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
test ! -e "$shared_dir" && test -z "$(note_on desk)"
echo one > "$root/desk/line"
play_on desk
test "$(cat "$shared_dir/diary")" = one
on_pc desk "$engine" library-meta | jq -e --arg id "$(on_pc desk "$engine" list | jq -er '.[0].id')" '.[] | select(.id == $id) | .backed_up and .backed_at > 0' >/dev/null
echo two > "$root/deck/line"
play_on deck
test "$(tr '\n' ' ' < "$shared_dir/diary")" = "one two "
play_on desk
test "$(tr '\n' ' ' < "$root/desk/saves/diary")" = "one two "
echo away >> "$root/deck/saves/diary"
echo three > "$root/desk/line"
play_on desk
play_on deck
test "$(tr '\n' ' ' < "$root/deck/saves/diary")" = "one two away "
test "$(tr '\n' ' ' < "$shared_dir/diary")" = "one two three "
note_on deck | grep -q "both changed"
on_pc deck "$engine" save-copy "$(on_pc deck "$engine" list | jq -er '.[0].id')" pull
test -z "$(note_on deck)"
echo four > "$root/deck/line"
play_on deck
test "$(tr '\n' ' ' < "$shared_dir/diary")" = "one two three four "
mv "$shared" "$root/unplugged"
echo five > "$root/deck/line"
play_on deck
test ! -e "$shared"
note_on deck | grep -q "empty or missing"
mv "$root/unplugged" "$shared"
play_on deck
test "$(tail -n 1 "$shared_dir/diary")" = five && test -z "$(note_on deck)"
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

mkdir -p "$root/game-hades" "$root/game-balatro" "$root/game-other" "$root/saves-hades" "$root/saves-balatro" "$root/saves-other" "$root/backup-shared"
printf 'hades-one' > "$root/saves-hades/Profile1.sav"
printf 'balatro-one' > "$root/saves-balatro/Profile1.sav"
make_exec "$root/game-hades/Game.exe" '#!/bin/sh'
make_exec "$root/game-balatro/Game.exe" '#!/bin/sh'
make_exec "$root/game-other/Game.exe" '#!/bin/sh'
"$engine" add "$root/game-hades/Game.exe" Hades "" ""
"$engine" add "$root/game-balatro/Game.exe" Balatro "" ""
"$engine" add "$root/game-other/Game.exe" Other "" ""
hades=$("$engine" list | jq -er --arg p "$root/game-hades/Game.exe" '.[] | select(.path == $p) | .id')
balatro=$("$engine" list | jq -er --arg p "$root/game-balatro/Game.exe" '.[] | select(.path == $p) | .id')
other=$("$engine" list | jq -er --arg p "$root/game-other/Game.exe" '.[] | select(.path == $p) | .id')
"$engine" library-save "$hades" "$(jq -cn --arg s "$root/saves-hades" --arg r "$root/backup-shared" '{saves:$s,remote:$r}')"
"$engine" library-save "$balatro" "$(jq -cn --arg s "$root/saves-balatro" --arg r "$root/backup-shared" '{saves:$s,remote:$r}')"
remote_hades=$("$engine" library-meta | jq -er --arg id "$hades" '.[] | select(.id == $id) | .remote')
remote_balatro=$("$engine" library-meta | jq -er --arg id "$balatro" '.[] | select(.id == $id) | .remote')
test "$remote_hades" = "$root/backup-shared/Hades"
test "$remote_balatro" = "$root/backup-shared/Balatro"
"$engine" save-copy "$hades" push
"$engine" save-copy "$balatro" push
test "$(cat "$remote_hades/Profile1.sav")" = hades-one
test "$(cat "$remote_balatro/Profile1.sav")" = balatro-one
"$engine" library-meta | jq -e --arg id "$hades" '.[] | select(.id == $id) | .backed_up and (.backed_at > 0)' >/dev/null
hades_at=$("$engine" library-meta | jq -er --arg id "$hades" '.[] | select(.id == $id) | .backed_at')
mv "$remote_hades" "$root/backup-shared/Hades-away"
printf 'blocked' > "$remote_hades"
if "$engine" save-copy "$hades" push >"$root/out" 2>"$root/err"; then exit 1; fi
"$engine" library-meta | jq -e --arg id "$hades" --argjson at "$hades_at" '.[] | select(.id == $id) | .backed_up and .backed_at == $at' >/dev/null
rm "$remote_hades"
mv "$root/backup-shared/Hades-away" "$remote_hades"
rm -rf "$XDG_STATE_HOME/nozarashi/save-sync"
"$engine" save-copy "$hades" pull
mark=$(find "$XDG_STATE_HOME/nozarashi/save-sync" -type f -name '*.json' -print -quit)
"$engine" save-copy "$balatro" pull
test -n "$mark"
jq 'del(.at)' "$mark" > "$root/old-mark.json"
cp "$root/old-mark.json" "$mark"
"$engine" library-meta | jq -e --arg id "$hades" '.[] | select(.id == $id) | .backed_up and .backed_at == 0' >/dev/null
"$engine" save-copy "$hades" push
printf 'balatro-local' > "$root/saves-balatro/Profile1.sav"
printf 'hades-local' > "$root/saves-hades/Profile1.sav"
"$engine" save-copy "$hades" pull
test "$(cat "$root/saves-hades/Profile1.sav")" = hades-one
test "$(cat "$root/saves-balatro/Profile1.sav")" = balatro-local
test "$(cat "$remote_balatro/Profile1.sav")" = balatro-one
mkdir -p "$root/game-hades-two" "$root/saves-hades-two"
printf 'hades-two' > "$root/saves-hades-two/Profile1.sav"
make_exec "$root/game-hades-two/Game.exe" '#!/bin/sh'
"$engine" add "$root/game-hades-two/Game.exe" Hades "" ""
hades_two=$("$engine" list | jq -er --arg p "$root/game-hades-two/Game.exe" '.[] | select(.path == $p) | .id')
"$engine" library-save "$hades_two" "$(jq -cn --arg s "$root/saves-hades-two" --arg r "$root/backup-shared" '{saves:$s,remote:$r}')"
remote_two=$("$engine" library-meta | jq -er --arg id "$hades_two" '.[] | select(.id == $id) | .remote')
test "$remote_two" = "$root/backup-shared/Hades-2"
"$engine" save-copy "$hades_two" push
printf 'hades-two-local' > "$root/saves-hades-two/Profile1.sav"
"$engine" save-copy "$hades" pull
test "$(cat "$root/saves-hades-two/Profile1.sav")" = hades-two-local
"$engine" save-copy "$hades_two" pull
test "$(cat "$root/saves-hades-two/Profile1.sav")" = hades-two
test "$(cat "$root/saves-hades/Profile1.sav")" = hades-one
if "$engine" library-save "$other" "$(jq -cn --arg s "$root/saves-other" --arg r "$remote_hades" '{saves:$s,remote:$r}')" >"$root/out" 2>"$root/err"; then exit 1; fi
grep -q "overlaps another game" "$root/err"
mkdir -p "$root/game-hades-three" "$root/saves-hades-three"
make_exec "$root/game-hades-three/Game.exe" '#!/bin/sh'
"$engine" add "$root/game-hades-three/Game.exe" Hades "" ""
hades_three=$("$engine" list | jq -er --arg p "$root/game-hades-three/Game.exe" '.[] | select(.path == $p) | .id')
if "$engine" library-save "$hades_three" "$(jq -cn --arg s "$root/saves-hades-three" --arg r "$remote_hades" '{saves:$s,remote:$r}')" >"$root/out" 2>"$root/err"; then exit 1; fi
grep -q "overlaps another game" "$root/err"
mkdir -p "$root/saves-hades-moved"
"$engine" save-copy "$hades" push
"$engine" library-save "$hades" "$(jq -cn --arg s "$root/saves-hades-moved" --arg r "$remote_hades" '{saves:$s,remote:$r}')"
"$engine" library-meta | jq -e --arg id "$hades" '.[] | select(.id == $id) | (.backed_up | not) and .backed_at == 0' >/dev/null
"$engine" save-copy "$balatro" push
"$engine" library-save "$balatro" "$(jq -cn --arg s "$root/saves-balatro" --arg r "$root/backup-other" '{saves:$s,remote:$r}')"
"$engine" library-meta | jq -e --arg id "$balatro" '.[] | select(.id == $id) | (.backed_up | not) and .backed_at == 0' >/dev/null
"$engine" library-save "$hades_two" "$(jq -cn --arg s "$root/saves-hades-two" --arg r "mydrive:games" '{saves:$s,remote:$r}')"
"$engine" library-meta | jq -e --arg id "$hades_two" '.[] | select(.id == $id) | .remote == "mydrive:games/Hades"' >/dev/null
"$engine" library-save "$balatro" "$(jq -cn --arg s "$root/saves-balatro" --arg r "mydrive:games/Balatro" '{saves:$s,remote:$r}')"
"$engine" library-meta | jq -e --arg id "$balatro" '.[] | select(.id == $id) | .remote == "mydrive:games/Balatro"' >/dev/null

legacy="$root/legacy-state"
mkdir -p "$legacy/nozarashi" "$root/legacy-a" "$root/legacy-b" "$root/shared-legacy"
printf '[{"id":"legacy-a","saves":"%s","remote":"%s"},{"id":"legacy-b","saves":"%s","remote":"%s"}]' "$root/legacy-a" "$root/shared-legacy" "$root/legacy-b" "$root/shared-legacy" > "$legacy/nozarashi/library-meta.json"
chmod 600 "$legacy/nozarashi/library-meta.json"
XDG_STATE_HOME="$legacy" "$engine" library-meta | jq -e --arg r "$root/shared-legacy" 'length == 2 and .[0].remote == $r and .[1].remote == $r' >/dev/null
XDG_STATE_HOME="$legacy" "$engine" library-save legacy-a "$(jq -cn --arg s "$root/legacy-a" --arg r "$root/shared-legacy" '{collections:["Keep"],saves:$s,remote:$r}')"
XDG_STATE_HOME="$legacy" "$engine" library-meta | jq -e --arg r "$root/shared-legacy" '.[] | select(.id == "legacy-a") | .remote == $r and .collections == ["Keep"]' >/dev/null
if XDG_STATE_HOME="$legacy" "$engine" library-save legacy-b "$(jq -cn --arg s "$root/legacy-b" --arg r "$root/shared-legacy/inner" '{saves:$s,remote:$r}')" >"$root/out" 2>"$root/err"; then exit 1; fi
grep -q "overlaps another game" "$root/err"

conflict_game="$root/conflict-game"
conflict_saves="$root/conflict-saves"
conflict_backup="$root/conflict-backups"
mkdir -p "$conflict_game" "$conflict_saves" "$conflict_backup/Conflict"
make_exec "$conflict_game/Game.sh" '#!/bin/sh'
printf 'local-new' > "$conflict_saves/slot.sav"
printf 'old-backup' > "$conflict_backup/Conflict/slot.sav"
"$engine" add "$conflict_game/Game.sh" Conflict "" ""
conflict=$("$engine" list | jq -er --arg p "$conflict_game/Game.sh" '.[] | select(.path == $p) | .id')
"$engine" library-save "$conflict" "$(jq -cn --arg s "$conflict_saves" --arg r "$conflict_backup" '{saves:$s,remote:$r}')"
if "$engine" save-copy "$conflict" push >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && grep -q "Choose which to keep" "$root/err"
test "$(cat "$conflict_backup/Conflict/slot.sav")" = old-backup
"$engine" library-meta | jq -e --arg id "$conflict" '.[] | select(.id == $id) | (.backed_up | not) and .backed_at == 0' >/dev/null
"$engine" save-compare "$conflict" | jq -e '.local_changed > 0 and .backup_changed > 0' >/dev/null
ln -s /etc/hosts "$conflict_backup/Conflict/link"
printf 'local-two' > "$conflict_saves/slot.sav"
if "$engine" save-copy "$conflict" replace >"$root/out" 2>"$root/err"; then exit 1; fi
test "$(cat "$conflict_backup/Conflict/slot.sav")" = old-backup
rm "$conflict_backup/Conflict/link"
"$engine" save-copy "$conflict" replace
test "$(cat "$conflict_backup/Conflict/slot.sav")" = local-two
find "$XDG_STATE_HOME/nozarashi/save-backups" -name slot.sav -exec sh -c 'grep -q old-backup "$1"' sh {} \;
"$engine" library-meta | jq -e --arg id "$conflict" '.[] | select(.id == $id) | .backed_up and (.backed_at > 0)' >/dev/null

mkdir -p "$root/Games/Celeste" "$root/saves-celeste" "$root/doom-game" "$root/Documents/Doom"
make_exec "$root/Games/Celeste/Celeste.sh" '#!/bin/sh'
make_exec "$root/doom-game/Doom.sh" '#!/bin/sh'
printf 'ORIGINAL' > "$root/Games/Celeste/x"
printf 'celeste-save' > "$root/saves-celeste/slot"
printf 'doom-save' > "$root/Documents/Doom/slot"
printf 'doc' > "$root/Documents/Doom/x"
"$engine" add "$root/Games/Celeste/Celeste.sh" Celeste "" ""
"$engine" add "$root/doom-game/Doom.sh" Doom "" ""
celeste=$("$engine" list | jq -er --arg p "$root/Games/Celeste/Celeste.sh" '.[] | select(.path == $p) | .id')
doom=$("$engine" list | jq -er --arg p "$root/doom-game/Doom.sh" '.[] | select(.path == $p) | .id')
"$engine" library-save "$celeste" "$(jq -cn --arg s "$root/saves-celeste" --arg r "$root/Games" '{saves:$s,remote:$r}')"
"$engine" library-meta | jq -e --arg id "$celeste" --arg want "$root/Games/Celeste-2" '.[] | select(.id == $id) | .remote == $want' >/dev/null
"$engine" save-copy "$celeste" push
test "$(cat "$root/Games/Celeste/x")" = ORIGINAL
test "$(cat "$root/Games/Celeste-2/slot")" = celeste-save
if "$engine" library-save "$celeste" "$(jq -cn --arg s "$root/saves-celeste" --arg r "$root/Games/Celeste" '{saves:$s,remote:$r}')" >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && grep -q "Choose a separate folder" "$root/err"
"$engine" library-meta | jq -e --arg id "$celeste" --arg want "$root/Games/Celeste-2" '.[] | select(.id == $id) | .remote == $want' >/dev/null
"$engine" library-save "$doom" "$(jq -cn --arg s "$root/Documents/Doom" --arg r "$root/Documents" '{saves:$s,remote:$r}')"
"$engine" library-meta | jq -e --arg id "$doom" --arg want "$root/Documents/Doom-2" '.[] | select(.id == $id) | .remote == $want' >/dev/null
"$engine" save-copy "$doom" push
test "$(cat "$root/Documents/Doom/x")" = doc
test "$(cat "$root/Documents/Doom-2/slot")" = doom-save
if "$engine" library-save "$doom" "$(jq -cn --arg s "$root/Documents/Doom" --arg r "$root/Documents/Doom" '{saves:$s,remote:$r}')" >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && grep -q "Choose a separate folder" "$root/err"
"$engine" library-meta | jq -e --arg id "$doom" --arg want "$root/Documents/Doom-2" '.[] | select(.id == $id) | .remote == $want' >/dev/null
if "$engine" library-save "$doom" "$(jq -cn --arg s "$root/Documents/Doom" --arg r "$root/doom-game/inner" '{saves:$s,remote:$r}')" >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && grep -q "Choose a separate folder" "$root/err"
"$engine" library-meta | jq -e --arg id "$doom" --arg want "$root/Documents/Doom-2" '.[] | select(.id == $id) | .remote == $want' >/dev/null

mkdir -p "$root/idle-game" "$root/idle-saves" "$root/idle-backups"
make_exec "$root/idle-game/Idle.sh" '#!/bin/sh'
printf idle > "$root/idle-saves/slot"
"$engine" add "$root/idle-game/Idle.sh" Idle "" ""
idle=$("$engine" list | jq -er --arg p "$root/idle-game/Idle.sh" '.[] | select(.path == $p) | .id')
"$engine" library-save "$idle" "$(jq -cn --arg s "$root/idle-saves" --arg r "$root/idle-backups" '{saves:$s,remote:$r,auto:true}')"
"$engine" save-copy "$idle" push
idle_before=$("$engine" library-meta | jq -er --arg id "$idle" '.[] | select(.id == $id) | .backed_at')
sleep 2
"$engine" play "$idle" >/dev/null
idle_after=$("$engine" library-meta | jq -er --arg id "$idle" '.[] | select(.id == $id) | .backed_at')
test "$idle_after" -gt "$idle_before"
"$engine" list | jq -e --arg id "$idle" --argjson at "$idle_after" '.[] | select(.id == $id) | .last_played <= $at' >/dev/null
test -z "$("$engine" library-meta | jq -r --arg id "$idle" '.[] | select(.id == $id) | .note')"
mkdir -p "$HOME/Backups" "$root/gris-game" "$root/gris-saves" "$HOME/Games" "$root/ori-game" "$root/ori-saves"
make_exec "$HOME/loose.sh" '#!/bin/sh'
make_exec "$HOME/Games/loose2.sh" '#!/bin/sh'
make_exec "$root/gris-game/Gris.sh" '#!/bin/sh'
make_exec "$root/ori-game/Ori.sh" '#!/bin/sh'
printf g > "$root/gris-saves/slot"
printf o > "$root/ori-saves/slot"
"$engine" add "$HOME/loose.sh" Loose "" ""
"$engine" add "$HOME/Games/loose2.sh" Loose2 "" ""
"$engine" add "$root/gris-game/Gris.sh" Gris "" ""
"$engine" add "$root/ori-game/Ori.sh" Ori "" ""
gris=$("$engine" list | jq -er --arg p "$root/gris-game/Gris.sh" '.[] | select(.path == $p) | .id')
ori=$("$engine" list | jq -er --arg p "$root/ori-game/Ori.sh" '.[] | select(.path == $p) | .id')
"$engine" library-save "$gris" "$(jq -cn --arg s "$root/gris-saves" --arg r "$HOME/Backups" '{saves:$s,remote:$r}')"
"$engine" library-meta | jq -e --arg id "$gris" --arg want "$HOME/Backups/Gris" '.[] | select(.id == $id) | .remote == $want' >/dev/null
"$engine" save-copy "$gris" push
test "$(cat "$HOME/Backups/Gris/slot")" = g
"$engine" library-save "$ori" "$(jq -cn --arg s "$root/ori-saves" --arg r "$HOME/Games/Backups" '{saves:$s,remote:$r}')"
"$engine" library-meta | jq -e --arg id "$ori" --arg want "$HOME/Games/Backups/Ori" '.[] | select(.id == $id) | .remote == $want' >/dev/null
"$engine" save-copy "$ori" push
test "$(cat "$HOME/Games/Backups/Ori/slot")" = o

mkdir -p "$root/old-game/backup" "$root/old-saves"
make_exec "$root/old-game/Game.sh" '#!/bin/sh'
printf old > "$root/old-saves/slot"
"$engine" add "$root/old-game/Game.sh" OldSetup "" ""
oldgame=$("$engine" list | jq -er --arg p "$root/old-game/Game.sh" '.[] | select(.path == $p) | .id')
meta_file="$XDG_STATE_HOME/nozarashi/library-meta.json"
jq --arg id "$oldgame" --arg s "$root/old-saves" --arg r "$root/old-game/backup" '. + [{id:$id,saves:$s,remote:$r,auto:false}]' "$meta_file" > "$root/meta-new.json"
cat "$root/meta-new.json" > "$meta_file"
"$engine" library-save "$oldgame" "$(jq -cn --arg s "$root/old-saves" --arg r "$root/old-game/backup" --argjson c '["Fun"]' '{saves:$s,remote:$r,collections:$c}')"
"$engine" library-meta | jq -e --arg id "$oldgame" --arg r "$root/old-game/backup" '.[] | select(.id == $id) | .collections == ["Fun"] and .remote == $r' >/dev/null
"$engine" library-save "$oldgame" "$(jq -cn --arg s "$root/old-saves" --arg r "$root/old-game/backup" --argjson c '["Fun"]' '{saves:$s,remote:$r,auto:true,collections:$c}')"
"$engine" library-meta | jq -e --arg id "$oldgame" '.[] | select(.id == $id) | .collections == ["Fun"] and .auto' >/dev/null
"$engine" save-copy "$oldgame" push
test "$(cat "$root/old-game/backup/slot")" = old

mkdir -p "$root/inside-game" "$root/inside-saves" "$root/Inside/Backups/Inside"
make_exec "$root/inside-game/Inside.sh" '#!/bin/sh'
printf inside > "$root/inside-saves/slot"
"$engine" add "$root/inside-game/Inside.sh" Inside "" ""
inside=$("$engine" list | jq -er --arg p "$root/inside-game/Inside.sh" '.[] | select(.path == $p) | .id')
"$engine" library-save "$inside" "$(jq -cn --arg s "$root/inside-saves" --arg r "$root/Inside/Backups" '{saves:$s,remote:$r}')"
"$engine" library-meta | jq -e --arg id "$inside" --arg want "$root/Inside/Backups/Inside" '.[] | select(.id == $id) | .remote == $want' >/dev/null
"$engine" save-copy "$inside" push
make_exec "$root/Inside/later.sh" '#!/bin/sh'
"$engine" add "$root/Inside/later.sh" Later "" ""
"$engine" library-save "$inside" "$(jq -cn --arg s "$root/inside-saves" --arg r "$root/Inside/Backups/Inside" --argjson c '["New"]' '{saves:$s,remote:$r,auto:true,collections:$c}')"
"$engine" library-meta | jq -e --arg id "$inside" '.[] | select(.id == $id) | .collections == ["New"] and .auto' >/dev/null

mkdir -p "$root/shared-old" "$root/shared-one" "$root/shared-two" "$root/shared-game-one" "$root/shared-game-two"
printf one > "$root/shared-one/one"
printf two > "$root/shared-two/two"
make_exec "$root/shared-game-one/Game.sh" '#!/bin/sh'
make_exec "$root/shared-game-two/Game.sh" '#!/bin/sh'
"$engine" add "$root/shared-game-one/Game.sh" SharedOne "" ""
"$engine" add "$root/shared-game-two/Game.sh" SharedTwo "" ""
shared_one=$("$engine" list | jq -er --arg p "$root/shared-game-one/Game.sh" '.[] | select(.path == $p) | .id')
shared_two=$("$engine" list | jq -er --arg p "$root/shared-game-two/Game.sh" '.[] | select(.path == $p) | .id')
meta_file="$XDG_STATE_HOME/nozarashi/library-meta.json"
jq --arg a "$shared_one" --arg b "$shared_two" --arg sa "$root/shared-one" --arg sb "$root/shared-two" --arg r "$root/shared-old" '. + [{id:$a,saves:$sa,remote:$r,auto:false},{id:$b,saves:$sb,remote:$r,auto:false}]' "$meta_file" > "$root/meta-new.json"
cat "$root/meta-new.json" > "$meta_file"
"$engine" save-copy "$shared_one" push
"$engine" save-copy "$shared_two" push
"$engine" save-copy "$shared_one" push
"$engine" save-copy "$shared_two" push
test "$(cat "$root/shared-old/one")" = one && test "$(cat "$root/shared-old/two")" = two

mkdir -p "$root/share-one-saves" "$root/share-two-saves" "$root/share-old" "$root/share-game-one" "$root/share-game-two"
printf ONE > "$root/share-one-saves/save.dat"
printf TWO-OLD > "$root/share-two-saves/save.dat"
make_exec "$root/share-game-one/Game.sh" '#!/bin/sh'
make_exec "$root/share-game-two/Game.sh" '#!/bin/sh'
"$engine" add "$root/share-game-one/Game.sh" ShareOne "" ""
"$engine" add "$root/share-game-two/Game.sh" ShareTwo "" ""
share_one=$("$engine" list | jq -er --arg p "$root/share-game-one/Game.sh" '.[] | select(.path == $p) | .id')
share_two=$("$engine" list | jq -er --arg p "$root/share-game-two/Game.sh" '.[] | select(.path == $p) | .id')
jq --arg a "$share_one" --arg b "$share_two" --arg sa "$root/share-one-saves" --arg sb "$root/share-two-saves" --arg r "$root/share-old" '. + [{id:$a,saves:$sa,remote:$r,auto:false},{id:$b,saves:$sb,remote:$r,auto:false}]' "$meta_file" > "$root/meta-new.json"
cat "$root/meta-new.json" > "$meta_file"
"$engine" save-copy "$share_two" push
if "$engine" save-copy "$share_one" push >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && grep -q "Choose which to keep" "$root/err"
test "$(cat "$root/share-old/save.dat")" = TWO-OLD
"$engine" save-copy "$share_one" replace
test "$(cat "$root/share-old/save.dat")" = ONE
printf TWO-NEW > "$root/share-two-saves/save.dat"
if "$engine" save-copy "$share_two" push >"$root/out" 2>"$root/err"; then exit 1; fi
test ! -s "$root/out" && grep -q "Choose which to keep" "$root/err"
test "$(cat "$root/share-old/save.dat")" = ONE

mkdir -p "$root/share-three-saves" "$root/share-four-saves" "$root/share-sync" "$root/share-three-game" "$root/share-four-game"
printf '3\n' > "$root/share-three-saves/three"
printf 'base\n' > "$root/share-four-saves/four"
make_exec "$root/share-three-game/Three.sh" '#!/bin/sh'
make_exec "$root/share-four-game/Four.sh" '#!/bin/sh'
printf '%s\n' "echo played-here >> \"$root/share-four-saves/four\"" >> "$root/share-four-game/Four.sh"
"$engine" add "$root/share-three-game/Three.sh" ShareThree "" ""
"$engine" add "$root/share-four-game/Four.sh" ShareFour "" ""
share_three=$("$engine" list | jq -er --arg p "$root/share-three-game/Three.sh" '.[] | select(.path == $p) | .id')
share_four=$("$engine" list | jq -er --arg p "$root/share-four-game/Four.sh" '.[] | select(.path == $p) | .id')
jq --arg a "$share_three" --arg b "$share_four" --arg sa "$root/share-three-saves" --arg sb "$root/share-four-saves" --arg r "$root/share-sync" '. + [{id:$a,saves:$sa,remote:$r,auto:false},{id:$b,saves:$sb,remote:$r,auto:true}]' "$meta_file" > "$root/meta-new.json"
cat "$root/meta-new.json" > "$meta_file"
"$engine" play "$share_four" >/dev/null
test "$(tr '\n' ' ' < "$root/share-sync/four")" = "base played-here "
printf 'base\nplayed-here\nOTHER-COMPUTER\n' > "$root/share-sync/four"
"$engine" save-copy "$share_three" push
"$engine" play "$share_four" >/dev/null
tr '\n' ' ' < "$root/share-sync/four" | grep -q OTHER-COMPUTER
tr '\n' ' ' < "$root/share-four-saves/four" | grep -q OTHER-COMPUTER

mkdir -p "$HOME/Downloads" "$root/download-saves"
make_exec "$HOME/Downloads/loose.sh" '#!/bin/sh\ntrue'
cp "$HOME/Downloads/loose.sh" "$root/loose-original"
printf SAVE > "$root/download-saves/loose.sh"
"$engine" add "$HOME/Downloads/loose.sh" Downloads "" ""
downloads=$("$engine" list | jq -er --arg p "$HOME/Downloads/loose.sh" '.[] | select(.path == $p) | .id')
"$engine" library-save "$downloads" "$(jq -cn --arg s "$root/download-saves" --arg r "$HOME/Downloads" '{saves:$s,remote:$r}')"
"$engine" library-meta | jq -e --arg id "$downloads" --arg want "$HOME/Downloads" '.[] | select(.id == $id) | .remote == $want' >/dev/null
if "$engine" save-copy "$downloads" replace >"$root/out" 2>"$root/err"; then exit 1; fi
grep -q "overwrite a game's files" "$root/err"
cmp "$root/loose-original" "$HOME/Downloads/loose.sh"
echo 'Library metadata, save copies, backups and syncing, shortcuts, artwork cache and source detection passed.'
