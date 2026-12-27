#!/bin/sh
set -eu
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export HOME="$work/home"
export XDG_DATA_HOME="$work/data"
export XDG_CONFIG_HOME="$work/config"
export XDG_CACHE_HOME="$work/cache"
mkdir -p "$HOME" "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
engine=${ENGINE:-"$PWD/build/nozarashi-engine"}
scan_root="$work/Scan Root"
mkdir -p "$scan_root/nested"
printf 's' > "$scan_root/setup.exe"
printf 's' > "$scan_root/Setup_Game.EXE"
printf 's' > "$scan_root/setup-redux.exe"
printf 's' > "$scan_root/nested/setup_part2.exe"
printf 's' > "$scan_root/setup_directx.exe"
printf 's' > "$scan_root/setup_vcredist_x64.exe"
printf 's' > "$scan_root/setup_uninstall.exe"
printf 's' > "$scan_root/setup_.exe"
printf 's' > "$scan_root/Game.exe"
"$engine" scan "$scan_root" | jq -e --arg a "$scan_root/setup.exe" --arg b "$scan_root/Setup_Game.EXE" --arg c "$scan_root/setup-redux.exe" --arg d "$scan_root/nested/setup_part2.exe" 'length == 4 and index($a) != null and index($b) != null and index($c) != null and index($d) != null' >/dev/null
pack="$HOME/Test Game [FitGirl Repack]"
mkdir -p "$pack" "$pack/folder.bin"
printf 'setup' > "$pack/setup.exe"
printf '1234567890' > "$pack/fg-01.bin"
printf '12345' > "$pack/fg-02.BIN"
printf '123' > "$pack/fg-selective-english.bin"
printf '123456789012345' > "$HOME/outside.bin"
ln -s "$HOME/outside.bin" "$pack/link.bin"
"$engine" inspect "$pack/setup.exe" | jq -e '.title == "Test Game" and .bytes == 23 and .bins == 3 and .incomplete == false' >/dev/null
printf '123456' > "$pack/fg-03.bin.part"
"$engine" inspect "$pack/setup.exe" | jq -e '.title == "Test Game" and .bytes == 23 and .bins == 3 and .incomplete == true' >/dev/null
mv "$pack/fg-03.bin.part" "$pack/fg-03.bin.!qB"
"$engine" inspect "$pack/setup.exe" | jq -e '.bytes == 23 and .bins == 3 and .incomplete == true' >/dev/null
rm "$pack/fg-03.bin.!qB"
for marker in aria2 crdownload partial '!ut'; do
    flag="$pack/fg-02.BIN.$marker"
    touch "$flag"
    "$engine" inspect "$pack/setup.exe" | jq -e '.incomplete and .bins == 3' >/dev/null
    rm "$flag"
done
touch "$pack/fg-03.bin"
"$engine" inspect "$pack/setup.exe" | jq -e '.incomplete and .bins == 4' >/dev/null
gap="$HOME/Gap Game [fitgirl repack]"
mkdir -p "$gap"
printf 's' > "$gap/Setup.EXE"
printf '1' > "$gap/fg-01.bin"
printf '1' > "$gap/fg-03.bin"
"$engine" inspect "$gap/Setup.EXE" | jq -e '.title == "Gap Game" and .bytes == 3 and .bins == 2 and .incomplete == true' >/dev/null
optional="$HOME/Optional Game [FitGirl Repack]"
mkdir -p "$optional"
printf 's' > "$optional/setup.exe"
printf '1' > "$optional/fg-01.bin"
printf '1' > "$optional/fg-selective-russian.bin"
"$engine" inspect "$optional/setup.exe" | jq -e '.title == "Optional Game" and .bytes == 3 and .bins == 2 and .incomplete == false' >/dev/null
if "$engine" inspect "$HOME/missing.exe" > "$work/out" 2> "$work/err"; then
    exit 1
fi
test ! -s "$work/out"
test -s "$work/err"
if "$engine" inspect > "$work/out" 2> "$work/err"; then
    exit 1
