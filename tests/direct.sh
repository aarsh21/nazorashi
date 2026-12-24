#!/bin/sh
set -eu
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
helper=$(realpath "${TRANSFER:-build/nazorashi-transfer}")
export HOME="$root" PATH="$root/bin:$PATH"
mkdir -p "$root/bin" "$root/My Downloads"
cat > "$root/bin/curl" <<'SH'
#!/bin/sh
set -eu
head=0
resume=0
while test "$#" -gt 0; do
    case "$1" in
        --head) head=1 ;;
        --output) shift; dest=$1 ;;
        --limit-rate) shift; echo "$1" > "$HOME/limit" ;;
        --continue-at) resume=1 ;;
        --header) shift; test "$1" = 'If-Range: "v1"' ;;
        --) shift; test "$1" = "${LINK:-https://example.org/a/setup.exe?test=1}"; break ;;
    esac
    shift
done
if test "$head" = 1; then printf '8\n"v1"\n'; exit 0; fi
if test "$resume" = 1; then
    test "$(cat "$dest")" = 'abcd'
    if test -f "$HOME/offline"; then exit 7; fi
    if test -f "$HOME/no-ranges"; then
        echo range >> "$HOME/attempts"
        exit 33
    fi
    printf 'efgh' >> "$dest"
elif test -f "$HOME/no-ranges"; then
    echo full >> "$HOME/attempts"
    printf 'abcdefgh' > "$dest"
else
    printf 'abcd' > "$dest"
    sleep 12
    exit 1
fi
SH
chmod +x "$root/bin/curl"
url='https://example.org/a/setup.exe?test=1'
dir="$root/My Downloads"
progress="$root/report"
if "$helper" 'https://player:pass@example.org/setup.exe' "$dir" "$progress" 2>/dev/null; then exit 1; fi
"$helper" "$url" "$dir" "$progress" '{"download":4096,"upload":0,"skip":[]}' &
pid=$!
timeout 8 sh -c 'until test -s "$1" && jq -e ".done == 4 and .total == 8" "$1" >/dev/null; do sleep 0.1; done' sh "$progress"
touch "$progress.stop"
status=0
wait "$pid" || status=$?
test "$status" -eq 3
test "$(cat "$HOME/limit")" = 4096
test ! -f "$dir/setup.exe"
rm "$progress.stop"
mkdir "$root/No ranges"
cp "$dir"/.naz-*.part "$root/No ranges/"
"$helper" "$url" "$dir" "$progress"
jq -e '.phase == "Complete" and .done == 8 and .ppm == 1000000' "$progress" >/dev/null
test "$(cat "$dir/setup.exe")" = abcdefgh
if "$helper" "$url" "$dir" "$progress" 2>/dev/null; then exit 1; fi
test "$(cat "$dir/setup.exe")" = abcdefgh
touch "$HOME/no-ranges"
touch "$HOME/offline"
if "$helper" "$url" "$root/No ranges" "$root/progress2" 2>/dev/null; then exit 1; fi
test ! -f "$HOME/attempts"
test ! -f "$root/No ranges/setup.exe"
test "$(cat "$root/No ranges"/.naz-*.part)" = abcd
rm "$HOME/offline"
rm "$HOME/limit"
"$helper" "$url" "$root/No ranges" "$root/progress2" '{"download":2048}'
test "$(cat "$HOME/attempts")" = "$(printf 'range\nfull')"
test "$(cat "$HOME/limit")" = 2048
test "$(cat "$root/No ranges/setup.exe")" = abcdefgh
jq -e '.phase == "Complete" and .done == 8 and .ppm == 1000000' "$root/progress2" >/dev/null
export LINK='https://example.org/a/My%20Game%2Fsetup%2Eexe?test=1'
"$helper" "$LINK" "$dir" "$root/progress3"
test "$(cat "$dir/My_Game_setup.exe")" = abcdefgh
echo 'HTTPS validation, rate limiting, pause, resume, fallback and no overwrite passed.'
