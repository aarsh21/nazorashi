#!/bin/sh
set -eu

engine=${NOZARASHI_ENGINE:-$PWD/build/nozarashi-engine}
if [ ! -x "$engine" ]; then
    echo "Build the engine first: $engine" >&2
    exit 1
fi

work=$(mktemp -d)
server=
trap 'if [ -n "$server" ]; then kill "$server" 2>/dev/null || true; fi; rm -rf "$work"' EXIT

real_sha=$(command -v sha256sum)
real_tar=$(command -v bsdtar)
real_curl=$(command -v curl)
sleep=$(command -v sleep)
mkdir -p "$work/bin" "$work/empty" "$work/fixtures" "$work/source"

cat > "$work/bin/curl" <<'SH'
#!/bin/sh
set -eu
printf '%s\n' "$*" >> "$RI_LOG"
out=""
url=""
while [ "$#" -gt 0 ]; do
    case "$1" in
        --output) out="$2"; shift 2 ;;
        --header|--max-time|--connect-timeout|--max-filesize|--max-redirs|--proto|--proto-redir) shift 2 ;;
        --) shift; url="${1-}"; break ;;
        -*) shift ;;
        *) url="$1"; shift ;;
    esac
done
if [ -n "${RI_API_FAIL-}" ] && [ "$url" = "https://api.github.com/repos/GloriousEggroll/proton-ge-custom/releases/latest" ]; then
    exit "$RI_API_FAIL"
fi
case "$url" in
    https://api.github.com/repos/GloriousEggroll/proton-ge-custom/releases/latest) /bin/cat "$RI_DIR/proton-release.json" ;;
    https://api.github.com/repos/GloriousEggroll/wine-ge-custom/releases/latest) /bin/cat "$RI_DIR/wine-release.json" ;;
    *)
        name="${url##*/}"
        src="$RI_DIR/$name"
        if [ ! -f "$src" ]; then exit 22; fi
        if [ -n "$out" ]; then /bin/cp "$src" "$out"; else /bin/cat "$src"; fi
        ;;
esac
SH
cat > "$work/bin/sha256sum" <<SH
#!/bin/sh
printf '%s\n' "\$*" >> "\$RI_LOG"
exec "$real_sha" "\$@"
SH
cat > "$work/bin/bsdtar" <<SH
#!/bin/sh
printf '%s\n' "\$*" >> "\$RI_LOG"
exec "$real_tar" "\$@"
SH
chmod +x "$work/bin/curl" "$work/bin/sha256sum" "$work/bin/bsdtar"

mkdir -p "$work/source/GE-Proton-test-x86_64/files/bin"
printf '#!/bin/sh\n' > "$work/source/GE-Proton-test-x86_64/proton"
printf '#!/bin/sh\n' > "$work/source/GE-Proton-test-x86_64/files/bin/wine"
chmod +x "$work/source/GE-Proton-test-x86_64/proton" "$work/source/GE-Proton-test-x86_64/files/bin/wine"
"$real_tar" -czf "$work/fixtures/GE-Proton-test-x86_64.tar.gz" -C "$work/source" GE-Proton-test-x86_64

mkdir -p "$work/source/lutris-GE-test-x86_64/bin"
printf '#!/bin/sh\n' > "$work/source/lutris-GE-test-x86_64/bin/wine"
chmod +x "$work/source/lutris-GE-test-x86_64/bin/wine"
"$real_tar" -cJf "$work/fixtures/wine-lutris-GE-test-x86_64.tar.xz" -C "$work/source" lutris-GE-test-x86_64

