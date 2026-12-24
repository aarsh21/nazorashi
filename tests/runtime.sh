#!/bin/sh
set -eu
engine="${ENGINE:-$PWD/build/nazorashi-engine}"
root=$(mktemp -d)
cleanup() {
    rm -rf -- "$root"
}
trap cleanup EXIT
export HOME="$root/home"
export XDG_DATA_HOME="$root/data"
export XDG_CONFIG_HOME="$root/config"
export XDG_CACHE_HOME="$root/cache"
unset DRI_PRIME || true
mkdir -p "$HOME" "$root/bin" "$root/Games" "$root/Prefix One"
export PATH="$root/bin:/usr/bin:/bin"
cat > "$root/bin/wine" <<'SH'
#!/bin/sh
if test "${1-}" = "--version"; then echo "wine-test"; exit 0; fi
printf '%s|%s|%s\n' "${WINEPREFIX-}" "$PWD" "$*" > "$HOME/wine-call"
SH
cat > "$root/bin/winetricks" <<'SH'
#!/bin/sh
printf '%s|%s|%s\n' "${WINEPREFIX-}" "$PWD" "$*" >> "$HOME/winetricks-calls"
if test -f "$HOME/winetricks-fail"; then exit 3; fi
exit 0
SH
cat > "$root/bin/umu-run" <<'SH'
#!/bin/sh
printf '%s|%s|%s|%s\n' "${PROTONPATH-}" "${WINEPREFIX-}" "$PWD" "$*" > "$HOME/umu-call"
SH
for tool in gamemoderun mangohud gamescope taskset retroarch; do
    printf '%s\n' '#!/bin/sh' 'exit 0' > "$root/bin/$tool"
done
chmod +x "$root/bin/"*
lutris="$HOME/.local/share/lutris/runners/wine/Wine-GE 8/bin/wine"
proton="$HOME/.local/share/Steam/compatibilitytools.d/GE-Proton10/proton"
mkdir -p "$(dirname "$lutris")" "$(dirname "$proton")/files/bin"
cp "$root/bin/wine" "$(dirname "$proton")/files/bin/wine"
cp "$root/bin/wine" "$lutris"
cp "$root/bin/wine" "$proton"
chmod +x "$lutris" "$proton"
win="$root/Games/Game.exe"
rom="$root/Games/game.nes"
printf 'exe' > "$win"
printf '%s\n' '#!/bin/sh' 'exit 0' > "$rom"
chmod +x "$rom"
prefix="$root/Prefix One"
"$engine" add "$win" "Windows Game" "$prefix" ""
id=$("$engine" list | jq -er --arg path "$win" '.[] | select(.path == $path) | .id')
"$engine" add "$rom" "ROM Game" "" ""
rom_id=$("$engine" list | jq -er --arg path "$rom" '.[] | select(.path == $path) | .id')
"$engine" runtime-list "$id" > "$root/list.json"
jq -e '
    .config.runner == "" and .config.gpu == "" and .config.cores == 0 and
    (.config.dxvk == false) and (.config.vkd3d == false) and
    (.config.esync == false) and (.config.fsync == false) and
    (.config.gamemode == false) and (.config.mangohud == false) and
    (.config.gamescope == false) and
    (.log | type == "string") and (.log | endswith(".log"))
' "$root/list.json" >/dev/null
jq -e --arg wine "$root/bin/wine" --arg lutris "$lutris" --arg proton "$proton" --arg retroarch "$root/bin/retroarch" '
    (.runners | any(.path == $wine and .kind == "wine")) and
    (.runners | any(.path == $lutris and .kind == "wine")) and
    (.runners | any(.path == $proton and .kind == "proton")) and
    (.runners | any(.path == $retroarch and .kind == "native")) and
    (.tools | index("wine") != null) and (.tools | index("winetricks") != null) and
    (.tools | index("umu-run") != null) and (.tools | index("gamemoderun") != null) and
    (.tools | index("mangohud") != null) and (.tools | index("gamescope") != null) and
    (.tools | index("taskset") != null)
