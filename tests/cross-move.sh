#!/bin/sh
set -eu

engine=${NAZORASHI_ENGINE:-$PWD/build/nazorashi-engine}
if [ ! -x "$engine" ]; then
    echo "Build the engine first: $engine" >&2
    exit 1
fi

root=$(mktemp -d)
cross_root=
cleanup() {
    chmod -R u+w "$root" 2>/dev/null || :
    rm -rf -- "$root"
    if [ -n "$cross_root" ]; then
        chmod -R u+w "$cross_root" 2>/dev/null || :
        rm -rf -- "$cross_root"
    fi
}
trap cleanup EXIT

host_home=${HOME:-}
export HOME="$root/Home" XDG_STATE_HOME="$root/state" XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache"
mkdir -p "$HOME" "$XDG_CACHE_HOME/nazorashi/tmp" "$root/bin" "$root/empty"
real_cp=$(command -v cp)
real_mv=$(command -v mv)
log="$root/tool.log"
: > "$log"

cat > "$root/bin/cp" <<EOF
#!/bin/sh
set -eu
printf 'cp %s\n' "\$*" >> "$root/tool.log"
if [ -f "$root/fail-copy" ]; then
    last=
    for arg in "\$@"; do last=\$arg; done
    mkdir -p "\$last"
    printf 'partial' > "\$last/partial.part"
    exit 1
fi
if [ -f "$root/kill-copy" ]; then
    rm "$root/kill-copy"
    last=
    for arg in "\$@"; do last=\$arg; done
    "$real_cp" "\$@"
    rm "\$last/saves/slot"
    printf '#!' > "\$last/bin/game"
    kill -9 "\$PPID"
    exit 1
fi
if [ -f "$root/change-nested" ]; then
    source_dir=\$(cat "$root/change-nested")
    printf ' changed' >> "\$source_dir/saves/slot"
fi
if [ -f "$root/lock-library" ]; then
    chmod a-w "$XDG_DATA_HOME/nazorashi"
fi
exec "$real_cp" "\$@"
EOF
cat > "$root/bin/mv" <<EOF
#!/bin/sh
set -eu
printf 'mv %s\n' "\$*" >> "$root/tool.log"
if [ -f "$root/fail-publish" ]; then
    exit 1
fi
if [ -f "$root/collide-publish" ]; then
    last=
    for arg in "\$@"; do last=\$arg; done
    mkdir -p "\$last"
    printf 'intruder' > "\$last/keep.txt"
fi
if [ -f "$root/lock-library" ]; then
    chmod a-w "$XDG_DATA_HOME/nazorashi"
fi
if [ -f "$root/kill-publish" ]; then
    rm "$root/kill-publish"
    "$real_mv" "\$@"
    kill -9 "\$PPID"
    exit 0
fi
exec "$real_mv" "\$@"
EOF
chmod +x "$root/bin/cp" "$root/bin/mv"

export PATH="$root/bin:$PATH"

refuse() {
    if "$engine" "$@" > "$root/out" 2> "$root/error"; then
        echo "Expected rejection for $1" >&2
        exit 1
    fi
    if [ ! -s "$root/error" ]; then
        echo "Expected an error message for $1" >&2
        exit 1
    fi
}

make_target() {
    target=$1
    mkdir -p "$target" "$target/.nazorashi-move-keep"
    printf 'keep' > "$target/.nazorashi-move-keep/sentinel"
}

assert_no_staging() {
    target=$1
    leftovers=$(find "$target" -maxdepth 1 -name '.nazorashi-move-*' ! -name '.nazorashi-move-keep' -print)
    if [ -n "$leftovers" ]; then
        echo "staging was left behind in $target: $leftovers" >&2
        exit 1
    fi
    test "$(cat "$target/.nazorashi-move-keep/sentinel")" = keep
}

partial_copy() { find "$cross_target" -maxdepth 1 -name '.nazorashi-move-*' ! -name '.nazorashi-move-keep' -print; }

make_game() {
    title=$1
    dir="$root/Games/$title"
    mkdir -p "$dir/bin" "$dir/saves"
    printf '%s\n' '#!/bin/sh' 'echo "running game"' > "$dir/bin/game"
    chmod +x "$dir/bin/game"
    printf 'cover' > "$dir/cover.jpg"
    printf 'saved %s' "$title" > "$dir/saves/slot"
    "$engine" add "$dir/bin/game" "$title" "" "$dir/cover.jpg" "-w" "$dir"
}

