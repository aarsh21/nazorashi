#!/bin/sh
set -eu

engine=${NAZORASHI_ENGINE:-$PWD/build/nazorashi-engine}
if [ ! -x "$engine" ]; then
    echo "Build the engine first: $engine" >&2
    exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

real_sha=$(command -v sha256sum)
real_tar=$(command -v bsdtar)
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

echo 'Runner install verification, staging, no-clobber and rejection cases passed.'
