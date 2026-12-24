#!/bin/sh
set -eu
helper=${TRANSFER:-"$PWD/build/nazorashi-transfer"}
fixture=${LOOPBACK:-"$PWD/build/loopback"}
if test "${1:-}" != isolated; then
    if ! unshare --user --map-root-user --net ip link set lo up; then
        echo "This test needs unshare, iproute2 and permission to create an isolated network" >&2
        exit 1
    fi
    exec unshare --user --map-root-user --net sh "$0" isolated
fi
ip link set lo up
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
magnet='magnet:?xt=urn:btih:0123456789abcdef0123456789abcdef01234567'
mkdir -p "$root/Summit"
printf 'MZ setup' >"$root/Summit/setup.exe"
head -c 3145728 /dev/urandom >"$root/Summit/fg-01.bin"

fail() {
    echo "$1" >&2
    exit 1
}

await() {
    file=$1
    filter=$2
    for _ in $(seq 150); do
        if test -s "$file" && jq -e "$filter" "$file" >/dev/null; then return 0; fi
        sleep 0.1
    done
    fail "Timed out waiting for $filter in $file"
}

expect() {
    wanted=$1
    shift
    code=0
    timeout 40 "$@" || code=$?
    test "$code" -eq "$wanted" || fail "Expected exit $wanted, got $code from $1"
}

corrupt() {
    for block in $(seq 0 191); do
        at=$((block * 16384))
        if cmp -s -i "$at" -n 16384 "$1" "$2"; then
            head -c 16384 /dev/zero | dd of="$2" bs=16384 seek="$block" conv=notrunc status=none
            return 0
        fi
    done
    fail "No finished block to damage"
}

pause_and_resume() {
    progress="$root/pause.json"
    copy="$root/Paused copy"
    HOME="$root" "$fixture" ignored "$copy" "$progress" &
    child=$!
    await "$progress" '.done > 600000 and .done < .total'
    jq -e '(keys == ["done","peers","phase","ppm","rate","total"]) and .phase == "Downloading" and .peers == 1' "$progress" >/dev/null || fail "Unexpected progress"
    touch "$progress.stop"
    code=0
    wait "$child" || code=$?
    test "$code" -eq 3 || fail "Pause exited $code"
    held=$(jq .done "$progress")
    sleep 1
    test "$(jq .done "$progress")" -eq "$held" || fail "Progress moved while paused"
    if cmp -s "$root/Summit/fg-01.bin" "$copy/Summit/fg-01.bin"; then fail "Pause came after completion"; fi
    corrupt "$root/Summit/fg-01.bin" "$copy/Summit/fg-01.bin"
    rm "$progress.stop" "$progress"
    began=$(date +%s%N)
    HOME="$root" "$fixture" ignored "$copy" "$progress" &
    child=$!
    await "$progress" '.phase == "Downloading" or .phase == "Complete"'
    resumed=$(jq .done "$progress")
    test "$resumed" -ge "$((held - 65536))" || fail "Resume started again from $resumed"
    wait "$child" || fail "Resume failed"
    elapsed=$((($(date +%s%N) - began) / 1000000))
    jq -e '.phase == "Complete" and .done == .total and .ppm == 1000000 and .total == 3145736' "$progress" >/dev/null || fail "Unexpected completion"
    diff -r "$root/Summit" "$copy/Summit" || fail "Copied files differ"
    echo "Paused at $held, resumed at $resumed, finished in $elapsed ms."
}

orphan() {
    program=$1
    name=$2
    progress="$root/$name.json"
    export HOME="$root"
    sh -c '"$@" & echo $! >"$0"; wait' "$root/$name.pid" "$program" "$magnet" "$root/$name copy" "$progress" &
    parent=$!
    await "$progress" '.phase != ""'
    child=$(cat "$root/$name.pid")
    kill -0 "$child"
    kill -KILL "$parent"
    wait "$parent" 2>/dev/null || true
    for _ in $(seq 80); do
        if ! kill -0 "$child" 2>/dev/null; then return 0; fi
        sleep 0.1
    done
    kill -KILL "$child"
    fail "$name outlived its parent"
}

