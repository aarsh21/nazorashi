#!/bin/sh
set -eu
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
export XDG_DATA_HOME="$scratch/data" XDG_STATE_HOME="$scratch/state" HOME="$scratch/Home With Spaces" PATH="$scratch/bin:$PATH" SOURCE="$PWD/dist/nazorashi-linux-$(uname -m).tar.gz"
mkdir -p "$HOME" "$scratch/bin"
cat >"$scratch/bin/curl" <<'SH'
#!/bin/sh
set -eu
case "$*" in
    *umu-launcher*) touch "$HOME/proton-requested"; exit 22 ;;
esac
while [ "$1" != -o ]; do shift; done
cp "$SOURCE" "$2"
SH
chmod +x "$scratch/bin/curl"
if SOURCE=/dev/null sh dist/install.sh >"$scratch/invalid" 2>&1; then exit 1; fi
grep -q 'verification failed' "$scratch/invalid"
test ! -e "$HOME/.local"
mkdir -p "$HOME/.local/bin"
touch "$HOME/.local/bin/nazorashi"
if sh dist/install.sh >"$scratch/taken" 2>&1; then exit 1; fi
grep -q 'Another program already uses' "$scratch/taken"
rm "$HOME/.local/bin/nazorashi"
unset NAZORASHI_OFFLINE
sh dist/install.sh
engine="$HOME/.local/bin/nazorashi-engine"
if ! "$engine" doctor | jq -e .umu >/dev/null; then test -f "$HOME/proton-requested"; fi
test "$("$engine" update-version)" = "$(build/nazorashi-engine update-version)"
"$engine" update-check local | jq -e '.fresh and .automatic and (.managed|not)' >/dev/null
"$engine" update-auto off >/dev/null
sh dist/install.sh
"$engine" update-check local | jq -e '(.fresh or .automatic or .managed)|not' >/dev/null
"$HOME/.local/bin/nazorashi-engine" list | jq -e 'length == 0'
desktop-file-validate "$HOME/.local/share/applications/io.github.nazorashi.Nazorashi.desktop"
