#!/bin/sh
set -eu
out=$1
label=$2
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work/inner" "$work/outer/data/noarch" "$work/outer/scripts"
{
    printf '#!/bin/sh\n'
    printf 'if false; then ./mojosetup "$@"; fi\n'
    cat
} > "$work/inner/startmojo.sh"
chmod +x "$work/inner/startmojo.sh"
printf '%s\n1.0\n' "${label% (GOG.com)}" > "$work/outer/data/noarch/gameinfo"
printf '#!/bin/sh\necho "$*" > "$(dirname "$0")/played.txt"\n' > "$work/outer/data/noarch/start.sh"
chmod +x "$work/outer/data/noarch/start.sh"
head -c 200000 /dev/zero > "$work/outer/data/noarch/game.dat"
printf 'config' > "$work/outer/scripts/mojosetup_init.lua"
tar -czf "$work/inner.tgz" -C "$work/inner" .
bsdtar -c --format zip -f "$work/data.zip" -C "$work/outer" data scripts
size=$(stat -c %s "$work/inner.tgz")
cat > "$work/head" <<HEAD
#!/bin/sh
# This script was generated using Makeself 2.2.0
label="$label"
script="./startmojo.sh"
scriptargs=""
filesizes="$size"
test "\$1" = --nox11 && shift
test "\$1" = -- && shift
place=\$(mktemp -d)
trap 'rm -rf "\$place"' EXIT
offset=\`head -n 16 "\$0" | wc -c | tr -d " "\`
tail -c +\$((offset + 1)) "\$0" | head -c $size | tar -xz -C "\$place"
cd "\$place"
eval \$script \$scriptargs \$*
code=\$?
exit \$code
HEAD
test "$(wc -l < "$work/head")" = 16
cat "$work/head" "$work/inner.tgz" "$work/data.zip" > "$out"
