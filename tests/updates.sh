#!/bin/sh
set -eu
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
source_engine=$(realpath "${NAZORASHI_ENGINE:-build/nazorashi-engine}")
version=$("$source_engine" update-version)
(cd tests/update-fixture && "${BLOOD:-blood}" build -o "$root/fixture")
unset NAZORASHI_OFFLINE
export HOME="$root/Home folder" XDG_DATA_HOME="$root/data" XDG_STATE_HOME="$root/state" PATH="$root/mock:$PATH"
lib="$HOME/.local/lib/nazorashi"
bin="$HOME/.local/bin"
engine="$bin/nazorashi-engine"
data="$XDG_DATA_HOME/nazorashi"
asset=nazorashi-linux-x86_64
release="$root/$asset/build"
mkdir -p "$lib" "$bin" "$root/mock" "$release/fonts"
for name in nazorashi nazorashi-engine nazorashi-catalog nazorashi-transfer; do
    ln -s "../lib/nazorashi/$name" "$bin/$name"
    cp /usr/bin/true "$lib/$name"
    cp /usr/bin/true "$release/$name"
done
cp "$source_engine" "$lib/nazorashi-engine"
cp "$root/fixture" "$release/nazorashi-engine"
cp build/nazorashi "$release/nazorashi"
cp build/libwgpu_native.so "$release/"
mkdir -p "$release/fonts/more"
printf future >"$release/fonts/more/extra.bin"
tar -czf "$root/archive" -C "$root" "$asset/build/nazorashi" "$asset/build/nazorashi-engine" "$asset/build/nazorashi-catalog" "$asset/build/nazorashi-transfer" "$asset/build/fonts" "$asset/build/libwgpu_native.so"
digest=$(sha256sum "$root/archive" | cut -d ' ' -f 1)
bytes=$(stat -c %s "$root/archive")
jq -n --arg digest "sha256:$digest" --argjson bytes "$bytes" '{
  tag_name:"v9.8.7",draft:false,prerelease:false,body:"A new feature",
  assets:[{name:"nazorashi-linux-x86_64.tar.gz",state:"uploaded",size:$bytes,digest:$digest,
  browser_download_url:"https://github.com/aarsh21/nazorashi/releases/download/v9.8.7/nazorashi-linux-x86_64.tar.gz"}]}' >"$root/feed"
cat >"$root/mock/curl" <<'MOCK'
#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
while test "$1" != --; do
    if test "$1" = --output; then shift; output=$1; fi
    shift
done
echo "$2" >>requests
case "$2" in
    https://api.github.com/repos/aarsh21/nazorashi/releases/latest) cat feed ;;
    https://github.com/aarsh21/nazorashi/releases/download/v9.8.[78]/nazorashi-linux-x86_64.tar.gz)
        if test -f interrupt; then head -c 20 archive >"$output"; exit 18; fi
        cp archive "$output"
        if test -f corrupt; then printf broken | dd of="$output" conv=notrunc status=none; fi ;;
    *) exit 2 ;;
esac
MOCK
chmod +x "$root/mock/curl"
reject() {
    if "$engine" "$@" >"$root/out" 2>"$root/error"; then echo "Unexpected success for $*"; exit 1; fi
    test -s "$root/error"
    test "$("$engine" update-version)" = "$version"
}
"$source_engine" update-check local | jq -e '.fresh and .managed and .automatic and (.current_notes|length>0)' >/dev/null
"$engine" update-check local | jq -e '(.fresh or .managed or .ready) == false' >/dev/null
ln -s "$HOME" "$root/home-link"
HOME="$root/home-link" "$engine" update-check local | jq -e '.managed == false' >/dev/null
NAZORASHI_OFFLINE=1 "$engine" update-check auto | jq -e '.checked == 0' >/dev/null
"$engine" update-auto off >/dev/null
"$engine" update-check auto | jq -e '.automatic == false' >/dev/null
test ! -e "$root/requests"
"$engine" update-check manual | jq -e '.latest=="9.8.7" and .checked>0 and (.ready|not)' >/dev/null
if "$source_engine" update-stage 9.8.7 2>"$root/managed"; then exit 1; fi
grep -q 'package manager' "$root/managed"
reject update-stage 9.8.6
mv "$root/feed" "$root/valid"
jq '.tag_name="v9.8.8" | .assets[0].browser_download_url |= sub("9.8.7";"9.8.8")' "$root/valid" >"$root/feed"
"$engine" update-check manual | jq -e '.latest=="9.8.8"' >/dev/null
"$engine" update-stage 9.8.8 | jq -e '.ready' >/dev/null
reject update-apply 9.8.8
grep -q "does not match" "$root/error"
test ! -e "$lib/../.nazorashi-previous-$version"
mv "$root/valid" "$root/feed"
"$engine" update-check manual >/dev/null
rm "$data/launcher-update.tar.gz"
touch "$root/interrupt"
reject update-stage 9.8.7
rm "$root/interrupt"
touch "$root/corrupt"
reject update-stage 9.8.7
rm "$root/corrupt"
test ! -e "$data/launcher-update.tar.gz"
"$engine" update-auto on >/dev/null
"$engine" update-check auto | jq -e '.ready and .automatic' >/dev/null
requests=$(wc -l <"$root/requests")
"$engine" update-check auto | jq -e '.ready' >/dev/null
test "$(wc -l <"$root/requests")" = "$requests"
printf broken | dd of="$data/launcher-update.tar.gz" conv=notrunc status=none
reject update-apply 9.8.7
"$engine" update-stage 9.8.7 | jq -e '.ready' >/dev/null
(
    flock -x 9
    reject update-apply 9.8.7
) 9>"$data/maintenance.lock"
test "$("$engine" update-apply 9.8.7)" = "$lib/nazorashi"
test "$("$engine" update-version)" = 9.8.7
test "$(cat "$lib/fonts/more/extra.bin")" = future
cmp build/libwgpu_native.so "$lib/libwgpu_native.so"
test "$("$lib/../.nazorashi-previous-$version/nazorashi-engine" update-version)" = "$version"
cp "$source_engine" "$lib/nazorashi-engine"
touch "$lib/../.nazorashi-previous-$version/keep"
"$engine" update-stage 9.8.7 | jq -e '.ready' >/dev/null
test "$("$engine" update-apply 9.8.7)" = "$lib/nazorashi"
test -f "$lib/../.nazorashi-previous-$version/keep"
test -z "$(find "$lib/.." -maxdepth 1 -name '.nazorashi-stage-*')"
test "$(find "$lib/.." -maxdepth 1 -name ".nazorashi-previous-$version-*" | wc -l)" -eq 1
test -f "$data/updates.json"
test ! -e "$data/launcher-update.tar.gz"
echo 'Update checks, preferences, retry, integrity, active game protection and atomic switching passed.'
