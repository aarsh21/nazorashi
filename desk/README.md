# The Nazorashi window

This is the app’s window, written in Blood with Blood’s own GPU toolkit, `ui`. It uses the library in `engine/` and draws through Vulkan.

From the project root, `make` builds it as `build/nazorashi`. The first build downloads a pinned wgpu-native release and checks its SHA-256 checksum. To use your own copy of wgpu-native v29, give its absolute path:

```sh
make WGPU_NATIVE=/path/to/wgpu-native
```

`make` puts `libwgpu_native.so` and the `fonts` folder beside the program. Keep them together: the program looks for both in its own folder.

`app/` holds Nazorashi’s code. `pkg/` holds the `ui`, `image`, `abi` and `verify` packages from Blood 0.0.22 without their tests. They are copied because a program that takes `ui` as a Blood dependency doesn’t link on Linux with that version. Don’t edit them.
