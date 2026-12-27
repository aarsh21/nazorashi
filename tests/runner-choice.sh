#!/bin/sh
set -eu
engine=$(realpath "${ENGINE:-build/nozarashi-engine}")
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export HOME="$root/home" XDG_DATA_HOME="$root/data" XDG_STATE_HOME="$root/state" XDG_CONFIG_HOME="$root/config"
wine="$XDG_DATA_HOME/lutris/runners/wine/Custom Wine/bin/wine"
proton="$HOME/.local/share/Steam/compatibilitytools.d/GE-Test"
prefix="$root/Prefix"
mkdir -p "$HOME" "$root/tools" "$(dirname "$wine")" "$proton/files/bin" "$root/Games/Example" "$root/Setup"
touch "$root/Setup/setup.exe" "$root/Games/Example/Game.exe"
cat > "$wine" <<'RUN'
#!/bin/sh
if [ "${1-}" = wineboot ]; then : > "$WINEPREFIX/system.reg"; exit 0; fi
printf '%s\n' "$WINEPREFIX" "$@" > "$HOME/wine-run"
echo tested
echo diagnostic >&2
RUN
cat > "$root/tools/winetricks" <<'RUN'
#!/bin/sh
printf '%s\n' "$WINE" "$WINEPREFIX" "$@" > "$HOME/deps"
RUN
chmod +x "$wine" "$root/tools/winetricks"
cp "$wine" "$proton/proton"
cp "$wine" "$proton/files/bin/wine"
run() {
    PATH="$root/tools" "$engine" "$@"
}
refuse() {
    if run "$@" >"$root/error" 2>&1; then exit 1; fi
    grep -q 'Steam manages' "$root/error"
}
run doctor | jq -e --arg wine "$wine" '.wine == "" and (.umu|not) and any(.runners[]; .path == $wine) and all(.runners[]; .kind == "wine")' >/dev/null
run install "$root/Setup/setup.exe" "$prefix" '{"directx":true}'
test "$(head -1 "$HOME/deps")" = "$wine"
test "$(tail -1 "$HOME/wine-run")" = "$root/Setup/setup.exe"
log=$(run doctor | jq -er '.installer_log')
grep -qx tested "$log"
grep -qx diagnostic "$log"
run add "$root/Games/Example/Game.exe" Example "$prefix" ''
id=$(run list | jq -er '.[0].id')
run play "$id"
test "$(tail -1 "$HOME/wine-run")" = "$root/Games/Example/Game.exe"
cfg=$(run runtime-list "$id" | jq -c --arg runner "$wine" '.config | .runner = $runner')
run runtime-save "$id" "$cfg"
run play "$id"
test "$(tail -1 "$HOME/wine-run")" = "$root/Games/Example/Game.exe"
run runtime-setup "$id" dxvk
test "$(head -1 "$HOME/deps")" = "$wine"
cat > "$root/tools/umu-run" <<'RUN'
#!/bin/sh
printf '%s\n' "$PROTONPATH" "$WINEPREFIX" "$@" > "$HOME/umu-run"
RUN
chmod +x "$root/tools/umu-run"
run doctor | jq -e '.umu and any(.runners[]; .kind=="proton")' >/dev/null
run install "$root/Setup/setup.exe" "$prefix" "$(jq -nc --arg runner "$proton/proton" '{runner:$runner,vcredist:true}')"
test "$(head -1 "$HOME/umu-run")" = "$proton"
test "$(head -1 "$HOME/deps")" = "$proton/files/bin/wine"
steam="$HOME/Steam/steamapps/compatdata/504230/pfx"
mkdir -p "$steam"
run edit "$id" "$root/Games/Example/Game.exe" Example "$steam" ''
rm "$HOME/wine-run" "$HOME/deps"
refuse play "$id"
refuse runtime-setup "$id" dxvk
refuse install "$root/Setup/setup.exe" "$steam"
ln -s "$steam" "$root/linked"
refuse install "$root/Setup/setup.exe" "$root/linked/new"
test ! -e "$HOME/wine-run" && test ! -e "$HOME/deps" && test ! -e "$steam/new"
echo 'Wine-GE and Proton selection, component tools, installer diagnostics and Steam prefix protection passed.'
rm -f "$HOME/wine-run"
cat >"$root/tools/winetricks" <<'RUN'
#!/bin/sh
echo "$$" > "$HOME/preparing"
/bin/sleep 20
RUN
run install "$root/Setup/setup.exe" "$prefix" '{"directx":true}' &
setup=$!
timeout 6 sh -c 'until test -s "$HOME/preparing"; do sleep .05; done'
run stop installer
code=0
wait "$setup" || code=$?
test "$code" = 3
test ! -e "$HOME/wine-run"
echo 'Stopping while Winetricks prepares the prefix skips setup.'

