# The Blood UI window

This is Nazorashi's window built with Blood's own GPU toolkit, `ui`. It runs beside the GTK window in `gui/` and uses the same library, settings, engine and catalog.

To build it, install Clang and unpack a [wgpu-native v29 release](https://github.com/gfx-rs/wgpu-native/releases), then run:

```sh
make desk WGPU_NATIVE=/path/to/wgpu-native
build/nazorashi-desk
```

It needs a Vulkan driver. The program finds `libwgpu_native.so` in the folder you built it with, so it can't be packaged yet.

`pkg/` holds the `ui`, `image`, `abi` and `verify` packages from Blood 0.0.22 without their tests. They are copied because a program that takes `ui` as a Blood dependency doesn't link on Linux with that version.