wine_archive=wine-lutris-GE-test-x86_64.tar.xz
wine_checksum=wine-lutris-GE-test-x86_64.sha256sum
wine_hash=$(sha256sum "$work/fixtures/$wine_archive" | cut -d' ' -f1)
wine_size=$(wc -c < "$work/fixtures/$wine_archive" | tr -d ' ')
printf '%s  %s\n' "$wine_hash" "$wine_archive" > "$work/fixtures/$wine_checksum"
printf '{"tag_name":"GE-Proton-test","draft":false,"prerelease":false,"assets":[{"name":"%s","digest":null,"browser_download_url":"https://github.com/GloriousEggroll/wine-ge-custom/releases/download/GE-Proton-test/%s","size":%s},{"name":"%s","digest":null,"browser_download_url":"https://github.com/GloriousEggroll/wine-ge-custom/releases/download/GE-Proton-test/%s","size":120}]}\n' "$wine_archive" "$wine_archive" "$wine_size" "$wine_checksum" "$wine_checksum" > "$work/fixtures/wine-release.json"

write_proton_release() {
    name=$1
    digest=$2
    size=$3
    printf '{"tag_name":"GE-Proton-test","draft":false,"prerelease":false,"assets":[{"name":"%s","digest":"sha256:%s","browser_download_url":"https://github.com/GloriousEggroll/proton-ge-custom/releases/download/GE-Proton-test/%s","size":%s}]}\n' "$name" "$digest" "$name" "$size" > "$work/fixtures/proton-release.json"
}

proton_archive=GE-Proton-test-x86_64.tar.gz
proton_hash=$(sha256sum "$work/fixtures/$proton_archive" | cut -d' ' -f1)
proton_size=$(wc -c < "$work/fixtures/$proton_archive" | tr -d ' ')
write_proton_release "$proton_archive" "$proton_hash" "$proton_size"

expect_ok() {
    kind=$1
    home_dir=$2
    data_dir=$3
    if ! HOME="$home_dir" XDG_DATA_HOME="$data_dir" RI_DIR="$work/fixtures" RI_LOG="$work/log" PATH="$work/bin" "$engine" runner-install "$kind" > "$work/out" 2> "$work/err"; then
        echo "runner-install $kind should have succeeded" >&2
        cat "$work/err" >&2
        exit 1
    fi
    if [ -s "$work/err" ]; then
        echo "runner-install $kind wrote to stderr" >&2
        cat "$work/err" >&2
        exit 1
    fi
}

expect_fail() {
    kind=$1
    home_dir=$2
    data_dir=$3
    if HOME="$home_dir" XDG_DATA_HOME="$data_dir" RI_DIR="$work/fixtures" RI_LOG="$work/log" PATH="$work/bin" "$engine" runner-install "$kind" > "$work/out" 2> "$work/err"; then
        echo "runner-install $kind should have failed" >&2
        exit 1
    fi
    if [ -s "$work/out" ] || [ ! -s "$work/err" ]; then
        echo "runner-install $kind wrote an invalid error result" >&2
        exit 1
    fi
}

assert_no_staging() {
    target=$1
    if [ -d "$target" ] && find "$target" -maxdepth 1 -name '.nazorashi-stage-*' -print | grep -q .; then
        echo "staging folder was left behind in $target" >&2
        exit 1
    fi
}

mkdir -p "$work/home-invalid" "$work/data-invalid"
: > "$work/log"
expect_fail ge-proton2 "$work/home-invalid" "$work/data-invalid"
grep -q "Unknown runner" "$work/err"
if [ -s "$work/log" ]; then
    echo "invalid kind should not call tools" >&2
    exit 1
fi
test ! -e "$work/home-invalid/.local/share/Steam/compatibilitytools.d"

for missing in curl sha256sum bsdtar; do
    dir="$work/bin-no-$missing"
    mkdir -p "$dir"
    for tool in curl sha256sum bsdtar; do
        if [ "$tool" != "$missing" ]; then
            cp "$work/bin/$tool" "$dir/$tool"
        fi
    done
    if HOME="$work/home-missing-$missing" XDG_DATA_HOME="$work/data-missing-$missing" RI_DIR="$work/fixtures" RI_LOG="$work/log" PATH="$dir" "$engine" runner-install ge-proton > "$work/out" 2> "$work/err"; then
        echo "missing $missing should fail" >&2
        exit 1
    fi
    test ! -s "$work/out"
    grep -q "$missing" "$work/err"
    test ! -e "$work/home-missing-$missing/.local/share/Steam/compatibilitytools.d"
