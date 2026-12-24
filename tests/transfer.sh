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
}

pause_and_resume & first=$!
orphan "$helper" helper-orphan & second=$!
orphan "$fixture" fixture-orphan & third=$!
helper_contract & fourth=$!
result=0
for job in "$first" "$second" "$third" "$fourth"; do wait "$job" || result=1; done
test "$result" -eq 0
echo 'Transfer pause, resume, completion, contents, exit codes and orphan cleanup passed offline.'
