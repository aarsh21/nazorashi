<img src="assets/icon.svg" width="64" height="64" alt="">

# Nazorashi

A Linux desktop launcher for native games and Windows repacks. The GTK 4 interface, library engine, FitGirl catalog and BitTorrent client are written in [Blood](https://github.com/anomalyco/blood). Nazorashi is an independent project.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/dark-library.png">
  <img src="docs/light-library.png" alt="Nazorashi’s Linux library on first launch, with Add game, Install and Discover">
</picture>

[Build on Linux](#build-on-linux) · [Install a package](#installing-a-packaged-build) · [Launch options](#per-game-launch-options) · [Uninstall a game](#removing-and-uninstalling-games)

## Install for your user

On x86-64 Linux with GTK 4.16+, libadwaita 1.6+, glibc 2.36+, curl, GNU Make, tar and coreutils, run the following command as your desktop user.

```sh
curl -fsSL https://github.com/aarsh21/nazorashi/releases/latest/download/install.sh | sh
```

The [installer](packaging/install.sh.in) verifies the archive against its embedded SHA-256 checksum and installs under `~/.local`. Open **Nazorashi** from the app menu or run `~/.local/bin/nazorashi`. If you installed version 0.1.0 this way, run the command once more to get automatic updates. For Arch and Debian, see [packaged builds](#installing-a-packaged-build).

To remove a personal installation, close Nazorashi, extract the Linux archive from the [release page](https://github.com/aarsh21/nazorashi/releases/latest) and run `make uninstall` from the extracted folder. This keeps your games, settings, library and saved backups. Remove any per-game desktop shortcuts before uninstalling if you no longer need them.

## Find games already installed

Open the library to see how many games Nazorashi found on this computer. Press **Ctrl+I** to review matches and choose which ones to import. Scans run locally and never launch a game. Already imported games are filtered out.

Nazorashi reads local Steam, GOG, Heroic, Legendary and Lutris records, game shortcuts, Wine and Bottles prefixes, common game and ROM folders, and known game libraries on mounted drives. It limits scan depth and returns up to 512 matches at a time. After importing a batch, scan again to see the next matches.

Steam games come in with their app ID and the cover and wide artwork Steam already keeps on disk. **Play** starts them through the installed Steam client (native, Flatpak or Snap), so Proton and your saves are the ones Steam uses. Playtime and **Stop** follow the game and leave Steam running. If you choose a runner or set launch options for a game, or Steam isn’t installed, the game starts directly. A Windows game started that way uses a separate Wine prefix under `$XDG_DATA_HOME/nazorashi/prefixes/steam-APPID`, which doesn’t contain the saves in Steam’s own prefix. Other Compatibility switches don’t apply to games started through Steam. Steam runtime tools are excluded from discovery.

**Look beyond game folders** is on by default. It checks nearby installs, visible folders under your home directory and local drives for signs of games such as matching Unity data folders, Godot packs and Unreal shipping binaries. The review list shows why a game matched and leaves **Possible game** entries unchecked. The wider search skips hidden folders, symbolic links, source repositories and common system folders. It limits its work to 6,144 folders, 98,304 entries and ten levels per scan.

Use **Where to look** to switch off the wider search, include a folder on another drive or turn off startup scans. Press **F5** to refresh the library after connecting a drive. A game with an unusual location or executable name can be missed. Use **Add game** to select its executable directly.

## Settings

Press **Ctrl+,** or choose the gear to pick a light or dark theme, cover size, where to look for games, a default Windows runner, download limits and update choices. Changes save as you make them, in `$XDG_DATA_HOME/nazorashi/settings.json`. **When a game starts** can hide Nazorashi until the game ends.

## Updates and release notes

Press **Ctrl+U** to see what changed, check now or turn off automatic updates. The default is to check GitHub for stable releases every 12 hours while the app is in use. Set `NAZORASHI_OFFLINE=1` to skip background checks. Manual checks still work.

Personal installs in `~/.local` download updates in the background. Choose **Restart to update** when you’re ready. Finish playing or installing and pause active downloads first. Nazorashi verifies the archive against GitHub’s SHA-256 digest, checks system libraries and tests the new engine before switching the program directory atomically. Each previous build stays in `~/.local/lib/.nazorashi-previous-VERSION`. You can remove older backup folders after verifying that the new version works. Games and settings live separately.

System packages and custom locations get release notifications. Update them with the same method you used to install them.

## Download and install a game

1. Open **Discover** and search FitGirl or choose **Latest repacks**. Use the arrows to browse more results. Switch to Steam for cover art, genres, descriptions and screenshots.
2. Choose **Download…** to see the destination. The folder button lets you choose another drive. **Choose files…** reads the file list first, so you can leave parts out. Confirming starts a peer-to-peer transfer with [btorrent](https://github.com/nexxeln/btorrent). Only download files you have permission to use. Peers can see your IP address and receive pieces from you.
3. The bottom of the window shows the transfer across all tabs. You can pause and resume it. Closing the app pauses it. Dismissing a paused transfer leaves files on disk. Starting the same download in the same folder rechecks existing files. Open **Downloads** to reorder, remove or edit what’s waiting, or choose **Add link…** to save a file from a direct HTTPS link.
4. Choose **Review installer** when the transfer finishes. Select the setup program and choose **Install** only if you trust it. When setup closes, the game is added to your library. Nothing you download runs automatically.

The desktop runs one transfer at a time unless you allow up to four in **Downloads** settings, where you can also limit the speed of each transfer. Limits apply when a transfer starts or resumes. After you add a game from a reviewed download, **Clean up installer…** offers to move its installer folder to Trash. If a scan finds no installer, the download remains in the queue. Cleanup reminders survive restarts until you dismiss them or move the installer to Trash. The app never deletes a download on its own. Torrents use the magnet info hash and DHT for peer discovery. Availability depends on reachable peers and UDP connectivity. If no metadata arrives within a minute, try again when peers are available. It stops sharing when the transfer finishes. By default, files go under the desktop Downloads folder in `Nazorashi/<release>`. The queue is recorded in `$XDG_DATA_HOME/nazorashi/download.json` and its settings in `download-settings.json` beside it.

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
(cd dist && sha256sum -c nazorashi_0.2.1-1_amd64.deb.sha256) &&
  sudo apt install ./dist/nazorashi_0.2.1-1_amd64.deb
```

On Arch Linux, verify and install the local package from the project root.

```sh
(cd dist && sha256sum -c nazorashi-0.2.1-1-x86_64.pkg.tar.zst.sha256) &&
  sudo pacman -U dist/nazorashi-0.2.1-1-x86_64.pkg.tar.zst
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
| Open game menu | Shift+F10 |
| Import games | Ctrl+I |
| Updates and release notes | Ctrl+U |
| Settings | Ctrl+, then Esc to go back |
| Edit collections | Ctrl+L |
| Back up or restore saves | Ctrl+B |
| Choose an installer | Ctrl+O |
| Library, Install, Discover | Ctrl+1, Ctrl+2, Ctrl+3 |
| Refresh | F5 |
| Downloads | Ctrl+J |
| Game page, or Steam details in Discover | Alt+Enter, then Esc to go back |
| Screenshots | Left and Right to step, + and - to zoom, arrow keys to pan while zoomed |
| Quit | Ctrl+Q |

## Using the launcher

- For an installed game, select the Linux executable or Windows game executable. Give it a title and optionally choose local cover art.
- For a local repack, keep setup.exe beside the required BIN files. Select **Install**. Installers in Downloads are listed when the page opens, or choose a file or another folder. The scanner also finds setup names such as setup_game.exe or setup-part1.exe, and skips redistributable and uninstaller helpers. The app remembers the last scanned folder. File counts and sizes come from the local directory. The app warns about partial downloads and gaps in numbered files. This check cannot verify file contents.
- Select an installer and use **Find cover** to match the game on Steam, or choose **Match an installer** on a Discover result. An ambiguous match lets you choose from the scanned files.
- Choose **Install** and follow the setup window. Each game gets its own Wine prefix under `$XDG_DATA_HOME/nazorashi/prefixes`, and running the same installer again reuses it. A prefix is a directory containing a Windows environment. It is not a security sandbox. When setup closes, the game appears in your library with **Play** ready. Nazorashi asks which program starts the game only when several could. To use another prefix, open **Advanced** first.
- Discover sends searches only to the selected source and fetches artwork from its image servers. Find cover in Install and Look up title and cover in Library use Steam.
- Covers and wide artwork arrive by themselves. For a game without them, Nazorashi asks Steam by its Steam ID, or sends its title and accepts only an exact match. The titles in the import list are sent too when you open it. File paths, playtime and your account are never sent. Turn off **Covers and details from Steam** in Settings to stop this. Artwork you chose is never replaced.
- Enter in the library search plays the selected game.
- If a game doesn't start, the message gives the reason and one way forward, such as choosing an emulator.
- Choose **Details** on a game in your library to see what it is, its screenshots, playtime, size on disk and facts from Steam. The page is kept, so it opens offline later.
- On Steam, choose a genre beside the search field to narrow a search or the popular games. **View details** shows the full description, release, genres, systems, review score and screenshots. Select a screenshot to enlarge it, step through the rest and zoom in. Screenshots Steam marks as mature are left out. Nothing is fetched until you open the details.
- The FitGirl catalog contacts fitgirl-repacks.site. Cover requests go to ImageBan and are cached under `$XDG_CACHE_HOME/nazorashi/covers` or `~/.cache/nazorashi/covers`. The catalog returns one page at a time and skips entries tagged Adult. Site markup and network availability can change.
- Windows game compatibility depends on Wine, drivers and the game. Wine may need extra components for particular titles. Run Nazorashi as your regular desktop user.

Closing the window during play or installation keeps the launcher running in the background until the process exits.

## Organizing a library

- **Import games…** checks local Steam, GOG, Heroic, Legendary and Lutris files and desktop shortcuts. You can also scan a folder. Review the proposed executable before adding a game. This reads local installations only. Games that depend on store authentication may still need their own client.
- **Collections…** assigns a game to one or more collections. The filter appears when the first collection has a game. **Add to app menu** creates a desktop shortcut that uses this game’s launch settings.
- **Move game…** previews the source and destination. It supports a dedicated game folder, a standalone ROM or an AppImage. It will refuse an occupied destination or shared folder. External clients may keep their own records of where a game lives.
- **Back up saves…** copies a chosen folder to another directory or a configured rclone location such as `cloud:games/Summit`. **Restore…** first copies the current saves to `$XDG_STATE_HOME/nazorashi/save-backups` (by default `~/.local/state/nazorashi/save-backups`). Both operations are manual. They overwrite matching files and leave unrelated files in place. Use a separate destination for each game.
- **Clear downloaded artwork…** clears Discover’s cache. The covers copied into the library stay in place.

## Runners and installation

**Stop** appears while a game runs. Choose **Stop installer** for an installation that has stopped responding. Both actions ask for confirmation. Try closing the program normally first to avoid losing progress or leaving an incomplete installation.

With multiple Windows runners available, select a runner under **Advanced** before installing. The game you add afterwards remembers that choice. If no runner is set for a game, Nazorashi uses the runner in Settings, then the newest GE-Proton or Proton when `umu-run` is installed, then system Wine, then any other Wine build. A prefix that plain Wine made stays on Wine unless you choose Proton for that game. Choose the game’s `.exe` file when adding it manually.

**Compatibility…** lets each game use a different Wine build, a Proton build through `umu-run`, or an emulator you have installed. A ROM starts in an installed emulator that fits its type. If none fits, choose one here. Some emulators also require launch arguments or a core.

**Get a build** downloads Wine-GE or GE-Proton from the upstream GitHub release, checks the published digest, and extracts it with `bsdtar`. Choose **Use build** to select it. Wine-GE goes under `$XDG_DATA_HOME/lutris/runners/wine` and GE-Proton under `~/.local/share/Steam/compatibilitytools.d`. Older Wine builds may need 32-bit libraries. These builds are shared with other launchers and remain installed if you remove Nazorashi. Proton requires `umu-run` for both installation and play.

If an existing library entry points inside Steam’s `steamapps/compatdata` folder, choose a separate Wine prefix before installing components or launching the game. Nazorashi refuses to modify prefixes managed by Steam. Installer output goes to `$XDG_DATA_HOME/nazorashi/logs/installer.log` (by default `~/.local/share/nazorashi/logs/installer.log`).

Use **Windows components** to install dependencies in the selected Wine prefix with Winetricks. DXVK and VKD3D switches set DLL preferences. Install the components in the prefix before enabling them. Esync and Fsync depend on the runner. GPU selection sets `DRI_PRIME`. GameMode, MangoHud, Gamescope and CPU affinity use the corresponding installed programs. Nazorashi prepares a new or outdated Wine prefix before the first launch, without Wine’s own windows. Wine Mono and Gecko are not installed in that step. **Last launch log** shows up to 64 KiB of the last run’s output. Check logs for private information before sharing them.

Under **Install**, open **Advanced** to choose a Wine prefix or runner, enter installer arguments, prepare DirectX 9 or Visual C++ with Winetricks, or use a 2 GiB systemd user scope. The memory limit can terminate a demanding installer. Saved settings reuse your arguments and options. Check what the installer supports before using unattended flags. The launcher never runs a downloaded script to configure a game.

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

**Uninstall…** shows the exact path and asks for confirmation. Quit the game first. If Nazorashi finds a single recognized uninstaller next to the game or above a binary subfolder, it can run that program in its own folder. Windows uninstallers use the game’s selected Wine or Proton runner and prefix. Game launch options do not apply. Review the path and back up saves first. An uninstaller can permanently delete files.

If a game folder contains a configured save or local backup location, move those files and update the location before uninstalling. This check only covers locations registered with Nazorashi.

For a standalone AppImage or ROM, Nazorashi offers to move just that file to Trash. For a CUE sheet, review the disc files in your file manager. For a dedicated folder under Games, Program Files, Program Files (x86) or a Wine C: drive, the folder name must match the title or executable name. Moving the folder to Trash includes everything inside it. You can restore it with your file manager and add the game again. If Trash is unavailable, the operation stops. Nazorashi refuses ambiguous, protected or shared locations and keeps the entry on failure or if the game executable remains.

## Library and catalog

In the FitGirl search field, combine a title with `genre:action`, `min:500MB`, `max:5GB` or `size:original`. The default size is the repack. Use underscores for spaces within genre names. Filters apply to one result page at a time. Size filters omit results that lack a size. The catalog helper also accepts `details URL` for descriptions, sizes and cached images from supported hosts. The desktop gallery is available for Steam.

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
| `make smoke` | Offline discovery, updates, imports, backups, runners, shortcuts, moves, HTTPS and catalog tests |
| `make window-test` | X11 keyboard, catalog browsing, installer matching, cover persistence and launch with Xvfb and xdotool |
| `make wayland-test` | Headless Wayland desktop actions with Cage |
| `make wine-test` | Wine setup, custom prefix, launch options and uninstall under Xvfb |
| `make installer-test` | Desktop file picker, Wine setup, game registration and launch under Xvfb |
| `make transfer-test` | Isolated metadata, file selection, rate limits, pause, resume and shutdown |
| `make download-test` | Discover, a local torrent, restart, Wine setup, confirmed cleanup and explicit launch |
| `make package` | Linux archive, installer and SHA-256 checksums under `dist/` |
| `make arch-package` | Local pacman package on Arch Linux |
| `make deb-package` | Debian package using dpkg-deb |
| `sh tests/package.sh` | Extract, verify, install and remove the archive |
| `sh tests/installed-window.sh` | Desktop entry, paths with spaces, background play and relaunch |
| `sh tests/debian.sh` | Install, run and purge the Debian package in a clean Docker container |

Tests use jq and bsdtar. The isolated transfer test needs user and network namespaces, unshare and iproute2. The Wine tests cross-compile a small Blood fixture with Clang and MinGW-w64 (Arch package `mingw-w64-gcc`). They install a harmless test program into a temporary Wine prefix, launch it and check its output. No commercial game or installer is bundled.

The project takes inspiration from [Lutris](https://github.com/lutris/lutris), [Fit Launcher](https://github.com/CarrotRub/Fit-Launcher) and [Emil Kowalski's design engineering skills](https://github.com/emilkowalski/skills).