cat > "$root/tools/winetricks" <<'RUN'
#!/bin/sh
exit 0
RUN
cp "$wine" "$root/tools/wine"
newer="$HOME/.local/share/Steam/compatibilitytools.d/GE-Proton10-25"
mkdir -p "$newer" "$(dirname "$newer")/GE-Proton9-27"
cp "$proton/proton" "$newer/proton"
cp "$proton/proton" "$newer/../GE-Proton9-27/proton"
run edit "$id" "$root/Games/Example/Game.exe" Example "$root/New" ''
rm "$XDG_DATA_HOME/nozarashi/runtime/$id.json"
used() {
    rm -f "$HOME/umu-run" "$HOME/wine-run"
    run play "$id"
    if test -e "$HOME/umu-run"; then head -1 "$HOME/umu-run"; else echo wine; fi
}
set_default() { jq -nc --arg runner "$1" '{runner:$runner}' > "$XDG_DATA_HOME/nozarashi/settings.json"; }
test "$(used)" = "$newer"
set_default "$proton/proton"
test "$(used)" = "$proton"
set_default /missing/wine
test "$(used)" = "$newer"
set_default "$wine"
test "$(used)" = wine
test -e "$root/New/system.reg"
set_default ''
test "$(used)" = wine
set_default "$proton/proton"
test "$(used)" = wine
touch "$root/New/tracked_files"
test "$(used)" = "$proton"
rm "$root/New/tracked_files"
cfg=$(run runtime-list "$id" | jq -c --arg runner "$newer/proton" '.config | .runner = $runner')
run runtime-save "$id" "$cfg"
test "$(used)" = "$newer"
mkdir -p "$HOME/.local/bin"
mv "$root/tools/umu-run" "$HOME/.local/bin/umu-run"
run doctor | jq -e '.umu' >/dev/null
test "$(run runner-install umu)" = "$HOME/.local/bin/umu-run"
test "$(used)" = "$newer"
rm "$HOME/.local/bin/umu-run"
if run play "$id" 2>"$root/error"; then exit 1; fi
grep -q 'umu-launcher' "$root/error"
cmp "$root/error" "$(run runtime-list "$id" | jq -er .log)"
rm "$XDG_DATA_HOME/nozarashi/runtime/$id.json" "$root/New/system.reg"
set_default ''
test "$(used)" = wine
echo 'Default runner order and prefixes made by plain Wine passed.'

printf '%s\n' '#!/bin/sh' ': > "$HOME/hud"' 'exec "$@"' > "$root/tools/mangohud"
chmod +x "$root/tools/mangohud"
echo '{"mangohud":true,"gamemode":true}' > "$XDG_DATA_HOME/nozarashi/settings.json"
run play "$id"
test -e "$HOME/hud"
rm "$HOME/hud"
run runtime-save "$id" "$(run runtime-list "$id" | jq -c '.config | .mangohud = false')"
run play "$id"
test ! -e "$HOME/hud"
echo 'Shared performance settings apply until a game has its own, and only when installed.'
