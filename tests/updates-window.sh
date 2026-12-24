#!/bin/sh
set -eu
root=$(mktemp -d)
real_engine=$(realpath "${ENGINE:-build/nazorashi-engine}")
launcher=$(realpath "${LAUNCHER:-build/nazorashi}")
shots=${SHOTS:-}
export HOME="$root" XDG_CONFIG_HOME="$root/config" XDG_DATA_HOME="$root/data" XDG_CACHE_HOME="$root/cache" XDG_STATE_HOME="$root/state"
export GDK_BACKEND=x11 GSK_RENDERER=cairo GSETTINGS_BACKEND=memory GTK_A11Y=none G_DEBUG=fatal-criticals
export UPDATE_MOCK="$root/mock" UPDATE_ENGINE="$real_engine"
mkdir -p "$root/mock" "$root/config"
for copy in app next; do
    mkdir -p "$root/$copy"
    install -m755 "$launcher" "$root/$copy/nazorashi"
    install -m755 tests/updates-window-fixture.sh "$root/$copy/nazorashi-engine"
    ln -s "$PWD/assets" "$root/$copy/art"
done
printf '%s\n' "$root/next/nazorashi" > "$root/mock/next"
pid=''
cleanup() {
    test -z "$pid" || kill "$pid" 2>/dev/null || true
    cat "$root/log" 2>/dev/null || true
    rm -rf -- "$root"
}
trap cleanup EXIT
if test -n "${TEXT_DPI:-}"; then
    printf 'Xft/DPI %s\nGtk/EnableAnimations 0\n' "$TEXT_DPI" > "$root/xsettings"
    xsettingsd -c "$root/xsettings" &
    sleep 0.3
fi
now=$(date +%s)
notes='Find installed games\nNazorashi looks for games on your computer when you open it.\n\nFixes\n- Covers load again after a dropped connection\n- Long titles stay readable in narrow windows'
base() {
    jq -n --arg current "$1" --arg latest "$2" --argjson ready "$3" --argjson managed "$4" --argjson automatic "$5" --argjson fresh "$6" --argjson checked "$now" --argjson notes "\"$notes\"" \
        '{$current,$latest,notes:(if $latest == "" then "" else $notes end),current_notes:$notes,$automatic,$managed,$ready,$checked,bytes:(if $latest == "" then 0 else 11342439 end),$fresh}'
}
fail() { echo "$1" >&2; cat "$root/mock/calls" >&2; exit 1; }
until_true() {
    for attempt in $(seq 1 80); do
        if "$@"; then return 0; fi
        sleep 0.1
    done
    fail "Timed out waiting for: $*"
}
called() { grep -qx "$1" "$root/mock/calls"; }
count_of() { grep -cx "$1" "$root/mock/calls" || true; }
begin() {
    rm -rf "$root/mock/calls" "$root/mock/auto" "$root/mock/manual"
    : > "$root/mock/calls"
    "$root/app/nazorashi" >>"$root/log" 2>&1 &
    pid=$!
    find_window
    until_true called 'app update-check auto'
    sleep 0.6
}
find_window() {
    window=$(timeout 15 xdotool search --all --sync --onlyvisible --pid "$pid" --name 'Nazorashi' | head -1)
    test -n "$window"
    xdotool windowmove "$window" 0 0
    xdotool windowfocus "$window"
    xdotool windowsize "$window" ${SIZE:-900 650}
    sleep 0.4
}
act() {
    gdbus call --session --dest io.github.nazorashi.Nazorashi --object-path /io/github/nazorashi/Nazorashi --method org.gtk.Actions.Activate "$1" '[]' '{}' >/dev/null
    sleep 0.5
}
press() {
    xdotool key --clearmodifiers "$1"
    sleep 0.5
}
shot() {
    test -n "$shots" || return 0
    eval "$(xdotool getwindowgeometry --shell "$window")"
    ffmpeg -nostdin -loglevel error -f x11grab -draw_mouse 0 -video_size "${WIDTH}x${HEIGHT}" -i "$DISPLAY+$X,$Y" -frames:v 1 -y "$shots-$1.png"
}
gone() { ! kill -0 "$pid" 2>/dev/null; }
finish() {
    act quit
    until_true gone
    wait "$pid"
    pid=''
}
runs_from() { test "$(readlink "/proc/$pid/exe")" = "$root/$1/nazorashi"; }
played() { "$real_engine" list | jq -e 'any(.[]; .last_played > 0)' >/dev/null; }

