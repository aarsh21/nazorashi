# Nazorashi

## Blood only

The entire app uses Blood, and only Blood, for everything: the window, the library engine, the catalog, downloads and updates.

- Build the interface with Blood’s own `ui` package. The window lives in `desk/`.
- Never add GTK, libadwaita, Qt, Electron, a web view, another interface toolkit or another programming language to the app.
- Do not write new C, shaders, Python, JavaScript or shell to get around something Blood or `ui` lacks. Do it in Blood or leave it out and say so.

These parts are not Blood today. The list is complete, and nothing may be added to it.

- Shell scripts and make in `tests/`, `packaging/`, `.agents/setup`, the workflow and the `Makefile`. They build, test and install the app. The app never runs them.
- `desk/wgpu-cc`, a shell wrapper that gives Clang the wgpu-native paths during a build.
- wgpu-native, a prebuilt Rust library that ships beside the app and talks to Vulkan.
- The native code inside Blood’s own packages: the C, Objective-C, shaders and shell in `desk/pkg/`, copied unchanged from Blood. Linux uses only the C and WGSL in `desk/pkg/ui/linux`.

The app also calls system libraries through `ui` and runs installed programs such as Wine, curl and tar. Do not replace Blood code with a new outside program.

## Code

Do not write code comments. This includes inline comments, block comments, documentation comments, and commented-out code. Use clear names and small functions. Keep explanations in Markdown.

Use the project toolchain and run the relevant Blood tests after changes. Do not edit `desk/pkg/`.

## Design

Read [DESIGN.md](DESIGN.md) before changing the interface. Keep Nazorashi’s own palette, artwork and identity. Do not copy another app’s logo, name, colors or theme files.

- Put content directly on the panel. Group it with type and space. Avoid cards, boxes around sections and stacked fills.
- Lead with one game name or figure and one primary action. Give secondary actions less emphasis and hide actions that cannot work.
- Use plain sentence case. Avoid tips under headings, slogans and invented data.
- Keep frequent interactions immediate. Respect reduced motion and visible keyboard focus.
- Verify the running app in both themes, with empty and populated libraries, narrow and wide windows, enlarged text and keyboard navigation. Report any gaps in verification.
- Update [DESIGN.md](DESIGN.md) when the design rules change.
