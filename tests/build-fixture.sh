#!/bin/sh
set -eu
out="$PWD/build/windows-test"
mkdir -p "$out"
work=$(mktemp -d "$out/objects.XXXXXX")
trap 'rm -rf -- "$work"' EXIT
(cd tests/wine-fixture && "${BLOOD:-blood}" build --dev --emit ir --target x86_64-pc-windows-msvc -o "$work/ir")
cd "$work"
clang --target=x86_64-w64-windows-gnu -Wno-override-module -c ir/*.ll
x86_64-w64-mingw32-gcc -o "$out/setup.exe" ./*.o \
    -luserenv -lws2_32 -lshell32 -lbcrypt -lntdll -ladvapi32 -lsynchronization \
    -Wl,--defsym,blood_restore_abnormal_exit=__blood_default_blood_restore_abnormal_exit \
    -Wl,--defsym,blood_restore_abnormal_exit_async=__blood_default_blood_restore_abnormal_exit_async
