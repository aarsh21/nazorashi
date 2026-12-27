<img src="assets/icon.svg" width="64" height="64" alt="">

# Nozarashi

A Linux game library for native games, Windows games and local installers. The window, library engine and catalog are written in [Blood](https://github.com/anomalyco/blood), and the window is drawn with Blood’s own `ui`. Nozarashi is an independent project.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/dark-library.png">
  <img src="docs/light-library.png" alt="Nozarashi’s game library">
</picture>

[Build on Linux](#build-on-linux) · [Install a package](#installing-a-packaged-build) · [Keyboard shortcuts](#keyboard-shortcuts)

## Install for your user

You need x86-64 Linux with glibc 2.38 or later, a Wayland or X11 desktop and a Vulkan driver. The installer also uses curl, GNU Make, tar and coreutils. Run this command as your desktop user.

```sh
curl -fsSL https://github.com/aarsh21/nozarashi/releases/latest/download/install.sh | sh
```

The [installer](packaging/install.sh.in) verifies the archive against its embedded SHA-256 checksum and installs under `~/.local`. Open **Nozarashi** from the app menu or run `~/.local/bin/nozarashi`. See [updates](#updates) for new versions. For Arch and Debian, see [packaged builds](#installing-a-packaged-build).

To remove a personal installation, quit Nozarashi with **Ctrl+Shift+W**, extract the Linux archive from the [release page](https://github.com/aarsh21/nozarashi/releases/latest) and run `make uninstall` from the extracted folder. This keeps your games, settings and library.

## Find games already installed

Nozarashi has three ways to add games. Open **Add games** to see the pages **On this computer**, **Setup file** and **FitGirl**. The **On this computer** page lists the games Nozarashi found, and you tick the ones to add. Scans run locally and never launch a game. Games already in your library are left out.

Nozarashi reads local Steam, GOG, Heroic, Legendary and Lutris records, game shortcuts, Wine and Bottles prefixes, common game and ROM folders, and known game libraries on mounted drives. It limits scan depth and returns up to 512 matches at a time. After adding a batch, choose **Look again** to see the next matches.

Steam games come in with their app ID and the cover and wide artwork Steam already keeps on disk. **Play** starts them through the installed Steam client (native, Flatpak or Snap), so Proton and your saves are the ones Steam uses. Playtime and **Stop** follow the game and leave Steam running. If Steam isn’t installed, the game starts directly. A Windows game started that way uses a separate Wine prefix under `$XDG_DATA_HOME/nozarashi/prefixes/steam-APPID`, which doesn’t contain the saves in Steam’s own prefix. Steam runtime tools are excluded from discovery.

Epic games you installed with [Heroic](https://heroicgameslauncher.com) start through Heroic, which signs in to your Epic account and uses its own Windows folder for the game. Playtime and **Stop** follow the game and leave Heroic running. To start such a game directly instead, choose a runner in the game’s **Settings** tab or add launch options. Without Heroic, the game starts directly, and one that needs an Epic sign-in may not run. If you already played the game directly in another Windows folder, its saves stay in that folder. GOG games always start directly. Nozarashi has no sign-in of its own for Epic or GOG.

The search also looks beyond game folders. It checks nearby installs, visible folders under your home directory and local drives for signs of games such as matching Unity data folders, Godot packs and Unreal shipping binaries. The list shows why a game matched and leaves **Possible game** entries unticked. The wider search skips hidden folders, symbolic links, source repositories and common system folders. It limits its work to 6,144 folders, 98,304 entries and ten levels per scan. A game with an unusual location or executable name can be missed.

## Install a game from a setup file

This is for installers you got from the shop or publisher, such as GOG’s offline installers and ordinary Windows setup programs. Install a file only if you trust it.

1. Open **Add games** and choose **Setup file** (or press Ctrl+O in Add games). Nozarashi lists the setup files in your Downloads folder. Choose **Choose a file…** to pick another setup file in a folder window with **Home**, **Downloads** and mounted drives. Keep a setup program beside its BIN files.
2. Check the game’s title, the folder and the free space there. Open **Details** to see the setup size, then choose **Install**. Nozarashi names a part that is missing or cut short, and says when Wine isn’t installed or the game won’t fit.
3. When setup finishes, the game joins your library with **Play** ready. If several programs could start it, Nozarashi asks which one.

Whenever Nozarashi asks for a file or folder, such as a setup file, a game’s program, a save folder, a backup folder, a download folder or a new game location, it opens a window with **Home**, **Downloads** and mounted drives. Choose the file or folder there instead of typing a path; long folders have a filter to find a name.

| Setup file | What happens |
| --- | --- |
| GOG for Linux, `.sh` | Installs without questions into a folder you can change. The default is `~/Games/TITLE`. If you pick another folder, the game gets its own folder inside it. Choosing **Install** accepts the installer’s license terms. **Use its own window** shows the installer instead, so you can read them or change its options. |
| GOG for Windows, `setup_*.exe` with its `.bin` parts | Checks every part first, then opens the setup window in Wine. The game starts with the program, options and folder GOG set for it. |
| Other Windows setup programs | Opens the setup window in Wine. |

While a setup runs, you see its current stage, how much it has written and how long it has taken. A percentage appears only for Linux installers that list their full size. **Stop** closes the setup and says what it left behind and where. After a failure, Nozarashi names the step and offers the log and another try. If the installed game can’t be added to your library, you see why and can choose its program again.

If Nozarashi closes while a setup runs, the setup carries on. The next time you open Nozarashi, it waits for the setup and adds the game. If the setup was cut off too, for example by a crash, Nozarashi shows the programs it finds and asks which one starts the game, or says what was left behind and offers another try.

By default each game gets its own Wine prefix under `$XDG_DATA_HOME/nozarashi/prefixes`. A prefix is a folder that holds a Windows environment. It is not a security sandbox. Setup output goes to `$XDG_DATA_HOME/nozarashi/logs/installer.log`.

## Browse FitGirl and choose files

1. Open **Add games** and choose **FitGirl** (or press Ctrl+3). Choose **Latest**, **Popular today**, **This week**, **Top 50 this month** or **Top 150 this year**. Type a title and press Enter to search the whole catalog under Latest, or just the selected chart. The numbers are FitGirl’s ranks. They can skip because Nozarashi leaves out adult and non-game posts. Open a cover for details. Browsing sends requests to the catalog and artwork hosts.
2. On the cover’s page, choose **Download**. The **Review download** page explains that BitTorrent peers can see your IP address when Nozarashi asks for the file list, even if you never start the download. During a download you may also upload pieces to others. If you have permission to download and share the game, tick the box and choose **Continue**.
3. On the next page, choose **Change** to pick the download folder in a folder window. The page shows the game folder, total size and free space, and stops before downloading if it won’t fit. Untick any optional files you do not need. If you want a speed limit, choose it on **Downloads** (Ctrl+4). If you trust the installer, tick **Install after download and add to library**, then choose **Download**. You can untick it during the transfer. A complete download does not prove the installer is safe. Wine lets it access your files.
4. Nozarashi checks the files and available space before starting setup. It asks compatible installers to use their default options. Some still show a window or ask questions. When setup finishes, Nozarashi adds the game to your library. If several programs could start the game, choose one.

To check the installation options yourself, leave the box unticked and choose **Download**. When it finishes, choose **Review setup**, then **Install**. A setup warning also pauses automatic installation for review.

Use **Pause** and **Resume** to interrupt a transfer, or **Retry** if it fails. After restarting Nozarashi, open **Downloads**, tick the permission box and choose **Resume** or **Retry** to reconnect. Tick the install box again if you want setup to start automatically.

After a download finishes, install it with **Review setup** in **Downloads**, or choose **Forget download…** and confirm to clear it before choosing another game in **Add games** → **FitGirl**. Forgetting keeps the files on disk but removes the saved progress, so you can no longer resume that download. Paused and failed downloads also offer **Forget download…**.

## Play

Open a game and choose **Play**, or select a game in the library and press Enter. **Stop** takes the place of **Play** while the game runs. Save your progress and try quitting from the game first.

Open a game to see its description, screenshots, playtime, Steam review score and facts from Steam. The text and screenshots are kept on disk, so they open again offline. Saved details show at once, even after a week, and refresh in the background without moving the page. **Try again** asks Steam again even when a missing game is remembered.

Windows games use the runner chosen in **Settings → Windows games**, unless the game has its own. With **Automatic**, Nozarashi uses the newest GE-Proton or Proton when `umu-run` is installed, then system Wine, then any other Wine build. Compatibility depends on Wine, your drivers and the game.

Sort the library by **Recent**, **Title**, **Most played** or **Rating**.

To group games, create a collection with **New collection** in the sidebar, or open a game and choose **Add** under **Collections**. A game can be in several. Your collections appear in the sidebar, where choosing one shows only its games.

Windows games with a Steam ID show how well they run on Linux under the cover: **Runs perfectly**, **Runs well**, **Minor problems**, **Often crashes** or **Doesn't run**. **Not rated yet** means ProtonDB has too few reports. Linux games show **Made for Linux**. **Player tips** on the **Fix a problem** tab opens the ProtonDB reports in your browser.

Ratings arrive in the background, at most two at a time, so a library of several hundred games can take a few minutes the first time. They are kept for a week, and missing or pending ones for three days. Older ones still show when you’re offline.

Covers and wide artwork arrive by themselves. Nozarashi asks Steam by the game’s Steam ID, or sends its title and accepts only an exact match. File paths, playtime and your account are never sent.

After the covers have loaded, Nozarashi quietly fetches Steam details and small screenshots for every library game with a Steam ID, most recently played first, and the first large screenshot for the 12 most recently played. A game you open jumps ahead of this queue, and wide pictures for its neighbours in the grid are loaded before you move to them. The cache is kept for offline use, and at most 192 decoded pictures and 48 MB of decoded pixels stay in memory with their GPU images freed when they leave. After a few connection failures it waits 1, 5, then 15 minutes before trying again; a game Steam doesn't know or a missing screenshot waits on its own without holding up the others. It becomes idle when the queue is done.

Turn off **Covers and descriptions** in **Settings → Privacy** to stop all of this; nothing is sent to Steam. Ratings send only the Steam IDs of your Windows games to ProtonDB. Turn off **How well games run on Linux** to stop that and hide them. If you had already turned **Covers and descriptions** off, ratings start off too.

## Manage a game

Open a game to see four tabs: **Overview**, **Saves**, **Settings** and **Fix a problem**. While the game runs, **Move to another drive…** and **Uninstall…** are disabled.

- **Overview** shows the description, screenshots, playtime, last played time, Steam review score and facts from Steam. The **•••** menu beside Play holds the other actions:
  - **Edit title and program** changes the title, the program that starts it and its launch options. Write launch options as `NAME=value %command% -argument`: variables first, then `%command%` for the game, then its arguments. A wrapper program can go before `%command%`. You can leave `%command%` out when there is no wrapper. Use quotes around spaces. Nothing passes through a shell, so `$HOME` and `*` stay as written. Games that Steam starts keep their launch options in Steam.
  - **Open game folder** opens the game’s folder.
  - **Add to app menu** adds an entry that starts the game without opening Nozarashi.
  - **Move to another drive…** shows both locations, the size and the free space before it moves anything. On another drive it copies the game first and deletes the original once the copy is complete. If the move is interrupted, the game still starts. Nozarashi removes the partial copy the next time it starts or moves a game to another drive. It leaves the copy alone, and tells you where it is, if the folder holds anything Nozarashi didn’t copy. The game must be an AppImage, a single ROM, or in a folder named after it inside a folder called `Games`.
  - **Uninstall…** shows what it will do and asks first. It moves the game’s folder or file to the Trash, or runs the game’s own uninstaller if it has one. A folder can include saves, and an uninstaller’s deletions can’t be undone from Nozarashi. If the files can’t be removed safely, Nozarashi says why and leaves them.
  - **Remove from library…** deletes no files. It forgets the game’s playtime and settings.
- **Saves** copies a save folder you choose to another folder or an rclone remote. **Restore from backup…** replaces saves with the same name and leaves other files. It first keeps a copy of the current saves in `$XDG_STATE_HOME/nozarashi/save-backups`, by default `~/.local/state/nozarashi/save-backups`. If the backup already has saves this computer didn’t copy, Nozarashi asks whether to use the backup or this computer’s saves, and keeps a copy of whichever saves it replaces in the same folder. Backup folders never overlap a game’s folder or save folder.
  - **Back up after every session** does this by itself. It gets newer saves before the game starts and backs up after it ends, so the same remote can serve several computers. If the saves here and the backup both changed, or the backup can’t be reached, Nozarashi copies nothing and the game’s page says so.
- **Settings** has **Boost performance** (GameMode), **Show frame rate and temperatures** (MangoHud) and **Fix the wrong size or screen** (Gamescope) if they are installed, the graphics card, and processor cores if `taskset` is installed. **Advanced** holds the compatibility tool (runner), DXVK, VKD3D, Esync, Fsync and launch options. Proton includes DXVK and VKD3D. Wine needs them installed.
- **Fix a problem** holds **It doesn’t start**, which can try another compatibility tool, **It says a file is missing** and **Text is missing or unreadable**, which install Windows components with winetricks (Visual C++, DirectX 9, .NET 4.8 and fonts), **The picture is the wrong size or on the wrong screen**, **It’s slow or stutters**, and **Something else** with **Open report**, **Copy report** and **Player tips**. After a failed start, Nozarashi says in plain words that the game didn’t start. On its page you see the last error line under **Fix a problem**; elsewhere, choose **See why** to open it. **Open report** shows the end of what the game printed the last time it ran. There you can choose **Copy report** for the last 64 KB or **Open log folder**.

## Settings

Press **Ctrl+,** to open Settings. The pages are **General**, **Playing**, **Windows games**, **Privacy** and **Updates**. **General** has the theme, cover size, Big screen and keeping Nozarashi running when the window closes. **Playing** has **Boost performance**, **Show frame rate and temperatures**, what happens when a game starts, **Show friends what I'm playing** and, under **Advanced**, **Give every game a screen of its own**. **Windows games** installs and updates Windows support and, under **Advanced**, sets the default compatibility tool and **Keep each game's Windows files separate**. **Privacy** has **Covers and descriptions** and **How well games run on Linux**. **Updates** checks for new versions and holds the version, library file and artwork folder under **Advanced**. The download speed limit lives on **Downloads** (Ctrl+4). Changes save as you make them, in `settings.json` beside the library.

The library is stored in `~/.local/share/nozarashi/library.json`. Setting `XDG_DATA_HOME` changes the base folder. Back up the library and any prefixes that hold games or saves. The file holds paths, settings and play history, not the games themselves.

### Close the window or quit

Closing the window or pressing **Ctrl+Q** keeps Nozarashi running by default. Downloads, playtime and Discord activity continue. Choose **Show Nozarashi** in the system tray or open Nozarashi again from your app menu to return to the same window. Desktops without a tray can still reopen it from the app menu. Without a D-Bus session, closing the window quits instead.

To quit, press **Ctrl+Shift+W**, choose **Quit** in the tray, or search for **Quit Nozarashi** with **Ctrl+K**. In **Settings → General**, you can turn off **Keep running when I close the window**. In **Settings → Playing**, you can choose whether Nozarashi closes its window when a game starts.

### Share your game on Discord

Discord Rich Presence is off by default. Open the Discord desktop app and turn on **Settings → Playing → Show friends what I'm playing** in Nozarashi. The switch shows whether Discord is connected and which game you’re sharing.

Nozarashi sends the game title and session start time to the local Discord client. If several games are running, it shows the most recently started one. It clears activity when the last game ends, you turn sharing off or you quit. Browsing the library stays private. Discord’s activity privacy settings control who sees your game.

### Get GE-Proton

If you have no Wine or Proton, open **Settings → Windows games** and choose **Get it ready**. Nozarashi downloads umu-launcher and the latest GE-Proton from GitHub, checks them against the published checksums and unpacks GE-Proton into `~/.local/share/Steam/compatibilitytools.d`. This needs curl and bsdtar. You can stop the download, or close Nozarashi, and choose **Continue** later.

Proton games outside Steam need [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher). The personal installer reuses `umu-run` from your PATH, standard system folders or `~/.local/bin`. If it’s missing, Nozarashi downloads a checksum-verified copy into its own data folder. This copy needs Python 3. A game that needs the helper will try to install it before launching. Set `NOZARASHI_OFFLINE=1` to skip automatic helper downloads. The first Proton launch may also download a Steam runtime.

You can install the helper separately in **Settings → Windows games** or from a game’s **Fix a problem** tab. If no runner is available, choose **Get ready to play** on the game or setup screen. This also installs the helper. New Windows folder imports use their own Windows folder by default unless they already have one. Existing games keep their original folders and saves.

### Limit the download speed

Open **Downloads** (Ctrl+4) and choose the speed limit in the top bar: **No limit**, 1, 5 or 20 MB/s, or **Custom…** for a limit from 0.01 to 10000 MB/s. The default is **No limit**. A new limit applies within a second, also to a download that is already running, and keeps what has arrived.

A launcher update and a GE-Proton download share the limit when they run together. Covers, screenshots and game details share a separate allowance of the same size, so they can briefly add to a running download. The limit is an average. Curl sends data in bursts of about one second. The small requests for release information and ProtonDB ratings aren’t limited.

## Updates

Nozarashi checks GitHub for new versions when it starts, at most once every 12 hours. Automatic checks are on by default. Turn them off under **Settings → Updates**, where you can also check now and read what changed. Set `NOZARASHI_OFFLINE=1` to skip automatic checks.

Personal installs in `~/.local` download updates by themselves. **Updates** shows the progress and lets you stop. An interrupted download continues from where it stopped, by itself the next time Nozarashi starts if automatic updates are on. Choose **Restart to update** when you’re ready. Nozarashi checks the download against GitHub’s SHA-256 digest and the maker’s signature before it switches versions, and keeps the previous one in `~/.local/lib/.nozarashi-previous-VERSION`. Other installs only announce new versions. Update those with your package manager.

Installed copies up to 0.6.0 reject any release published under the new repository name because they compare the full download address. If you have one of those versions, run the [install command](#install-for-your-user) once to switch to a version that updates normally.

## Controller and big screen

A connected controller works while the Nozarashi window has focus. **Big screen** makes everything larger for a television. Turn it on in **Settings → General**, from the sidebar, with Ctrl+Shift+B or with Select on the controller.

| Action | Xbox-style button |
| --- | --- |
| Move | D-pad or left stick |
| Choose | A |
| Back | B |
| Toggle favorite | X |
| Open the selected game | Y |
| Previous or next tab | LB or RB |
| Scroll a page | LT or RT |
| Search games and actions | Start |
| Big screen | Select |

Text still needs a keyboard.

## Screen readers and other languages

Screen readers that use AT-SPI, such as Orca, can read and operate the window. Nozarashi connects to them only while one is running.

On Wayland you can type Chinese, Japanese and Korean through an input method such as Fcitx 5. The characters need an installed font: Noto CJK, Source Han, WenQuanYi or Droid Sans Fallback. Nozarashi’s own text is in English.

## Keyboard shortcuts

| Action | Shortcut |
| --- | --- |
| Library, Add games, FitGirl, Downloads, Settings | Ctrl+1, Ctrl+2, Ctrl+3, Ctrl+4, Ctrl+, |
| Search games and actions | Ctrl+K |
| Close the window, quit Nozarashi | Ctrl+Q, Ctrl+Shift+W |
| Show or hide the sidebar | Ctrl+B |
| Turn big screen on or off | Ctrl+Shift+B |
| Select and play | Arrow keys, then Enter |
| Open the selected game | Ctrl+I |
| Toggle favorite | Ctrl+D |
| Step through screenshots | Left and Right on a game’s Overview tab |
| Games on this computer, setup file | Ctrl+G, Ctrl+O in Add games |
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

Use x86-64 Linux with Clang and LLD 16 or later, Git, GNU Make, curl and bsdtar, plus pkg-config, wayland-protocols and the development files for Wayland, libxkbcommon, libxcb, HarfBuzz, fontconfig and FreeType. Running the app needs a Vulkan driver. Windows games need Wine or Proton.

On Arch Linux, install the build tools and libraries with this command. Add the Vulkan driver for your graphics card if you don’t have one.

```sh
sudo pacman -S --needed clang lld git make pkgconf curl libarchive wayland wayland-protocols libxkbcommon libxcb harfbuzz fontconfig freetype2 glib2 vulkan-icd-loader wine xdg-utils desktop-file-utils jq
```

Install both pinned Blood compilers. The transfer helper needs 0.0.19 and everything else uses 0.0.24. The build picks the right one.

```sh
curl -fsSL https://raw.githubusercontent.com/anomalyco/blood/v0.0.24/tools/install/install.sh -o install-blood.sh
echo '274a4dcb8b763c0f565110f77aa764f26b1d46dd071cbed569ecf195ede8adb3  install-blood.sh' | sha256sum -c - &&
  sh install-blood.sh --version 0.0.24 &&
  sh install-blood.sh --version 0.0.19 --no-default
export PATH="$HOME/.blood/bin:$PATH"
```

From the project root, build and launch the app.

```sh
make
./build/nozarashi
```

The first build downloads [wgpu-native](https://github.com/gfx-rs/wgpu-native) v29.0.1.1 and checks its SHA-256 checksum. To use your own copy, run `make WGPU_NATIVE=/absolute/path/to/wgpu-native`.

Run `make install` to install under `~/.local` with a desktop entry and icon, and `make uninstall` with the same prefix to remove the app without removing games or settings. Keep the four programs, `libwgpu_native.so`, and the `fonts` and `pictures` folders together. Packagers can set `PREFIX=/usr` and `DESTDIR` to a staging directory.

## Installing a packaged build

On Debian 13 for x86-64, verify the local build and install it with APT.

```sh
(cd dist && sha256sum -c nozarashi_0.6.0-1_amd64.deb.sha256) &&
  sudo apt install ./dist/nozarashi_0.6.0-1_amd64.deb
```

On Arch Linux, verify and install the local package from the project root.

```sh
(cd dist && sha256sum -c nozarashi-0.6.0-1-x86_64.pkg.tar.zst.sha256) &&
  sudo pacman -U dist/nozarashi-0.6.0-1-x86_64.pkg.tar.zst
```

For a per-user install from the Linux archive, check the archive before extracting it.

```sh
cd dist
sha256sum -c nozarashi-linux-x86_64.tar.gz.sha256
tar -xzf nozarashi-linux-x86_64.tar.gz
cd nozarashi-linux-x86_64
make install
```

The archive includes the four compiled programs, `libwgpu_native.so`, fonts, pictures, licenses, icon and desktop entry. Everything else comes from the system. Blood and Clang are only needed to build from source.

## Publishing a release

Every release needs a signature, because Nozarashi refuses an update without one. Run `make package`, then `make sign` with the signing key in `NAZORASHI_SIGNING_KEY`. Upload `nozarashi-linux-x86_64.tar.gz.sig` beside the archive. Keep a private copy of the key: without it, installed copies can’t accept any later update. The install script checks only the SHA-256 checksum.

## Command-line tools

The build also makes `nozarashi-engine`, which manages the library, `nozarashi-catalog`, which searches the FitGirl catalog, and `nozarashi-transfer`, an experimental BitTorrent helper.

```sh
./build/nozarashi-engine doctor
./build/nozarashi-engine runner-install umu
./build/nozarashi-engine runner-install ge-proton
./build/nozarashi-engine scan "$HOME/Downloads"
./build/nozarashi-engine inspect "$HOME/Downloads/My Game/setup.exe"
./build/nozarashi-engine install "$HOME/Downloads/my_game.sh" "" '{"folder":"'"$HOME"'/Games/My Game"}'
./build/nozarashi-catalog search "game title"
```

## Verification

| Command | Coverage |
| --- | --- |
| `make check` | Project rules (`tests/rules`), Blood checks, lint and desktop file validation |
| `make test` | Blood unit tests, and design tests that draw the main screens without a window |
| `make smoke` | Offline engine and catalog tests |
| `make window-test` | Opens the installed app in a headless compositor with a software Vulkan driver, runs six games at once and checks that the window stays idle, then checks on X11 that a finished setup’s game is added at once |
| `make wine-test` | Wine setup, custom prefix, launch options and uninstall under Xvfb |
| `make transfer-test` | Isolated metadata, file selection, rate limits, pause, resume and shutdown |
| `make package` | Linux archive, installer and SHA-256 checksums under `dist/` |
| `make arch-package` | Local pacman package on Arch Linux |
| `make deb-package` | Debian package using dpkg-deb |
| `sh tests/package.sh` | Extract, verify, install and remove the archive |
| `sh tests/debian.sh` | Install, open and purge the Debian package in a clean Docker container |

Tests use jq and bsdtar. The window test needs cage, grim, wtype, Xwayland and Mesa’s software Vulkan driver. The isolated transfer test needs user and network namespaces, unshare and iproute2. The Wine tests cross-compile a small Blood fixture with Clang and MinGW-w64 (Arch package `mingw-w64-gcc`). No commercial game or installer is bundled. `tests/linux-setup.sh` builds a small stand-in for a GOG Linux installer. It has the same outer layout and options, but it doesn’t contain MojoSetup, so it can’t prove that a real GOG file installs.

The project takes inspiration from [Lutris](https://github.com/lutris/lutris) and [Emil Kowalski's design engineering skills](https://github.com/emilkowalski/skills). The two landscapes in the empty library were made with OpenAI’s image model through Codex.

## License

Nozarashi is released under the [MIT License](LICENSE). The fonts, libraries and other work it includes keep their own licenses, listed in [packaging/notices](packaging/notices).
