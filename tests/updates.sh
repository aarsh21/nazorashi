#!/bin/sh
set -eu
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
blood=${BLOOD:-blood}
(cd tests/update-fixture && "$blood" build -o "$root/fixture")
(cd packaging/sign && "$blood" build -o "$root/sign")
key=$("$root/sign" make-key "$root/key")
test "$(stat -c %a "$root/key")" = 600
if "$root/sign" make-key "$root/key" 2>/dev/null; then exit 1; fi
NAZORASHI_SIGNING_KEY=$(cat "$root/key")
export NAZORASHI_SIGNING_KEY
test "$("$root/sign" public)" = "$key"
cp -R engine "$root/engine"
sed -i "s/^const UPDATE_KEY: str = .*/const UPDATE_KEY: str = \"$key\"/" "$root/engine/update_signature.blood"
(cd "$root/engine" && "$blood" build -o "$root/source-engine")
source_engine="$root/source-engine"
version=$("$source_engine" update-version)
unset NOZARASHI_OFFLINE NAZORASHI_OFFLINE
export HOME="$root/Home folder" XDG_DATA_HOME="$root/data" XDG_STATE_HOME="$root/state" PATH="$root/mock:$PATH"
lib="$HOME/.local/lib/nozarashi"
bin="$HOME/.local/bin"
engine="$bin/nozarashi-engine"
data="$XDG_DATA_HOME/nozarashi"
asset=nozarashi-linux-x86_64
release="$root/$asset/build"
mkdir -p "$lib" "$bin" "$root/mock" "$release/fonts"
for name in nozarashi nozarashi-engine nozarashi-catalog nozarashi-transfer; do
    ln -s "../lib/nozarashi/$name" "$bin/$name"
    cp /usr/bin/true "$lib/$name"
    cp /usr/bin/true "$release/$name"
done
cp "$source_engine" "$lib/nozarashi-engine"
cp "$root/fixture" "$release/nozarashi-engine"
cp build/nozarashi "$release/nozarashi"
cp build/libwgpu_native.so "$release/"
mkdir -p "$release/fonts/more"
printf future >"$release/fonts/more/extra.bin"
tar -czf "$root/archive" -C "$root" "$asset/build/nozarashi" "$asset/build/nozarashi-engine" "$asset/build/nozarashi-catalog" "$asset/build/nozarashi-transfer" "$asset/build/fonts" "$asset/build/libwgpu_native.so"
digest=$(sha256sum "$root/archive" | cut -d ' ' -f 1)
bytes=$(stat -c %s "$root/archive")
sign() {
    "$root/sign" archive "$root/archive" "$1" >/dev/null
    mv "$root/archive.sig" "$root/signature-$1"
}
sign 9.8.7
sign 9.8.8
cp "$root/signature-9.8.7" "$root/archive.sig"
"$source_engine" update-signed "$root/archive" 9.8.7
if "$source_engine" update-signed "$root/archive" 9.8.8 2>/dev/null; then exit 1; fi
if build/nozarashi-engine update-signed "$root/archive" 9.8.7 2>/dev/null; then exit 1; fi
jq -n --arg digest "sha256:$digest" --argjson bytes "$bytes" '{
  tag_name:"v9.8.7",draft:false,prerelease:false,body:"A new feature",
  assets:[{name:"nozarashi-linux-x86_64.tar.gz",state:"uploaded",size:$bytes,digest:$digest,
  browser_download_url:"https://github.com/aarsh21/nozarashi/releases/download/v9.8.7/nozarashi-linux-x86_64.tar.gz"}]}' >"$root/feed"
cat >"$root/mock/curl" <<'MOCK'
#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
echo "$*" >>calls
from=0
while test "$1" != --; do
    if test "$1" = --continue-at; then from=$2; fi
    if test "$1" = --output; then shift; output=$1; fi
    shift
