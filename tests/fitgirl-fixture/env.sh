: "${FITGIRL_REPO:?}"
: "${FITGIRL_ROOT:?}"
export FITGIRL_REPO FITGIRL_ROOT
export HOME="$FITGIRL_ROOT/home"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_CACHE_HOME="$HOME/.cache"
export XDG_STATE_HOME="$HOME/.local/state"
export TMPDIR="$FITGIRL_ROOT/tmp"
export NAZORASHI_BIN="$FITGIRL_ROOT/bin"
export NAZORASHI_OFFLINE=1
export PATH="$FITGIRL_ROOT/path:$FITGIRL_ROOT/bin:$PATH"
export WINEDEBUG=-all
unset WINEDLLOVERRIDES || true
