<img src="assets/icon.svg" width="64" height="64" alt="">

# Nazorashi

A Linux game library for native games, Windows games and local installers. The window, library engine and catalog are written in [Blood](https://github.com/anomalyco/blood), and the window is drawn with Blood’s own `ui`. Nazorashi is an independent project.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/dark-library.png">
  <img src="docs/light-library.png" alt="Nazorashi’s game library">
</picture>

[Build on Linux](#build-on-linux) · [Install a package](#installing-a-packaged-build) · [Keyboard shortcuts](#keyboard-shortcuts)

## Install for your user

You need x86-64 Linux with glibc 2.38 or later, a Wayland or X11 desktop and a Vulkan driver. The installer also uses curl, GNU Make, tar and coreutils. Run this command as your desktop user.

```sh
curl -fsSL https://github.com/aarsh21/nazorashi/releases/latest/download/install.sh | sh
```

The [installer](packaging/install.sh.in) verifies the archive against its embedded SHA-256 checksum and installs under `~/.local`. Open **Nazorashi** from the app menu or run `~/.local/bin/nazorashi`. See [updates](#updates) for new versions. For Arch and Debian, see [packaged builds](#installing-a-packaged-build).

To remove a personal installation, close Nazorashi, extract the Linux archive from the [release page](https://github.com/aarsh21/nazorashi/releases/latest) and run `make uninstall` from the extracted folder. This keeps your games, settings and library.

## Find games already installed

Open **Add games** to see the games Nazorashi found on this computer, and tick the ones to add. Scans run locally and never launch a game. Games already in your library are left out.

Nazorashi reads local Steam, GOG, Heroic, Legendary and Lutris records, game shortcuts, Wine and Bottles prefixes, common game and ROM folders, and known game libraries on mounted drives. It limits scan depth and returns up to 512 matches at a time. After adding a batch, choose **Look again** to see the next matches.

Steam games come in with their app ID and the cover and wide artwork Steam already keeps on disk. **Play** starts them through the installed Steam client (native, Flatpak or Snap), so Proton and your saves are the ones Steam uses. Playtime and **Stop** follow the game and leave Steam running. If Steam isn’t installed, the game starts directly. A Windows game started that way uses a separate Wine prefix under `$XDG_DATA_HOME/nazorashi/prefixes/steam-APPID`, which doesn’t contain the saves in Steam’s own prefix. Steam runtime tools are excluded from discovery.

The search also looks beyond game folders. It checks nearby installs, visible folders under your home directory and local drives for signs of games such as matching Unity data folders, Godot packs and Unreal shipping binaries. The list shows why a game matched and leaves **Possible game** entries unticked. The wider search skips hidden folders, symbolic links, source repositories and common system folders. It limits its work to 6,144 folders, 98,304 entries and ten levels per scan. A game with an unusual location or executable name can be missed.

## Install a game from a setup file

1. Open **Add games** and choose **From a setup file**. Nazorashi lists the setup programs in your Downloads folder. You can also enter the path to another one. Keep the setup program beside its BIN files.
2. Choose **Install** only if you trust the file, then follow the setup window. **Stop** closes a setup that is stuck.
3. When setup closes, the game joins your library. If several programs could start it, Nazorashi asks which one.

By default each game gets its own Wine prefix under `$XDG_DATA_HOME/nazorashi/prefixes`. A prefix is a folder that holds a Windows environment. It is not a security sandbox. Setup output goes to `$XDG_DATA_HOME/nazorashi/logs/installer.log`.

## Browse FitGirl and choose files

1. Open **Add games → FitGirl**. Browse the latest games or type a title and press Enter. Open a cover to see the game’s details. Browsing sends requests to the catalog and artwork hosts.
2. Choose **Review download**. BitTorrent peers can see your IP address when Nazorashi asks for the file list, even if you never start the download. During a download you may also upload pieces to others. If you have permission to download and share the game, tick the box and choose **Contact peers**.
3. Review the required files, select any optional files you want, and check the total size. Set the destination folder and download limit, then choose **Download**. Use **Pause** and **Resume** to interrupt a transfer, or **Retry** if it fails.
4. The download does not start setup. Choose **Install** only if you trust the files. A complete download does not prove the installer is safe. Wine lets it access your files.

After restarting Nazorashi, open **FitGirl** again to continue an interrupted download. Confirm permission and choose **Contact peers and resume** to reconnect.

To choose another game after a download finishes, select **Browse FitGirl**. For a paused or failed download, choose **Forget download…** and confirm. This keeps the files on disk but removes the saved progress, so you can no longer resume that download.

## Play

Select a game and choose **Play**, or press Enter. **Stop** takes its place while the game runs. Save your progress and try quitting from the game first.

Open a game to see its description, screenshots, playtime, size on disk and facts from Steam. The details are kept, so they open offline later.

Windows games use the runner chosen in Settings, unless the game has its own. With **Automatic**, Nazorashi uses the newest GE-Proton or Proton when `umu-run` is installed, then system Wine, then any other Wine build. Compatibility depends on Wine, your drivers and the game.

Sort the library by **Recent**, **Title** or **Most played**.

Covers and wide artwork arrive by themselves. Nazorashi asks Steam by the game’s Steam ID, or sends its title and accepts only an exact match. File paths, playtime and your account are never sent. Turn off **Covers and details from Steam** in Settings to stop this.

## Manage a game

Open a game to find these actions. The last three are hidden while it runs.

- **Edit** changes the title and the program that starts it.
- **Game settings** has GameMode, MangoHud and Gamescope if they are installed, the graphics card, and processor cores if `taskset` is installed. Windows games also have a runner, DXVK, VKD3D, Esync and Fsync. Proton includes DXVK and VKD3D. Wine needs them installed.
- **Save backups** copies a save folder you choose to another folder or an rclone remote. You start each backup yourself. **Restore…** replaces saves with the same name and leaves other files. It first keeps a copy of the current saves in `$XDG_STATE_HOME/nazorashi/save-backups`, by default `~/.local/state/nazorashi/save-backups`.
- **Uninstall** shows what it will do and asks first. It moves the game’s folder or file to the Trash, or runs the game’s own uninstaller if it has one. A folder can include saves, and an uninstaller’s deletions can’t be undone from Nazorashi. If the files can’t be removed safely, Nazorashi says why and leaves them.
- **Remove from library** deletes no files. It forgets the game’s playtime and settings.

## Settings

Press **Ctrl+,** to choose the theme, cover size, Steam artwork, GameMode, MangoHud, Gamescope, separate Windows folders and the default runner. Changes save as you make them, in `settings.json` beside the library.

The library is stored in `~/.local/share/nazorashi/library.json`. Setting `XDG_DATA_HOME` changes the base folder. Back up the library and any prefixes that hold games or saves. The file holds paths, settings and play history, not the games themselves.

## Updates

Nazorashi checks GitHub for new versions when it starts, at most once every 12 hours. Automatic checks are on by default. Turn them off under **Updates** in Settings, where you can also check now and read what changed. Set `NAZORASHI_OFFLINE=1` to skip automatic checks.

Personal installs in `~/.local` download updates by themselves. Choose **Restart to update** when you’re ready. Nazorashi checks the download against GitHub’s SHA-256 digest before it switches versions, and keeps the previous one in `~/.local/lib/.nazorashi-previous-VERSION`. Other installs only announce new versions. Update those with your package manager.

## Keyboard shortcuts

| Action | Shortcut |
| --- | --- |
| Library, Add games, Settings | Ctrl+1, Ctrl+2, Ctrl+, |
| Search games and actions | Ctrl+K |
| Show or hide the sidebar | Ctrl+B |
| Select and play | Arrow keys, then Enter |
| Open the selected game | Ctrl+I |
| Toggle favorite | Ctrl+D |
| Step through screenshots | Left and Right on a game page |
| Games on this computer, setup file, FitGirl | Ctrl+G, Ctrl+O, Ctrl+3 in Add games |
| Search FitGirl | Ctrl+F, then Enter |
| Move through FitGirl results and open a game | Alt+Left or Alt+Right, Up or Down, then Enter |
| Previous or next FitGirl page | Ctrl+Left or Ctrl+Right |
| Select an optional file and toggle it | Up or Down, then Ctrl+Space |
| Pause or resume a download | Ctrl+P |
| Tick a found game, add the ticked games | Space, Enter |
| Stop a running setup | Ctrl+. |
| Scroll | Page Up and Page Down |
| Back | Esc |

## Build on Linux

Use x86-64 Linux with Clang and LLD 16 or later, Git, GNU Make, curl and bsdtar, plus the development files for Wayland, libxkbcommon, libxcb, HarfBuzz, fontconfig and FreeType. Running the app needs a Vulkan driver. Windows games need Wine or Proton.

On Arch Linux, install the build tools and libraries with this command. Add the Vulkan driver for your graphics card if you don’t have one.

```sh
sudo pacman -S --needed clang lld git make curl libarchive wayland libxkbcommon libxcb harfbuzz fontconfig freetype2 glib2 vulkan-icd-loader wine xdg-utils desktop-file-utils jq
```

Install both pinned Blood compilers. The transfer helper needs 0.0.19 and everything else uses 0.0.22. The build picks the right one.

```sh
curl -fsSL https://raw.githubusercontent.com/anomalyco/blood/v0.0.22/tools/install/install.sh -o install-blood.sh
echo '1ea6e84a721766502bac2cdcb22c96eb5157e161f321ef13d95f656d68ffc6cd  install-blood.sh' | sha256sum -c - &&
  sh install-blood.sh --version 0.0.22 &&
  sh install-blood.sh --version 0.0.19 --no-default
export PATH="$HOME/.blood/bin:$PATH"
```

From the project root, build and launch the app.

```sh
make
./build/nazorashi
```

The first build downloads [wgpu-native](https://github.com/gfx-rs/wgpu-native) v29.0.1.1 and checks its SHA-256 checksum. To use your own copy, run `make WGPU_NATIVE=/absolute/path/to/wgpu-native`.

Run `make install` to install under `~/.local` with a desktop entry and icon, and `make uninstall` with the same prefix to remove the app without removing games or settings. Keep the four programs, `libwgpu_native.so` and the `fonts` folder together. Packagers can set `PREFIX=/usr` and `DESTDIR` to a staging directory.

## Installing a packaged build

On Debian 13 for x86-64, verify the local build and install it with APT.

```sh
(cd dist && sha256sum -c nazorashi_0.3.0-1_amd64.deb.sha256) &&
  sudo apt install ./dist/nazorashi_0.3.0-1_amd64.deb
```

On Arch Linux, verify and install the local package from the project root.

```sh
(cd dist && sha256sum -c nazorashi-0.3.0-1-x86_64.pkg.tar.zst.sha256) &&
  sudo pacman -U dist/nazorashi-0.3.0-1-x86_64.pkg.tar.zst
```

For a per-user install from the Linux archive, check the archive before extracting it.

```sh
cd dist
sha256sum -c nazorashi-linux-x86_64.tar.gz.sha256
tar -xzf nazorashi-linux-x86_64.tar.gz
cd nazorashi-linux-x86_64
make install
```

The archive includes the four compiled programs, `libwgpu_native.so`, fonts, licenses, icon and desktop entry. Everything else comes from the system. Blood and Clang are only needed to build from source.

## Command-line tools

The build also makes `nazorashi-engine`, which manages the library, `nazorashi-catalog`, which searches the FitGirl catalog, and `nazorashi-transfer`, an experimental BitTorrent helper.

```sh
./build/nazorashi-engine doctor
./build/nazorashi-engine scan "$HOME/Downloads"
./build/nazorashi-engine inspect "$HOME/Downloads/My Game/setup.exe"
./build/nazorashi-catalog search "game title"
```

## Verification

| Command | Coverage |
| --- | --- |
| `make check` | Blood checks, lint and desktop file validation |
| `make test` | Blood unit tests |
| `make smoke` | Offline engine and catalog tests |
| `make window-test` | Opens the installed app in a headless compositor with a software Vulkan driver |
| `make wine-test` | Wine setup, custom prefix, launch options and uninstall under Xvfb |
| `make transfer-test` | Isolated metadata, file selection, rate limits, pause, resume and shutdown |
| `make package` | Linux archive, installer and SHA-256 checksums under `dist/` |
| `make arch-package` | Local pacman package on Arch Linux |
| `make deb-package` | Debian package using dpkg-deb |
| `sh tests/package.sh` | Extract, verify, install and remove the archive |
| `sh tests/debian.sh` | Install, open and purge the Debian package in a clean Docker container |

Tests use jq and bsdtar. The window test needs cage, grim and Mesa’s software Vulkan driver. The isolated transfer test needs user and network namespaces, unshare and iproute2. The Wine tests cross-compile a small Blood fixture with Clang and MinGW-w64 (Arch package `mingw-w64-gcc`). No commercial game or installer is bundled.

The project takes inspiration from [Lutris](https://github.com/lutris/lutris) and [Emil Kowalski's design engineering skills](https://github.com/emilkowalski/skills).