done
echo "$2" >>requests
case "$2" in
    https://api.github.com/repos/aarsh21/nozarashi/releases/latest) cat feed ;;
    https://github.com/aarsh21/nozarashi/releases/download/v9.8.[78]/nozarashi-linux-x86_64.tar.gz.sig)
        if test -f unsigned; then exit 22; fi
        file=${2%/*}
        cat "signature-${file##*/v}" ;;
    https://github.com/aarsh21/nozarashi/releases/download/v9.8.[78]/nozarashi-linux-x86_64.tar.gz)
        if test -f interrupt; then head -c 20 archive >"$output"; exit 18; fi
        if test -f slow; then
            head -c 4000 archive >"$output"
            sleep 1
            cp "$XDG_DATA_HOME/nozarashi/download-update.json" progress
            exec sleep 30
        fi
        test "$from" = "$(stat -c %s "$output" 2>/dev/null || echo 0)"
        tail -c "+$((from + 1))" archive >>"$output"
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
NOZARASHI_OFFLINE=1 "$engine" update-check auto | jq -e '.checked == 0' >/dev/null
"$engine" update-auto off >/dev/null
"$engine" update-check auto | jq -e '.automatic == false' >/dev/null
test ! -e "$root/requests"
touch "$root/unsigned"
reject update-check manual
grep -q "isn't signed" "$root/error"
rm "$root/unsigned"
cp "$root/signature-9.8.7" "$root/kept"
cp "$root/signature-9.8.8" "$root/signature-9.8.7"
reject update-check manual
grep -q "isn't signed" "$root/error"
mv "$root/kept" "$root/signature-9.8.7"
"$engine" update-check manual | jq -e '.latest=="9.8.7" and .checked>0 and (.ready|not)' >/dev/null
jq '.release.signature = ""' "$data/updates.json" >"$root/stripped"
cp "$data/updates.json" "$root/updates.json"
cp "$root/stripped" "$data/updates.json"
reject update-stage 9.8.7
cp "$root/updates.json" "$data/updates.json"
if "$source_engine" update-stage 9.8.7 2>"$root/managed"; then exit 1; fi
grep -q 'package manager' "$root/managed"
reject update-stage 9.8.6
mv "$root/feed" "$root/valid"
jq '.tag_name="v9.8.8" | .assets[0].browser_download_url |= sub("9.8.7";"9.8.8")' "$root/valid" >"$root/feed"
"$engine" update-check manual | jq -e '.latest=="9.8.8"' >/dev/null
"$engine" update-stage 9.8.8 | jq -e '.ready' >/dev/null
reject update-apply 9.8.8
grep -q "does not match" "$root/error"
test ! -e "$lib/../.nozarashi-previous-$version"
mv "$root/valid" "$root/feed"
"$engine" update-check manual >/dev/null
rm "$data/launcher-update.tar.gz"
touch "$root/interrupt"
reject update-stage 9.8.7
grep -q 'interrupted' "$root/error"
rm "$root/interrupt"
"$engine" update-check local | jq -e '.partial==20 and (.ready|not)' >/dev/null
requests=$(wc -l <"$root/requests")
"$engine" update-check auto | jq -e '.partial==20' >/dev/null
test "$(wc -l <"$root/requests")" = "$requests"
touch "$root/corrupt"
reject update-stage 9.8.7
rm "$root/corrupt"
grep -q 'checksum' "$root/error"
tail -n 1 "$root/calls" | grep -q -- '--continue-at 20 '
"$engine" update-check local | jq -e '.partial==0' >/dev/null
test ! -e "$data/launcher-update.tar.gz"
echo '{"download_limit":750000}' >"$data/settings.json"
touch "$root/slow"
"$engine" update-stage 9.8.7 >"$root/out" 2>"$root/error" &
stage=$!
tries=0
while ! test -s "$root/progress" && test "$tries" -lt 100; do sleep 0.1; tries=$((tries + 1)); done
jq -e --argjson bytes "$bytes" '.stage=="fetch" and .name=="9.8.7" and .done==4000 and .total==$bytes' "$root/progress" >/dev/null
"$engine" stop update
code=0
wait "$stage" || code=$?
test "$code" = 3
test ! -s "$root/error"
rm "$root/slow"
tail -n 1 "$root/calls" | grep -q -- '--limit-rate 750000 '
"$engine" update-check local | jq -e '.partial==4000' >/dev/null
"$engine" update-auto on >/dev/null
"$engine" update-check auto | jq -e '.ready and .automatic and .partial==0' >/dev/null
tail -n 1 "$root/calls" | grep -q -- '--continue-at 4000 '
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
test "$("$engine" update-apply 9.8.7)" = "$lib/nozarashi"
test "$("$engine" update-version)" = 9.8.7
test "$(cat "$lib/fonts/more/extra.bin")" = future
cmp build/libwgpu_native.so "$lib/libwgpu_native.so"
test "$("$lib/../.nozarashi-previous-$version/nozarashi-engine" update-version)" = "$version"
cp "$source_engine" "$lib/nozarashi-engine"
touch "$lib/../.nozarashi-previous-$version/keep"
"$engine" update-stage 9.8.7 | jq -e '.ready' >/dev/null
test "$("$engine" update-apply 9.8.7)" = "$lib/nozarashi"
test -f "$lib/../.nozarashi-previous-$version/keep"
test -z "$(find "$lib/.." -maxdepth 1 -name '.nozarashi-stage-*')"
test "$(find "$lib/.." -maxdepth 1 -name ".nozarashi-previous-$version-*" | wc -l)" -eq 1
test -f "$data/updates.json"
test ! -e "$data/launcher-update.tar.gz"
echo 'Update checks, signatures, preferences, retry, resume, speed limit, Stop, integrity, active game protection and atomic switching passed.'