make_appimage() {
    title=$1
    file=$2
    mkdir -p "$(dirname "$file")"
    printf '%s\n' '#!/bin/sh' 'echo appimage' > "$file"
    chmod +x "$file"
    "$engine" add "$file" "$title" "" ""
}

interrupt() {
    touch "$root/$1"
    if "$engine" move-game "$2" "$3" "$4" 2>/dev/null; then
        echo "The move finished although it was interrupted by $1" >&2
        exit 1
    fi
    test ! -e "$root/$1"
}

plays() {
    "$engine" play "$1"
    test "$("$engine" runtime-log "$1")" = 'running game'
}

game_id() {
    path=$1
    "$engine" list | jq -er --arg path "$path" '.[] | select(.path == $path) | .id'
}

root_dev=$(stat -c %d "$root")
uid=$(id -u)

try_cross() {
    base=$1
    [ -n "$base" ] || return 1
    case "$base" in
        /bin|/bin/*|/dev|/dev/*|/etc|/etc/*|/proc|/proc/*|/root|/root/*|/sbin|/sbin/*|/sys|/sys/*|/usr|/usr/*|/lib|/lib/*|/lib64|/lib64/*|/boot|/boot/*|/var/lib|/var/lib/*) return 1 ;;
    esac
    mkdir -p "$base" 2>/dev/null || return 1
    [ -d "$base" ] && [ -w "$base" ] || return 1
    base_dev=$(stat -c %d "$base" 2>/dev/null) || return 1
    [ "$base_dev" != "$root_dev" ] || return 1
    cross_root=$(mktemp -d "$base/nazorashi-cross-move.XXXXXX" 2>/dev/null) || return 1
}

try_cross "${host_home:+$host_home/.cache/nazorashi/tmp}" || true
[ -n "$cross_root" ] || try_cross /var/tmp || true
[ -n "$cross_root" ] || try_cross /tmp || true
[ -n "$cross_root" ] || try_cross "/run/user/$uid" || true

title='Far Shore'
dir="$root/Games/$title"
target="$root/Other drive/Games"
make_target "$target"
make_game "$title"
id=$(game_id "$dir/bin/game")
"$engine" library-save "$id" "$(jq -cn --arg src "$dir/saves" --arg dst "$root/backups" '{collections:["Local"],saves:$src,remote:$dst}')"
: > "$log"
token=$("$engine" move-plan "$id" "$target" | jq -er --arg from "$dir" --arg to "$target/$title" --argjson bytes "$(find "$dir" -type f -printf '%s\n' | jq -s add)" 'select(.from == $from and .to == $to and .across == false and .bytes == $bytes and .free > 0) | .token')
"$engine" move-game "$id" "$target" "$token"
test ! -e "$dir"
test -x "$target/$title/bin/game"
test "$(cat "$target/$title/saves/slot")" = "saved $title"
assert_no_staging "$target"
"$engine" list | jq -e --arg dest "$target/$title" --arg id "$id" '.[] | select(.id == $id) | .path == ($dest+"/bin/game") and .cwd == $dest and .cover == ($dest+"/cover.jpg") and .launch == "-w"' >/dev/null
"$engine" library-meta | jq -e --arg path "$target/$title/saves" '.[0].saves == $path and .[0].collections == ["Local"]' >/dev/null
grep -q '^mv ' "$log"
if grep -q '^cp ' "$log"; then
    echo "Same-filesystem folder move should not copy" >&2
    exit 1
fi

title='Tool App'
file="$root/Games/tool.appimage"
make_appimage "$title" "$file"
id=$(game_id "$file")
target="$root/App drive"
make_target "$target"
: > "$log"
token=$("$engine" move-plan "$id" "$target" | jq -er .token)
"$engine" move-game "$id" "$target" "$token"
test ! -e "$file"
test -x "$target/tool.appimage"
grep -q 'echo appimage' "$target/tool.appimage"
assert_no_staging "$target"
"$engine" list | jq -e --arg path "$target/tool.appimage" --arg id "$id" '.[] | select(.id == $id) | .path == $path' >/dev/null
grep -q '^mv ' "$log"
if grep -q '^cp ' "$log"; then
    echo "Same-filesystem AppImage move should not copy" >&2
    exit 1
fi

title='Publish Fail'
dir="$root/Games/$title"
target="$root/Publish drive/Games"
make_target "$target"
make_game "$title"
id=$(game_id "$dir/bin/game")
token=$("$engine" move-plan "$id" "$target" | jq -er .token)
touch "$root/fail-publish"
refuse move-game "$id" "$target" "$token"
test -x "$dir/bin/game"
test ! -e "$target/$title"
assert_no_staging "$target"
"$engine" list | jq -e --arg path "$dir/bin/game" --arg id "$id" '.[] | select(.id == $id) | .path == $path' >/dev/null
rm "$root/fail-publish"
"$engine" move-game "$id" "$target" "$token"
test ! -e "$dir"
test -x "$target/$title/bin/game"
assert_no_staging "$target"

title='Killed Direct'
dir="$root/Games/$title"
target="$root/Killed drive/Games"
make_target "$target"
make_game "$title"
id=$(game_id "$dir/bin/game")
"$engine" library-save "$id" "$(jq -cn --arg src "$dir/saves" --arg dst "$root/backups-killed" '{saves:$src,remote:$dst}')"
token=$("$engine" move-plan "$id" "$target" | jq -er .token)
interrupt kill-publish "$id" "$target" "$token"
test ! -e "$dir"
plays "$id"
"$engine" list | jq -e --arg dest "$target/$title" --arg id "$id" '.[] | select(.id == $id) | .path == ($dest+"/bin/game") and .cwd == $dest and .cover == ($dest+"/cover.jpg")' >/dev/null
"$engine" library-meta | jq -e --arg path "$target/$title/saves" 'any(.saves == $path)' >/dev/null
test ! -e "$XDG_DATA_HOME/nazorashi/move.json"

title='Collision'
dir="$root/Games/$title"
target="$root/Collision drive/Games"
make_target "$target"
make_game "$title"
id=$(game_id "$dir/bin/game")
token=$("$engine" move-plan "$id" "$target" | jq -er .token)
touch "$root/collide-publish"
refuse move-game "$id" "$target" "$token"
rm "$root/collide-publish"
test -x "$dir/bin/game"
test "$(cat "$target/$title/keep.txt")" = intruder
assert_no_staging "$target"
"$engine" list | jq -e --arg path "$dir/bin/game" --arg id "$id" '.[] | select(.id == $id) | .path == $path' >/dev/null
refuse move-plan "$id" "$target"
rm -rf "$target/$title"
"$engine" move-game "$id" "$target" "$token"
test ! -e "$dir"
test -x "$target/$title/bin/game"
assert_no_staging "$target"

if [ "$uid" -ne 0 ]; then
    title='Metadata Direct'
    dir="$root/Games/$title"
    target="$root/Metadata drive/Games"
    make_target "$target"
    make_game "$title"
    id=$(game_id "$dir/bin/game")
    token=$("$engine" move-plan "$id" "$target" | jq -er .token)
    touch "$root/lock-library"
    refuse move-game "$id" "$target" "$token"
    chmod u+w "$XDG_DATA_HOME/nazorashi"
    rm "$root/lock-library"
    test -x "$dir/bin/game"
    test ! -e "$target/$title"
    assert_no_staging "$target"
    "$engine" list | jq -e --arg path "$dir/bin/game" --arg id "$id" '.[] | select(.id == $id) | .path == $path' >/dev/null
    token=$("$engine" move-plan "$id" "$target" | jq -er .token)
    "$engine" move-game "$id" "$target" "$token"
    test ! -e "$dir"
    test -x "$target/$title/bin/game"
    assert_no_staging "$target"
else
    echo 'Running as root; skipping permission-based metadata rollback test.'
fi

if [ -n "$cross_root" ]; then
    cross_target="$cross_root/Games"
    make_target "$cross_target"

    title='Across Drive'
    dir="$root/Games/$title"
    make_game "$title"
    id=$(game_id "$dir/bin/game")
    "$engine" library-save "$id" "$(jq -cn --arg src "$dir/saves" --arg dst "$root/backups-cross" '{collections:["Local"],saves:$src,remote:$dst}')"
    : > "$log"
    token=$("$engine" move-plan "$id" "$cross_target" | jq -er 'select(.across) | .token')
    "$engine" move-game "$id" "$cross_target" "$token"
    test ! -e "$dir"
    test -x "$cross_target/$title/bin/game"
    test "$(cat "$cross_target/$title/saves/slot")" = "saved $title"
    assert_no_staging "$cross_target"
    "$engine" list | jq -e --arg dest "$cross_target/$title" --arg id "$id" '.[] | select(.id == $id) | .path == ($dest+"/bin/game") and .cwd == $dest and .cover == ($dest+"/cover.jpg") and .launch == "-w"' >/dev/null
    "$engine" library-meta | jq -e --arg path "$cross_target/$title/saves" '.[] | select(.saves == $path and .collections == ["Local"])' >/dev/null
    grep -q '^cp ' "$log"
    grep -q '^mv ' "$log"

    title='Across App'
    file="$root/Games/across.appimage"
    make_appimage "$title" "$file"
    id=$(game_id "$file")
    token=$("$engine" move-plan "$id" "$cross_target" | jq -er .token)
    "$engine" move-game "$id" "$cross_target" "$token"
    test ! -e "$file"
    test -x "$cross_target/across.appimage"
    grep -q 'echo appimage' "$cross_target/across.appimage"
    assert_no_staging "$cross_target"

    title='Copy Fail'
    dir="$root/Games/$title"
    make_game "$title"
    id=$(game_id "$dir/bin/game")
    token=$("$engine" move-plan "$id" "$cross_target" | jq -er .token)
    touch "$root/fail-copy"
    refuse move-game "$id" "$cross_target" "$token"
    test -x "$dir/bin/game"
    test "$(cat "$dir/saves/slot")" = "saved $title"
    test ! -e "$cross_target/$title"
    assert_no_staging "$cross_target"
    "$engine" list | jq -e --arg path "$dir/bin/game" --arg id "$id" '.[] | select(.id == $id) | .path == $path' >/dev/null
    rm "$root/fail-copy"
    "$engine" move-game "$id" "$cross_target" "$token"
    test ! -e "$dir"
    test -x "$cross_target/$title/bin/game"
    assert_no_staging "$cross_target"

    for step in kill-copy kill-publish; do
        title="Across $step"
        dir="$root/Games/$title"
        make_game "$title"
        id=$(game_id "$dir/bin/game")
        token=$("$engine" move-plan "$id" "$cross_target" | jq -er .token)
        interrupt "$step" "$id" "$cross_target" "$token"
        test "$(cat "$dir/saves/slot")" = "saved $title"
        plays "$id"
        "$engine" list | jq -e --arg path "$dir/bin/game" --arg id "$id" '.[] | select(.id == $id) | .path == $path' >/dev/null
        test -n "$(partial_copy)"
        "$engine" tidy
        assert_no_staging "$cross_target"
        "$engine" tidy
    done
    test ! -e "$cross_target/Across kill-copy"

    title='Left Alone'
    dir="$root/Games/$title"
    make_game "$title"
    id=$(game_id "$dir/bin/game")
    token=$("$engine" move-plan "$id" "$cross_target" | jq -er .token)
    interrupt kill-copy "$id" "$cross_target" "$token"
    "$real_mv" "$cross_target" "$cross_target away"
    "$engine" tidy
    mkdir "$cross_target"
    "$engine" tidy
    rmdir "$cross_target"
    "$real_mv" "$cross_target away" "$cross_target"
    left=$(partial_copy)
    printf mine > "$left/item/saves/mine"
    refuse tidy
    test "$(cat "$left/item/saves/mine")" = mine
    "$engine" tidy
    test "$(cat "$left/item/saves/mine")" = mine
    rm -rf "$left"
    token=$("$engine" move-plan "$id" "$cross_target" | jq -er .token)
    if [ "$uid" -ne 0 ]; then
        interrupt kill-copy "$id" "$cross_target" "$token"
        left=$(partial_copy)
        chmod a-w "$left/item/bin"
        "$engine" tidy
        test -e "$left/item/bin/game"
        chmod u+w "$left/item/bin"
        "$engine" tidy
        assert_no_staging "$cross_target"
    fi
    interrupt kill-copy "$id" "$cross_target" "$token"
    test -n "$(partial_copy)"
    "$engine" move-game "$id" "$cross_target" "$token"
    test ! -e "$dir"
    plays "$id"
    assert_no_staging "$cross_target"
    test -z "$(ls "$XDG_DATA_HOME/nazorashi/moves")"

    title='Nested Saves'
    dir="$root/Games/$title"
    make_game "$title"
    id=$(game_id "$dir/bin/game")
    token=$("$engine" move-plan "$id" "$cross_target" | jq -er .token)
    printf '%s' "$dir" > "$root/change-nested"
    refuse move-game "$id" "$cross_target" "$token"
    rm "$root/change-nested"
    test -x "$dir/bin/game"
    test "$(cat "$dir/saves/slot")" = "saved $title changed"
    test ! -e "$cross_target/$title"
    assert_no_staging "$cross_target"
    "$engine" list | jq -e --arg path "$dir/bin/game" --arg id "$id" '.[] | select(.id == $id) | .path == $path' >/dev/null
    "$engine" move-game "$id" "$cross_target" "$token"
    test ! -e "$dir"
    test "$(cat "$cross_target/$title/saves/slot")" = "saved $title changed"
    assert_no_staging "$cross_target"

    title='Publish Fail Cross'
    dir="$root/Games/$title"
    make_game "$title"
    id=$(game_id "$dir/bin/game")
    token=$("$engine" move-plan "$id" "$cross_target" | jq -er .token)
    touch "$root/fail-publish"
    refuse move-game "$id" "$cross_target" "$token"
    test -x "$dir/bin/game"
    test ! -e "$cross_target/$title"
    assert_no_staging "$cross_target"
    rm "$root/fail-publish"
    "$engine" move-game "$id" "$cross_target" "$token"
    test ! -e "$dir"
    test -x "$cross_target/$title/bin/game"
    assert_no_staging "$cross_target"

    title='Collision Cross'
    dir="$root/Games/$title"
    make_game "$title"
    id=$(game_id "$dir/bin/game")
    token=$("$engine" move-plan "$id" "$cross_target" | jq -er .token)
    touch "$root/collide-publish"
    refuse move-game "$id" "$cross_target" "$token"
    rm "$root/collide-publish"
    test -x "$dir/bin/game"
    test "$(cat "$cross_target/$title/keep.txt")" = intruder
    assert_no_staging "$cross_target"
    "$engine" list | jq -e --arg path "$dir/bin/game" --arg id "$id" '.[] | select(.id == $id) | .path == $path' >/dev/null
    refuse move-plan "$id" "$cross_target"
    rm -rf "$cross_target/$title"
    "$engine" move-game "$id" "$cross_target" "$token"
    test ! -e "$dir"
    test -x "$cross_target/$title/bin/game"
    assert_no_staging "$cross_target"

    if [ "$uid" -ne 0 ]; then
        title='Metadata Cross'
        dir="$root/Games/$title"
        make_game "$title"
        id=$(game_id "$dir/bin/game")
        token=$("$engine" move-plan "$id" "$cross_target" | jq -er .token)
        touch "$root/lock-library"
        refuse move-game "$id" "$cross_target" "$token"
        chmod u+w "$XDG_DATA_HOME/nazorashi"
        rm "$root/lock-library"
        test -x "$dir/bin/game"
        test ! -e "$cross_target/$title"
        assert_no_staging "$cross_target"
        "$engine" list | jq -e --arg path "$dir/bin/game" --arg id "$id" '.[] | select(.id == $id) | .path == $path' >/dev/null
        "$engine" move-game "$id" "$cross_target" "$token"
        test ! -e "$dir"
        test -x "$cross_target/$title/bin/game"
        assert_no_staging "$cross_target"
    fi
else
    echo 'No separate filesystem is available; skipping cross-filesystem move tests.'
fi

if [ -x /usr/bin/cp ] && [ -x /usr/bin/mv ]; then
    title='Fallback Tool'
    dir="$root/Games/$title"
    target="$root/Fallback drive/Games"
    make_target "$target"
    make_game "$title"
    id=$(game_id "$dir/bin/game")
    token=$("$engine" move-plan "$id" "$target" | jq -er .token)
    PATH="$root/empty" "$engine" move-game "$id" "$target" "$token"
    test ! -e "$dir"
    test -x "$target/$title/bin/game"
    assert_no_staging "$target"
    if [ -n "$cross_root" ]; then
        title='Fallback Cross'
        dir="$root/Games/$title"
        make_game "$title"
        id=$(game_id "$dir/bin/game")
        token=$("$engine" move-plan "$id" "$cross_target" | jq -er .token)
        PATH="$root/empty" "$engine" move-game "$id" "$cross_target" "$token"
        test ! -e "$dir"
        test -x "$cross_target/$title/bin/game"
        assert_no_staging "$cross_target"
    fi
fi

echo 'Same-filesystem, cross-filesystem move, retry, interruption, collision and cleanup tests passed.'