done

home="$work/home"
data="$work/data"
mkdir -p "$home" "$data"
: > "$work/log"
mkdir -p "$work/home-busy" "$work/data-busy"
if HOME="$work/home-busy" XDG_DATA_HOME="$work/data-busy" RI_DIR="$work/fixtures" RI_LOG="$work/log" RI_API_FAIL=22 PATH="$work/bin" "$engine" runner-install ge-proton > "$work/out" 2> "$work/err"; then
    echo "a refused release lookup should fail" >&2
    exit 1
fi
test ! -s "$work/out"
grep -Fq "GitHub is busy right now. Try again in an hour." "$work/err"
if HOME="$work/home-busy" XDG_DATA_HOME="$work/data-busy" RI_DIR="$work/fixtures" RI_LOG="$work/log" RI_API_FAIL=6 PATH="$work/bin" "$engine" runner-install ge-proton > "$work/out" 2> "$work/err"; then
    echo "a failed release lookup should fail" >&2
    exit 1
fi
test ! -s "$work/out"
grep -Fq "GitHub couldn't be asked for the latest GE-Proton. Check your connection." "$work/err"
: > "$work/log"
expect_ok ge-proton "$home" "$data"
compat="$home/.local/share/Steam/compatibilitytools.d"
expected="$compat/GE-Proton-test-x86_64/proton"
test "$(cat "$work/out")" = "$expected"
test -x "$expected"
test -d "$compat/GE-Proton-test-x86_64/files/bin"
test "$(wc -l < "$work/out" | tr -d ' ')" = 1
assert_no_staging "$compat"
grep -q -- '--safe-writes' "$work/log"
grep -q -- '--no-same-owner' "$work/log"
grep -q -- '--no-same-permissions' "$work/log"
grep -q -- '--max-time 30' "$work/log"
grep -q -- '--max-filesize 2097152' "$work/log"
grep -q -- '--proto =https' "$work/log"
if grep -Eq '(^| )-P( |$)' "$work/log"; then
    echo "bsdtar was invoked with -P" >&2
    exit 1
fi

printf 'keep\n' > "$compat/GE-Proton-test-x86_64/keep.txt"
: > "$work/log"
expect_fail ge-proton "$home" "$data"
grep -q "already installed" "$work/err"
if grep -Fq "$proton_archive" "$work/log"; then exit 1; fi
test "$(cat "$compat/GE-Proton-test-x86_64/keep.txt")" = "keep"
assert_no_staging "$compat"

home_wine="$work/home-wine"
data_wine="$work/data-wine"
mkdir -p "$home_wine" "$data_wine"
: > "$work/log"
expect_ok wine-ge "$home_wine" "$data_wine"
wine_expected="$data_wine/lutris/runners/wine/lutris-GE-test-x86_64/bin/wine"
test "$(cat "$work/out")" = "$wine_expected"
test -x "$wine_expected"
assert_no_staging "$data_wine/lutris/runners/wine"
grep -q "$wine_checksum" "$work/log"
: > "$work/log"
expect_fail wine-ge "$home_wine" "$data_wine"
grep -q "already installed" "$work/err"
if grep -Fq "$wine_archive" "$work/log"; then exit 1; fi

home_bad="$work/home-bad"
data_bad="$work/data-bad"
mkdir -p "$home_bad" "$data_bad"
zero=0000000000000000000000000000000000000000000000000000000000000000
write_proton_release "$proton_archive" "$zero" "$proton_size"
expect_fail ge-proton "$home_bad" "$data_bad"
grep -q "checksum verification" "$work/err"
test ! -e "$home_bad/.local/share/Steam/compatibilitytools.d/GE-Proton-test-x86_64"
assert_no_staging "$home_bad/.local/share/Steam/compatibilitytools.d"