' "$root/list.json" >/dev/null
DRI_PRIME=1 "$engine" runtime-list "$id" | jq -e '.config.gpu == "1"' >/dev/null
config="$XDG_DATA_HOME/nazorashi/runtime/$id.json"
config_dir="$XDG_DATA_HOME/nazorashi/runtime"
saved=$(jq -nc --arg runner "$lutris" '{
    runner: $runner, dxvk: true, vkd3d: true, esync: true, fsync: true,
    gamemode: true, mangohud: true, gamescope: true,
    gpu: "pci-0000_03_00_0", cores: 4
}')
out=$("$engine" runtime-save "$id" "$saved")
test -z "$out"
test "$(stat -c %a "$config")" = 600
test "$(stat -c %a "$config_dir")" = 700
test "$(find "$config_dir" -maxdepth 1 -type f | wc -l)" = 1
"$engine" runtime-list "$id" | jq -e --argjson cfg "$saved" '.config == $cfg' >/dev/null
cp "$config" "$root/original"
reject_save() {
    if "$engine" runtime-save "$id" "$1" 2>"$root/error"; then
        echo "Accepted invalid runner settings: $1" >&2
        exit 1
    fi
    test -s "$root/error"
    cmp "$root/original" "$config"
}
reject_save '{'
reject_save '[]'
reject_save '{}'
reject_save "$(printf '%s' "$saved" | jq -c '. + {extra:true}')"
reject_save "$(printf '%s' "$saved" | jq -c '.dxvk = "yes"')"
reject_save "$(printf '%s' "$saved" | jq -c '.gpu = "a;b"')"
reject_save "$(printf '%s' "$saved" | jq -c '.cores = 999999')"
reject_save "$(printf '%s' "$saved" | jq -c '.runner = "/no/such/wine"')"
reject_save "$(printf '%s' "$saved" | jq -c '.runner = "../wine"')"
reject_save "$(printf '%s' "$saved" | jq -c 'del(.cores)')"
custom="$root/Custom Wine"
printf '%s\n' '#!/bin/sh' 'exit 0' > "$custom"
chmod +x "$custom"
"$engine" runtime-save "$id" "$(printf '%s' "$saved" | jq -c --arg runner "$custom" '.runner = $runner')"
"$engine" runtime-list "$id" | jq -e --arg runner "$custom" '.config.runner == $runner' >/dev/null
empty_cfg=$(printf '%s' "$saved" | jq -c '.runner = "" | .gpu = ""')
"$engine" runtime-save "$id" "$empty_cfg"
DRI_PRIME=0 "$engine" runtime-list "$id" | jq -e '.config.gpu == "0"' >/dev/null
calls="$HOME/winetricks-calls"
test ! -e "$calls"
if "$engine" runtime-setup "$id" steam 2>"$root/error"; then
    echo "Accepted an unsupported winetricks verb." >&2
    exit 1
fi
grep -q 'Unknown setup component' "$root/error"
test ! -e "$calls"
for verb in dxvk vkd3d vcrun2022 d3dx9 corefonts dotnet48; do
    out=$("$engine" runtime-setup "$id" "$verb")
    test -z "$out"
    tail -n 1 "$calls" | grep -qxF "$prefix|$prefix|-q $verb"
done
test "$(wc -l < "$calls")" = 6
touch "$HOME/winetricks-fail"
if "$engine" runtime-setup "$id" dotnet48 2>"$root/error"; then
    echo "Accepted a failed winetricks run." >&2
    exit 1
fi
grep -q 'exited with code 3' "$root/error"
rm "$HOME/winetricks-fail"
mkdir "$root/emptybin"
if PATH="$root/emptybin" "$engine" runtime-setup "$id" dxvk 2>"$root/error"; then
    echo "Ran setup without winetricks." >&2
    exit 1
fi
grep -q 'winetricks is not installed' "$root/error"
if "$engine" runtime-setup "$rom_id" dxvk 2>"$root/error"; then
    echo "Ran setup for a game without a Wine prefix." >&2
    exit 1
fi
grep -q 'does not use a Wine prefix' "$root/error"
before=$(wc -l < "$calls")
"$engine" runtime-list "$id" >/dev/null
"$engine" runtime-save "$id" "$empty_cfg"
test "$(wc -l < "$calls")" = "$before"
refuse_rom() {
    "$engine" edit "$rom_id" "$1" ROM '' ''
    if "$engine" play "$rom_id" 2>"$root/error"; then exit 1; fi
    grep -q "needs an emulator for $2" "$root/error"
}
rom_runs() {
    "$engine" edit "$rom_id" "$1" ROM '' ''
    rm -f "$HOME/emulator"
    "$engine" play "$rom_id"
    test "$(cat "$HOME/emulator")" = "$2 $1"
}
refuse_rom "$rom" NES
for tool in mgba-qt dolphin-emu pcsx2-qt PPSSPPSDL; do
    printf '%s\n' '#!/bin/sh' 'echo "$(basename "$0") $*" > "$HOME/emulator"' > "$root/bin/$tool"
    chmod +x "$root/bin/$tool"
done
printf rom > "$root/Games/pocket.GBA"
rom_runs "$root/Games/pocket.GBA" mgba-qt
disc() {
    truncate -s 40000 "$root/Games/$1.iso"
    printf "$3" | dd of="$root/Games/$1.iso" bs=1 seek="$2" conv=notrunc 2>/dev/null
}
disc cube 28 '\302\063\237\075'
rom_runs "$root/Games/cube.iso" dolphin-emu
disc wii 24 '\135\034\236\243'
rom_runs "$root/Games/wii.iso" dolphin-emu
disc two 32769 'CD001\001\000PLAYSTATION'
rom_runs "$root/Games/two.iso" pcsx2-qt
disc portable 32769 'CD001\001\000PSP GAME'
rom_runs "$root/Games/portable.iso" PPSSPPSDL
disc other 32769 'CD001\001\000LINUX'
refuse_rom "$root/Games/other.iso" 'the console'
rm "$root/bin/mgba-qt"
refuse_rom "$root/Games/pocket.GBA" 'Game Boy'
echo 'ROMs start in the emulator that fits, or name the kind they need.'
echo 'Runtime discovery, atomic configuration, winetricks allowlist and runner commands passed.'
