<img src="assets/icon.svg" width="64" height="64" alt="">

# Nazorashi

A Linux desktop launcher for native games and Windows repacks. The GTK 4 interface, library engine, FitGirl catalog and BitTorrent client are written in [Blood](https://github.com/anomalyco/blood). Nazorashi is an independent project.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/dark-library.png">
  <img src="docs/light-library.png" alt="Nazorashi’s Linux library on first launch, with Add game, Install and Discover">
</picture>

[Build on Linux](#build-on-linux) · [Install a package](#installing-a-packaged-build) · [Launch options](#per-game-launch-options) · [Uninstall a game](#removing-and-uninstalling-games)

## Download and install a game

1. Open **Discover** and search FitGirl or choose **Latest repacks**. Use the arrows to browse more results. Switch to Steam for cover art and store information.
2. Choose **Download…** to see the destination. The folder button lets you choose another drive. Confirming starts a peer-to-peer transfer with [btorrent](https://github.com/nexxeln/btorrent). Only download files you have permission to use. Peers can see your IP address and receive pieces from you.
3. The bottom of the window shows the transfer across all tabs. You can pause and resume it. Closing the app pauses it. Dismissing a paused transfer leaves files on disk. Starting the same download in the same folder rechecks existing files.
4. Choose **Review installer** when the transfer finishes. Select the setup program, check the Wine prefix and choose **Run installer** only if you trust it. When setup exits, choose the game executable and save it to your library. Nothing you download runs automatically.

The desktop handles one transfer at a time and downloads all files. It uses the magnet info hash and DHT for peer discovery. Availability depends on reachable peers and UDP connectivity. It stops sharing when the transfer finishes. By default, files go under the desktop Downloads folder in `Nazorashi/<release>`. A pending transfer is recorded in `$XDG_DATA_HOME/nazorashi/download.json`.

**Release status.** The built-in transfer client is experimental. [btorrent 0.1.0](https://github.com/nexxeln/btorrent/tree/d442a5ce63c1868b9a41815b7b968781b19eb6c7) warns against production deployment. Local installation and the game library work offline.

## Build on Linux

Use an x86-64 Linux desktop with GTK 4.16 or later, Pango, libadwaita 1.6 or later, Clang and LLD 16 or later, Git and GNU Make. Build against the development packages on distributions that split them out. Wine runs Windows programs. The catalog uses curl. Moving a game to Trash requires GLib’s `gio` tool. Opening listing pages uses xdg-utils and a browser.

On Arch Linux, install the dependencies with the following command.

```sh
sudo pacman -S --needed clang lld git make gtk4 libadwaita curl wine xdg-utils desktop-file-utils jq
```

Install both pinned Blood compilers. GTK, the library and the catalog use 0.0.22. The transfer helper needs 0.0.19. The build selects it just for that package. The dependency lock in `transfer/package.lock` pins btorrent and its TLS dependency.

```sh
curl -fsSL https://raw.githubusercontent.com/anomalyco/blood/v0.0.22/tools/install/install.sh -o install-blood.sh
echo '1ea6e84a721766502bac2cdcb22c96eb5157e161f321ef13d95f656d68ffc6cd  install-blood.sh' | sha256sum -c - &&
  sh install-blood.sh --version 0.0.22 &&
  sh install-blood.sh --version 0.0.19 --no-default
export PATH="$HOME/.blood/bin:$PATH"
```

From the project root, build and launch with the following commands.

```sh
make
./build/nazorashi
```

Run `make install` for a per-user installation under `~/.local`, including a desktop entry and icon. For a prebuilt archive, extract it and run `make install` from the extracted directory. Keep the four executables and their artwork directory together. Use `make uninstall` with the same prefix to remove the application without removing game files or settings. Packagers can set `PREFIX=/usr` and `DESTDIR` to a staging directory.

## Installing a packaged build

On Debian 13 for x86-64, verify the local build and install it with APT.

```sh
(cd dist && sha256sum -c nazorashi_0.1.0-1_amd64.deb.sha256) &&
  sudo apt install ./dist/nazorashi_0.1.0-1_amd64.deb
```

On Arch Linux, verify and install the local package from the project root.

```sh
(cd dist && sha256sum -c nazorashi-0.1.0-1-x86_64.pkg.tar.zst.sha256) &&
  sudo pacman -U dist/nazorashi-0.1.0-1-x86_64.pkg.tar.zst
```

For a per-user install from the Linux archive, check the archive before extracting it.

```sh
cd dist
sha256sum -c nazorashi-linux-x86_64.tar.gz.sha256
tar -xzf nazorashi-linux-x86_64.tar.gz
cd nazorashi-linux-x86_64
make install
```

The archive includes the four compiled executables, original illustrations, licenses, icon and desktop entry. It uses system libraries, including glibc 2.36 or later. Blood and Clang are only needed to build from source.

## Keyboard shortcuts

| Action | Shortcut |
| --- | --- |
| Search | Ctrl+F or start typing in the library |
| Select and play | Arrow keys, then Enter |
| Add or edit | Ctrl+N or Ctrl+E |
| Toggle favorite | Ctrl+D |
| Choose an installer | Ctrl+O |
| Library, Install, Discover | Ctrl+1, Ctrl+2, Ctrl+3 |
| Refresh | F5 |
| Quit | Ctrl+Q |

## Using the launcher

- For an installed game, select the Linux executable or Windows game executable. Give it a title and optionally choose local cover art.
- For a local repack, keep setup.exe beside the required BIN files. Select **Install** and choose an installer, scan Downloads or pick a folder. The scanner also finds setup names such as setup_game.exe or setup-part1.exe, and skips redistributable and uninstaller helpers. The app remembers the last scanned folder. File counts and sizes come from the local directory. The app warns about partial downloads and gaps in numbered files. This check cannot verify file contents.
- Select an installer and use **Find cover** to match the game on Steam, or choose **Match an installer** on a Discover result. An ambiguous match lets you choose from the scanned files.
- Choose a Wine prefix and run setup. A prefix is a directory containing a Windows environment. It is not a security sandbox. After setup finishes, select the game executable from the suggested files or browse for it. Review the title, cover and prefix before adding the game. The suggestions use file names and sizes, so verify which program starts the game.
- Discover sends searches only to the selected source and fetches artwork from its image servers. Find cover in Install and Look up title and cover in Library use Steam.
- The FitGirl catalog contacts fitgirl-repacks.site. Cover requests go to ImageBan and are cached under `$XDG_CACHE_HOME/nazorashi/covers` or `~/.cache/nazorashi/covers`. The catalog returns one page at a time and skips entries tagged Adult. Site markup and network availability can change.
- Windows game compatibility depends on Wine, drivers and the game. Wine may need extra components for particular titles. Run Nazorashi as your regular desktop user.

Closing the window during play or installation keeps the launcher running in the background until the process exits.

## Per-game launch options

Select a game and open **Launch options…** from its menu. You can also expand **Launch options** when adding or editing a game. Leave **Working directory** empty to start beside the game executable, or choose an existing folder. Save changes before playing.

| Options | What runs |
| --- | --- |
| `-windowed -w 1600` | The game with three arguments |
| `LANG=en_US.UTF-8 %command% -profile "Player One"` | The game with a language override and a two-word profile name |
| `gamemoderun %command% -novid` | The installed GameMode wrapper around the game, including Wine for a Windows executable |

Put environment variables first. Use `%command%` once, as a separate word, to place the launch command after a wrapper. Without it, arguments go to the game. Quote paths containing spaces. Shell operators, wildcards and variable references stay literal. Choose your Wine prefix in the game details. Only use options and wrappers you trust. The library saves them as plain text, so keep secrets out of this field.

## Removing and uninstalling games

**Remove from library…** forgets the entry, including its options and playtime. It leaves the files in place.

**Uninstall…** shows the exact path and asks for confirmation. Quit the game first. If Nazorashi finds a single recognized uninstaller next to the game or above a binary subfolder, it can run that program in its own folder with the registered Wine prefix where applicable. Game launch options do not apply. Review the path and back up saves first. An uninstaller can permanently delete files.

For a standalone AppImage, Nazorashi offers to move just that file to Trash. For a dedicated folder under Games, Program Files, Program Files (x86) or a Wine C: drive, the folder name must match the title or executable name. Moving the folder to Trash includes everything inside it. You can restore it with your file manager and add the game again. If Trash is unavailable, the operation stops. Nazorashi refuses ambiguous, protected or shared locations and keeps the entry on failure or if the game executable remains.

## Library and catalog

By default the library is stored in `~/.local/share/nazorashi/library.json` and the shared Wine prefix is in `~/.local/share/nazorashi/wineprefix`. Setting `XDG_DATA_HOME` changes the base directory. Back up the library and any prefixes that hold games or saves. The JSON file contains game paths, settings and play history. It does not contain the games themselves.

From a source build, these commands print the configured locations, list local installers and search the online catalog.

```sh
./build/nazorashi-engine doctor
./build/nazorashi-engine scan "$HOME/Downloads"
./build/nazorashi-engine inspect "$HOME/Downloads/My Game/setup.exe"
./build/nazorashi-engine candidates ""
./build/nazorashi-catalog search "game title"
./build/nazorashi-catalog search "" 2
```

The catalog accepts an empty query for recent results. The optional page number starts at 1. The last example returns the second page of recent releases. Pass a returned listing URL to `nazorashi-catalog open` to view it in a browser or to `nazorashi-catalog resolve` to print a checked magnet URI. The optional `nazorashi-catalog magnet` command explicitly opens a desktop magnet handler. Downloads inside the app use btorrent. The installed commands are in `~/.local/bin` or `/usr/bin`.

## Verification

| Command | Coverage |
| --- | --- |
| `make check` | Blood checks, lint and desktop file validation |
| `make test` | Blood unit tests |
| `make smoke` | Offline engine, launch options, uninstall, storage and catalog tests |
| `make window-test` | X11 keyboard, catalog browsing, installer matching, cover persistence and launch with Xvfb and xdotool |
| `make wayland-test` | Headless Wayland desktop actions with Cage |
| `make wine-test` | Wine setup, custom prefix, launch options and uninstall under Xvfb |
| `make installer-test` | Desktop file picker, Wine setup, game registration and launch under Xvfb |
| `make transfer-test` | Isolated loopback seeding, progress, pause, resume and shutdown |
| `make download-test` | Discover, a local torrent, app restart, Wine setup and explicit launch |
| `make package` | Linux archive and SHA-256 checksum under `dist/` |
| `make arch-package` | Local pacman package on Arch Linux |
| `make deb-package` | Debian package using dpkg-deb |
| `sh tests/package.sh` | Extract, verify, install and remove the archive |
| `sh tests/installed-window.sh` | Desktop entry, paths with spaces, background play and relaunch |
| `sh tests/debian.sh` | Install, run and purge the Debian package in a clean Docker container |

Tests use jq. The isolated transfer test needs user and network namespaces, unshare and iproute2. The Wine tests cross-compile a small Blood fixture with Clang and MinGW-w64 (Arch package `mingw-w64-gcc`). They install a harmless test program into a temporary Wine prefix, launch it and check its output. No commercial game or installer is bundled.

The project takes inspiration from [Lutris](https://github.com/lutris/lutris), [Fit Launcher](https://github.com/CarrotRub/Fit-Launcher) and [Emil Kowalski's design engineering skills](https://github.com/emilkowalski/skills).