mkdir -p "$work/source/GE-Proton-evil-x86_64"
printf '#!/bin/sh\n' > "$work/source/GE-Proton-evil-x86_64/proton"
ln -s /etc "$work/source/GE-Proton-evil-x86_64/escape"
evil_archive=GE-Proton-evil-x86_64.tar.gz
"$real_tar" -czf "$work/fixtures/$evil_archive" -C "$work/source" GE-Proton-evil-x86_64
evil_hash=$(sha256sum "$work/fixtures/$evil_archive" | cut -d' ' -f1)
evil_size=$(wc -c < "$work/fixtures/$evil_archive" | tr -d ' ')
write_proton_release "$evil_archive" "$evil_hash" "$evil_size"
home_evil="$work/home-evil"
data_evil="$work/data-evil"
mkdir -p "$home_evil" "$data_evil"
expect_fail ge-proton "$home_evil" "$data_evil"
grep -q "link outside" "$work/err"
test ! -e "$home_evil/.local/share/Steam/compatibilitytools.d/GE-Proton-evil-x86_64"
assert_no_staging "$home_evil/.local/share/Steam/compatibilitytools.d"

mkdir -p "$work/source/GE-Proton-fifo-x86_64"
printf '#!/bin/sh\n' > "$work/source/GE-Proton-fifo-x86_64/proton"
mkfifo "$work/source/GE-Proton-fifo-x86_64/pipe"
fifo_archive=GE-Proton-fifo-x86_64.tar.gz
"$real_tar" -czf "$work/fixtures/$fifo_archive" -C "$work/source" GE-Proton-fifo-x86_64
fifo_hash=$(sha256sum "$work/fixtures/$fifo_archive" | cut -d' ' -f1)
fifo_size=$(wc -c < "$work/fixtures/$fifo_archive" | tr -d ' ')
write_proton_release "$fifo_archive" "$fifo_hash" "$fifo_size"
home_fifo="$work/home-fifo"
data_fifo="$work/data-fifo"
mkdir -p "$home_fifo" "$data_fifo"
expect_fail ge-proton "$home_fifo" "$data_fifo"
grep -q "special file" "$work/err"
test ! -e "$home_fifo/.local/share/Steam/compatibilitytools.d/GE-Proton-fifo-x86_64"
assert_no_staging "$home_fifo/.local/share/Steam/compatibilitytools.d"


(cd tests/serve-fixture && "${BLOOD:-blood}" build -o "$work/serve")
"$work/serve" "$work/fixtures" "$work/port" &
server=$!
while [ ! -s "$work/port" ]; do "$sleep" 0.05; done
mkdir -p "$work/real"
cp "$work/bin/sha256sum" "$work/bin/bsdtar" "$work/real/"
cat > "$work/real/curl" <<SH
#!/bin/bash
printf '%s\n' "\$*" >> "\$RI_LOG"
url="\${@: -1}"
case "\$url" in
    https://api.github.com/*) exec /bin/cat "\$RI_DIR/proton-release.json" ;;
esac
args=()
for arg in "\$@"; do args+=("\${arg/#=https/=http}"); done
args[-1]="http://127.0.0.1:$(cat "$work/port")/\${url##*/}"
exec "$real_curl" "\${args[@]}"
SH
chmod +x "$work/real/curl"

mkdir -p "$work/source/GE-Proton-large"
printf '#!/bin/sh\n' > "$work/source/GE-Proton-large/proton"
chmod +x "$work/source/GE-Proton-large/proton"
head -c 24000000 /dev/urandom > "$work/source/GE-Proton-large/data"
large=GE-Proton-large.tar.gz
"$real_tar" -czf "$work/fixtures/$large" -C "$work/source" GE-Proton-large
large_size=$(wc -c < "$work/fixtures/$large" | tr -d ' ')
write_proton_release "$large" "$(sha256sum "$work/fixtures/$large" | cut -d' ' -f1)" "$large_size"