helper_contract() {
    progress="$root/helper.json"
    expect 2 "$helper"
    expect 2 "$helper" "$magnet" "$root/out" ""
    expect 2 "$helper" files
    expect 2 "$helper" files "$magnet" ""
    expect 1 "$helper" "$root/missing.torrent" "$root/out" "$progress"
    touch "$progress.stop"
    expect 3 "$helper" "$magnet" "$root/out" "$progress"
    rm "$progress.stop"
    "$helper" "$magnet" "$root/out" "$progress" &
    child=$!
    await "$progress" '.phase == "Finding metadata" and .total == 0'
    touch "$progress.stop"
    code=0
    wait "$child" || code=$?
    test "$code" -eq 3 || fail "Magnet pause exited $code"
    stop="$root/metadata-stop"
    touch "$stop"
    expect 3 "$helper" files "$magnet" "$stop"
    rm "$stop"
    touch "$stop.stop"
    code=0
    timeout 2 "$helper" files "$magnet" "$stop" || code=$?
    test "$code" -eq 124 || fail "Derived stop path ended metadata lookup with $code"
    rm "$stop.stop"
    "$helper" files "$magnet" "$stop" &
    child=$!
    sleep 0.3
    touch "$stop"
    code=0
    wait "$child" || code=$?
    test "$code" -eq 3 || fail "Metadata stop exited $code"
    rm "$stop"
    sh -c '"$1" files "$2" "$3" & echo $! >"$4"; wait' sh "$helper" "$magnet" "$stop" "$root/parent-cancel.pid" &
    parent=$!
    for _ in $(seq 100); do test -s "$root/parent-cancel.pid" && break; sleep 0.05; done
    child=$(cat "$root/parent-cancel.pid")
    kill -0 "$child"
    kill -KILL "$parent"
    wait "$parent" 2>/dev/null || true
    for _ in $(seq 100); do
        if ! kill -0 "$child" 2>/dev/null; then return 0; fi
        sleep 0.05
    done
    kill -KILL "$child"
    fail "Metadata lookup outlived its parent"
}

metadata_safety() {
    bad="$root/bad.torrent"
    printf '%s' 'd4:infod5:filesld6:lengthi1e4:pathl2:..10:escape.txteed6:lengthi1e4:pathl2:ok9:setup.exeeed4:attr1:l4:pathl4:linke12:symlink pathl2:..2:..3:etc6:passwdeee4:name4:test12:piece lengthi16384e6:pieces20:aaaaaaaaaaaaaaaaaaaaee' >"$bad"
    cwd="$root/inspect-cwd"
    mkdir "$cwd"
    printf 'keep' >"$cwd/victim"
    (cd "$cwd" && "$helper" files "$bad" >"$root/bad-files.json") || fail "Unsafe metadata listing failed"
    jq -e 'map(.path) == ["test/_/escape.txt","test/ok/setup.exe","test/link"] and .[0].bytes == 1 and .[1].bytes == 1 and .[2].bytes == 0' "$root/bad-files.json" >/dev/null || fail "Unsafe paths were not made safe"
    test "$(cat "$cwd/victim")" = keep || fail "Metadata lookup changed the working directory"
    test -z "$(find "$cwd" -mindepth 1 ! -name victim -print -quit)" || fail "Metadata lookup wrote to the working directory"
    "$helper" files "$bad" "$root/absent-stop" >"$root/bad-files-2.json" || fail "Three-argument metadata listing failed"
    cmp -s "$root/bad-files.json" "$root/bad-files-2.json" || fail "Stop-aware listing differed"
    dest="$root/Skipped metadata copy"
    progress="$root/untrusted-skip.json"
    expect 0 "$helper" "$bad" "$dest" "$progress" '{"skip":[0,1,2]}'
    jq -e '.phase == "Complete" and .done == 0 and .total == 0' "$progress" >/dev/null || fail "Unexpected untrusted selective progress"
    test -z "$(find "$dest" -mindepth 1 -print -quit)" || fail "Skipped untrusted metadata wrote files"
    if test -e "$root/escape.txt" || test -e "$root/etc"; then fail "Untrusted metadata escaped the destination"; fi
    head -c 10000001 /dev/zero >"$root/huge.torrent"
    expect 1 "$helper" files "$root/huge.torrent"
}