current_version() {
    base 0.1.0 '' false false true true > "$root/mock/report"
    begin
    shot welcome
    press ctrl+u
    shot current
    base 0.1.0 0.2.0 false false true false > "$root/mock/manual"
    touch "$root/mock/hold-update-stage"
    press Return
    until_true called 'app update-stage 0.2.0'
    shot downloading
    press Return
    rm "$root/mock/hold-update-stage"
    sleep 0.5
    test "$(count_of 'app update-stage 0.2.0')" = 1 || fail 'The update downloaded twice'
    shot downloaded
    press Escape
    act up-news
    shot news
    finish
    echo 'Welcome, manual check, download and release notes passed.'
}

failures() {
    base 0.1.0 '' false false false false > "$root/mock/report"
    begin
    echo 'GitHub couldn’t be reached. Check your connection.' > "$root/mock/fail-update-check-manual"
    press ctrl+u
    press Return
    until_true called 'app update-check manual'
    sleep 0.3
    shot failed
    rm "$root/mock/fail-update-check-manual"
    press shift+Tab
    press space
    until_true called 'app update-auto on'
    press space
    until_true called 'app update-auto off'
    press Tab
    base 0.1.0 0.2.0 false false false false > "$root/mock/manual"
    press Return
    sleep 0.4
    test "$(count_of 'app update-stage 0.2.0')" = 0 || fail 'Downloaded without permission'
    shot available
    press Return
    until_true called 'app update-stage 0.2.0'
    sleep 0.3
    echo 'Cannot switch versions on this drive. Your current version is unchanged.' > "$root/mock/fail-update-apply"
    press Return
    until_true called 'app update-apply 0.2.0'
    sleep 0.4
    shot apply-failed
    runs_from app || fail 'A failed update restarted the app'
    echo 'The update is incomplete. Download it again.' > "$root/mock/fail-update-apply"
    touch "$root/mock/lose-archive"
    press Return
    sleep 0.4
    shot lost-archive
    rm "$root/mock/fail-update-apply" "$root/mock/lose-archive"
    press Return
    until_true eval 'test "$(count_of "app update-stage 0.2.0")" = 2'
    sleep 0.3
    press Return
    until_true runs_from next
    find_window
    sleep 0.5
    finish
    echo 'Failed checks, the automatic setting and recovery from a failed install passed.'
}

managed() {
    base 0.1.0 0.2.0 false true true false > "$root/mock/report"
    begin
    shot managed-toast
    press ctrl+u
    shot managed
    ! called 'app update-stage 0.2.0' || fail 'A managed copy downloaded an update'
    press Escape
    finish
    echo 'Managed installs passed.'
}

long_notes() {
    base 0.1.0 0.2.0 true false true false > "$root/mock/report"
    jq '.latest = "10.24.108" | .notes = ([range(24) | "Change \(.)\nSaved artwork, launch options and per-game settings now survive a move to another drive, including games in folders with unusually long names."] | join("\n\n"))' "$root/mock/report" > "$root/mock/long"
    mv "$root/mock/long" "$root/mock/report"
    begin
    press ctrl+u
    shot long
    press End
    shot long-end
    press shift+Tab
    press Next
    press Home
    press Tab
    press Next
    shot long-page
    press Escape
    press ctrl+n
    press Escape
    finish
    echo 'Long release notes and keyboard scrolling passed.'
}

restart() {
    printf '%s\n' '#!/bin/sh' 'until test -e "$HOME/stop-game"; do sleep 0.05; done' > "$root/Long Game"
    chmod +x "$root/Long Game"
    "$real_engine" add "$root/Long Game" 'Dusk' '' ''
    base 0.1.0 0.2.0 true false true false > "$root/mock/report"
    begin
    shot ready-toast
    act play
    act updates
    shot blocked
    act up-go
    ! called 'app update-apply 0.2.0' || fail 'An update interrupted a game'
    touch "$root/stop-game"
    until_true played
    sleep 0.6
    shot ready
    touch "$root/mock/hold-update-apply"
    press Tab
    press Tab
    press Return
    until_true called 'app update-apply 0.2.0'
    shot applying
    press Escape
    act quit
    act play
    xdotool key --window "$window" alt+F4
    ! gone || fail 'The app closed during an update'
    runs_from app
    rm "$root/mock/hold-update-apply"
    until_true runs_from next
    until_true called 'next update-check local'
    find_window
    sleep 0.6
    shot restarted
    test "$(gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.GetConnectionUnixProcessID io.github.nazorashi.Nazorashi)" = "(uint32 $pid,)" || fail 'The new version does not own its name'
    act up-news
    shot restarted-news
    finish
    echo 'Blocked restart, protected install and clean restart passed.'
}

for part in ${PARTS:-current_version failures managed long_notes restart}; do "$part"; done