limit() {
    printf '{"theme":"dark","download_limit":%s}' "$1" > "$data/nozarashi/settings.next"
    mv "$data/nozarashi/settings.next" "$data/nozarashi/settings.json"
}
fresh() {
    home="$work/home-$1"
    data="$work/data-$1"
    mkdir -p "$home" "$data/nozarashi"
    : > "$work/log"
}
engine() { HOME="$home" XDG_DATA_HOME="$data" RI_DIR="$work/fixtures" RI_LOG="$work/log" PATH="$work/real" "$engine" "$@"; }
start() {
    engine runner-install ge-proton > "$work/out" 2> "$work/err" &
    install=$!
}
kept() { find "$data/nozarashi/downloads" -name 'ge-proton-*.part' -printf '%s\n' 2>/dev/null | head -n 1; }
now() { date +%s%3N; }
wait_for() {
    tries=0
    while [ "$(kept || true)" = "" ] || [ "$(kept)" -lt "$1" ]; do
        tries=$((tries + 1))
        if [ "$tries" -gt 400 ]; then echo "The download never reached $1 bytes" >&2; cat "$work/err" >&2; exit 1; fi
        "$sleep" 0.05
    done
}
rate_over() {
    from=$(kept)
    began=$(now)
    "$sleep" "$1"
    rate=$((($(kept) - from) * 1000 / ($(now) - began)))
}
between() {
    if [ "$1" -lt "$2" ] || [ "$1" -gt "$3" ]; then echo "$4: $1 is not between $2 and $3" >&2; exit 1; fi
}

fresh limited
limit 2000000
start
wait_for 1000000
rate_over 3
between "$rate" 1200000 2900000 'Speed under a 2 MB/s limit'
echo "Limit 2000000 B/s, measured $rate B/s"
jq -e --argjson total "$large_size" '.stage=="fetch" and .name=="GE-Proton-large" and .total==$total and .done>0 and .speed>0 and .speed<3000000' "$data/nozarashi/download-runner.json" >/dev/null
engine stop runner
code=0
wait "$install" || code=$?
test "$code" = 3
test ! -s "$work/err"
test ! -e "$data/nozarashi/download-runner.json"
stopped=$(kept)
between "$stopped" 1000000 23900000 'Bytes kept after Stop'
test "$(engine doctor | jq .partial)" = "$stopped"
assert_no_staging "$home/.local/share/Steam/compatibilitytools.d"
limit 1000000
: > "$work/log"
start
"$sleep" 1
rate_over 3
between "$rate" 500000 1450000 'Speed under a 1 MB/s limit after resuming'
echo "Resumed at $stopped with limit 1000000 B/s, measured $rate B/s"
grep -q -- "--continue-at $stopped " "$work/log"
limit '"fast"'
wait "$install"
grep -q -- '--limit-rate 1000000' "$work/log"
grep -- '--continue-at' "$work/log" | tail -n 1 | grep -vq -- '--limit-rate'
test "$(cat "$work/out")" = "$home/.local/share/Steam/compatibilitytools.d/GE-Proton-large/proton"
cmp "$work/source/GE-Proton-large/data" "$home/.local/share/Steam/compatibilitytools.d/GE-Proton-large/data"
test -z "$(kept)"
test "$(engine doctor | jq -r '.idle[0].name, .umu, .partial' | xargs)" = 'GE-Proton-large false 0'

fresh shared
limit 2000000
mkdir -p "$data/nozarashi"
(
    flock -x 9
    start
    wait_for 500000
    rate_over 3
    between "$rate" 500000 1450000 'Speed while another download shares a 2 MB/s limit'
    engine stop runner
    wait "$install" || true
) 9>"$data/nozarashi/download-update.lock"

fresh cut
touch "$work/fixtures/cut"
start
wait "$install" && exit 1
grep -q 'interrupted' "$work/err"
between "$(kept)" 1 1000000 'Bytes kept after an interruption'
rm "$work/fixtures/cut"
touch "$work/fixtures/whole"
expect=$home/.local/share/Steam/compatibilitytools.d/GE-Proton-large/data
start
wait "$install"
cmp "$work/source/GE-Proton-large/data" "$expect"
rm "$work/fixtures/whole"
fresh offline
kill "$server"
wait "$server" 2>/dev/null || true
server=
start
wait "$install" && exit 1
grep -q "couldn't be reached" "$work/err"

echo 'Runner install verification, staging, no-clobber, rejection, speed limit and resume cases passed.'
