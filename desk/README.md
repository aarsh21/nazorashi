# The Nazorashi window

This is the app’s window, written in Blood with Blood’s own GPU toolkit, `ui`. It uses the library in `engine/` and draws through Vulkan.

From the project root, `make` builds it as `build/nazorashi`. The first build downloads a pinned wgpu-native release and checks its SHA-256 checksum. To use your own copy of wgpu-native v29, give its absolute path:

```sh
make WGPU_NATIVE=/path/to/wgpu-native
```

`make` puts `libwgpu_native.so` and the `fonts` folder beside the program. Keep them together: the program looks for both in its own folder.

`app/` holds Nazorashi’s code. `pkg/` holds the `ui` packages, `image`, `abi`, `verify`, `color`, `gpu` and `motion` from Blood 0.0.24 without their tests. They are copied because a program that takes `ui` as a Blood dependency can’t use the build’s wgpu-native headers or the Wayland text-input files the build generates. Don’t edit them.