fi
test ! -s "$work/out"
gog="$HOME/GOG"
mkdir -p "$gog"
printf 'exe' > "$gog/setup_tide_pool_1.2_(64bit)_(7).exe"
part="$gog/setup_tide_pool_1.2_(64bit)_(7)"
printf 'one' > "$part-1.bin"
printf 'three' > "$part-3.bin"
"$engine" inspect "$part.exe" | jq -e '.title == "Tide Pool" and .kind == "windows" and .bytes == 11 and .bins == 2 and .incomplete and .missing == "setup_tide_pool_1.2_(64bit)_(7)-2.bin" and (.short | not)' >/dev/null
printf 'two' > "$part-2.bin"
"$engine" inspect "$part.exe" | jq -e '.missing == "" and (.incomplete | not)' >/dev/null
printf 'idska32\032\377\0\0\0' > "$part-2.bin"
"$engine" inspect "$part.exe" | jq -e '(.missing | endswith("-2.bin")) and .short' >/dev/null
sh "$(dirname "$0")/linux-setup.sh" "$gog/tide_pool_1_2.sh" 'Tide Pool (GOG.com)' </dev/null
"$engine" scan "$gog" | jq -e --arg a "$gog/tide_pool_1_2.sh" --arg b "$part.exe" 'sort == ([$a, $b] | sort)' >/dev/null
"$engine" inspect "$gog/tide_pool_1_2.sh" '' | jq -e --arg d "$HOME/Games/Tide Pool" '.title == "Tide Pool" and .kind == "linux" and .store == "GOG" and .quiet and .exact and .need > 200000 and .folder == $d and .free > 0 and .trouble == "" and .blocked == "" and .missing == ""' >/dev/null
"$engine" inspect "$gog/tide_pool_1_2.sh" 'Games' | jq -e '.trouble != ""' >/dev/null
"$engine" inspect "$gog/tide_pool_1_2.sh" "$gog" | jq -e --arg d "$gog/Tide Pool" '.folder == $d and .trouble == "" and (.occupied | not)' >/dev/null
mkdir -p "$gog/Tide Pool"
printf 'old' > "$gog/Tide Pool/old.dat"
"$engine" inspect "$gog/tide_pool_1_2.sh" "$gog" | jq -e --arg d "$gog/Tide Pool 2" '.folder == $d and .trouble == "" and (.occupied | not)' >/dev/null
mkdir -p "$HOME/Named/Tide Pool"
"$engine" inspect "$gog/tide_pool_1_2.sh" "$HOME/Named/Tide Pool" | jq -e --arg d "$HOME/Named/Tide Pool" '.folder == $d and .trouble == "" and (.occupied | not)' >/dev/null
"$engine" inspect "$gog/tide_pool_1_2.sh" "$gog/Tide Pool 2" | jq -e --arg d "$gog/Tide Pool 2" '.folder == $d' >/dev/null
rm -rf "$gog/Tide Pool"
head -c 900 "$gog/tide_pool_1_2.sh" > "$gog/cut.sh"
"$engine" inspect "$gog/cut.sh" | jq -e '.short and .missing == "cut.sh"' >/dev/null
printf '#!/bin/sh\nrm -rf /\n' > "$gog/plain.sh"
if "$engine" inspect "$gog/plain.sh" >"$work/out" 2>"$work/err"; then exit 1; fi
grep -q "isn't a game installer" "$work/err"
mkdir "$work/bare"
ln -s "$(command -v df)" "$work/bare/df"
PATH="$work/bare" "$engine" inspect "$part.exe" '' | jq -e '.blocked | contains("Wine is not installed")' >/dev/null
prefix="$work/prefix"
drive="$prefix/drive_c"
game_dir="$drive/Program Files/Game"
other_dir="$drive/Games/Other"
mkdir -p "$game_dir/_CommonRedist" "$other_dir" "$drive/windows/System32" "$drive/ProgramData"
for folder in "Windows NT/Accessories" "Internet Explorer" "Windows Media Player"; do
    mkdir -p "$drive/Program Files/$folder"
    touch "$drive/Program Files/$folder/utility.exe"
done
big="$game_dir/Big.EXE"
medium="$other_dir/Medium.exe"
small="$game_dir/Small.exe"
printf '123456789012345678901234567890' > "$big"
printf '12345678901234567890' > "$medium"
printf '1234567890' > "$small"
printf '12345678901234567890123456789012345678901234567890' > "$drive/windows/System32/system.exe"
printf '1234567890123456789012345678901234567890' > "$drive/ProgramData/data.exe"
printf '1234567890123456789012345678901234567890' > "$game_dir/setup.exe"
printf '1234567890123456789012345678901234567890' > "$game_dir/unins000.exe"
printf '1234567890123456789012345678901234567890' > "$game_dir/vcredist_x64.exe"
printf '1234567890123456789012345678901234567890' > "$game_dir/dxsetup.exe"
printf '1234567890123456789012345678901234567890' > "$game_dir/_CommonRedist/helper.exe"
ln -s "$drive" "$game_dir/loop"
"$engine" candidates "$prefix" | jq -e --arg big "$big" --arg medium "$medium" --arg small "$small" '. == [$big, $medium, $small]' >/dev/null
test "$("$engine" candidates "$work/missing prefix")" = '[]'
mkdir -p "$work/empty prefix"
test "$("$engine" candidates "$work/empty prefix")" = '[]'
test "$("$engine" candidates '')" = '[]'
default_drive="$XDG_DATA_HOME/nozarashi/wineprefix/drive_c"
default_game="$default_drive/Games/Default"
mkdir -p "$default_game"
default_exe="$default_game/Default.exe"
printf '1234' > "$default_exe"
"$engine" candidates '' | jq -e --arg exe "$default_exe" '. == [$exe]' >/dev/null
noauto_prefix="$work/noauto"
noauto_exe="$noauto_prefix/drive_c/Game/Run.exe"
mkdir -p "$noauto_prefix/drive_c/Game"
marker="$work/ran"
cat > "$noauto_exe" <<SH2
#!/bin/sh
touch "$marker"
SH2
chmod +x "$noauto_exe"
"$engine" candidates "$noauto_prefix" | jq -e --arg exe "$noauto_exe" '. == [$exe]' >/dev/null
test ! -e "$marker"
echo 'Installer scan, inspection and installed executable candidates passed.'