files_and_selection() {
    listing="$root/files.json"
    torrent="$root/Summit.torrent"
    HOME="$root" "$fixture" files "$listing" "$torrent" || fail "Fixture metadata failed"
    test -s "$torrent" || fail "Fixture torrent missing"
    "$helper" files "$torrent" >"$root/local-files.json" || fail "Local files failed"
    jq -e 'type == "array" and length == 2 and all(.[]; keys == ["bytes","index","path"] and (.index | type == "number") and (.bytes | type == "number") and (.path | type == "string"))' "$root/local-files.json" >/dev/null || fail "Unexpected local files JSON"
    jq -S . "$listing" >"$root/files-a.json"
    jq -S . "$root/local-files.json" >"$root/files-b.json"
    cmp -s "$root/files-a.json" "$root/files-b.json" || fail "Magnet and local files differ"
    mkdir "$root/magnet-cwd"
    (cd "$root/magnet-cwd" && HOME="$root" "$fixture" files "$root/magnet-files.json" "$root/magnet.torrent") || fail "Magnet metadata failed"
    test -z "$(find "$root/magnet-cwd" -mindepth 1 -print -quit)" || fail "Magnet metadata wrote to the working directory"
    jq -S . "$root/magnet-files.json" >"$root/files-c.json"
    cmp -s "$root/files-a.json" "$root/files-c.json" || fail "Isolated magnet files differ"
    expect 1 "$helper" files "$root/missing.torrent"
    expect 1 "$helper" files "magnet:?xt=urn:btih:bad"
    fg=$(jq -r '.[] | select(.path | endswith("fg-01.bin")) | .index' "$listing")
    setup=$(jq -r '.[] | select(.path | endswith("setup.exe")) | .index' "$listing")
    progress="$root/select.json"
    dest="$root/Selected copy"
    HOME="$root" "$fixture" ignored "$dest" "$progress" "{\"download\":0,\"upload\":0,\"skip\":[$fg]}"
    jq -e '.phase == "Complete" and .done == 8 and .total == 8 and .ppm == 1000000' "$progress" >/dev/null || fail "Unexpected selective progress"
    cmp -s "$root/Summit/setup.exe" "$dest/Summit/setup.exe" || fail "Selected file differs"
    test ! -e "$dest/Summit/fg-01.bin" || fail "Skipped file was downloaded"
    expect 2 "$helper" "$magnet" "$root/out" "" bad
    expect 2 "$helper" "$magnet" "$root/out" "$progress" "{"
    expect 2 "$helper" "$magnet" "$root/out" "$progress" '{"skip":[1000001]}'
}

limited() {
    progress="$root/limits.json"
    dest="$root/Limited copy"
    began=$(date +%s%N)
    HOME="$root" "$fixture" ignored "$dest" "$progress" '{"download":1048576,"upload":524288,"skip":[]}'
    elapsed=$((($(date +%s%N) - began) / 1000000))
    jq -e '.phase == "Complete" and .done == .total and .ppm == 1000000 and .total == 3145736' "$progress" >/dev/null || fail "Unexpected limited completion"
    test "$elapsed" -ge 1500 || fail "Download limit did not hold ($elapsed ms)"
    diff -r "$root/Summit" "$dest/Summit" || fail "Limited copy differs"
    echo "Limited download finished in $elapsed ms."
}

timed_out_metadata() {
    code=0
    timeout 80 "$helper" files "$magnet" || code=$?
    test "$code" -eq 1 || fail "File lookup returned $code"
}

no_metadata() {
    code=0
    timeout 80 "$helper" "$magnet" "$root/no-peers" "$root/no-peers.json" 2>"$root/no-peers.error" || code=$?
    test "$code" -eq 1 || fail "Missing peers returned $code"
    grep -q "within a minute" "$root/no-peers.error" || fail "Missing retry guidance"
}

files_and_selection
metadata_safety
pause_and_resume & first=$!
orphan "$helper" helper-orphan & second=$!
orphan "$fixture" fixture-orphan & third=$!
helper_contract & fourth=$!
limited & fifth=$!
timed_out_metadata & sixth=$!
no_metadata & seventh=$!
result=0
for job in "$first" "$second" "$third" "$fourth" "$fifth" "$sixth" "$seventh"; do wait "$job" || result=1; done
test "$result" -eq 0
echo 'Transfer pause, resume, selection, metadata, limits, exit codes and orphan cleanup passed offline.'
