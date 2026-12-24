# nazorashi.gui

The desktop window: GTK 4 and libadwaita, called directly from Blood. No other language, no C shim.

```sh
blood test
blood build -o ../build/nazorashi
```

Needs GTK 4.16+ (for CSS custom properties), libadwaita 1.6+ and Pango (with headers' `.so` links) to build.

At run time it looks beside its own executable (`/proc/self/exe`) for:

- `nazorashi-engine`, which holds the library and runs games. Every call is an argument list, never a shell.
- `nazorashi-catalog`, which searches FitGirl, resolves magnet links and opens listings.
- `nazorashi-transfer`, which runs btorrent in a separate process.
- `art/cartridge.png`, `art/disc.png` and `art/lens.png`, the pictures for the empty library, Install and Discover.
  They load in the background. If one is missing, the brand mark takes its place.

Type is Adwaita Sans, then Inter, then the system sans. No font is bundled or loaded.

Discover also needs `curl`, found on `PATH`.

| File | Holds |
|---|---|
| `src/ffi.blood` | the C calls |
| `src/model.blood` | games, sorting, search and wording, with tests |
| `src/find.blood` | Steam addresses and answers, with tests |
| `src/discovery_data.blood` | Steam genres, details, descriptions and screenshot names, with tests |
| `src/discovery.blood` | the genre filter, the Steam details page and the screenshot viewer |
| `src/repack.blood` | FitGirl listing validation, version details and cover keys |
| `src/transfer.blood` | Download confirmation, destination and the row at the bottom of the window |
| `src/download.blood` | the download queue, its saved record, limits and helper processes, with tests |
| `src/download_view.blood` | the Downloads list, direct links, file choice and settings |
| `src/download_clean.blood` | moving a reviewed installer to Trash after its game is added |
| `src/state.blood` | the window's state, only ever borrowed between GTK calls |
| `src/art.blood` | the mark, the glow behind the chosen game and covers for games without one |
| `src/style.blood` | the style sheet: colours by job, then widgets |
| `src/view.blood` | builds the window |
| `src/look.blood` | the Discover page |
| `src/packs.blood` | installer names, sizes and matching, with tests |
| `src/install.blood` | the Install page |
| `src/recipe*.blood` | saved installer settings, argument validation and recipe editing |
| `src/runtime*.blood` | Compatibility, runner selection, component installation and launch logs |
| `src/sync.blood` | makes it show the state |
| `src/library*.blood` | import, collections, save backup, move, shortcuts and artwork storage, with tests |
| `src/act.blood` | actions, callbacks and engine runs |

## Look

Neutrals are warm and quiet so covers carry the colour. Vermilion marks the next action and the chosen game.

- The glow behind the chosen game takes its hues from that cover, at an even brightness, so text stays readable.
- A game without a cover gets a small mountain print. Its shape and palette come from the title, so it never changes.
- The empty library, Install and Discover share one layout: a picture, a heading and the next action.
- Pictures fade in once. Moving through games and tabs is never animated, and GTK's reduced motion setting is honoured.

## Install

Install lists the installers already on this computer and takes one from setup file to library entry.

- Scan Downloads or Scan folder finds setup programs. The folder is remembered in
  `$XDG_DATA_HOME/nazorashi/installer-folder` and searched again at launch, on opening the tab and on F5.
- A name comes from the setup file or its folder, without bracketed tags or a version.
- Sizes and missing data files come from `nazorashi-engine inspect`. An engine without it leaves them out.
- Find cover sends the name to Steam. Use title and cover brings the answer back to the installer.
  Match an installer does the same from Discover, and picks the installer when exactly one has that title.
- After setup, `nazorashi-engine candidates` offers the programs in the prefix that aren't in the library.
  Choosing one fills in Add game. Another file opens the picker. Nothing starts by itself.

## Discover

Discover opens on FitGirl. Switching sources preserves the query and ignores late replies. Search, Enter and Latest repacks request a catalog page. Page controls use the submitted query. F5 retries the current page. Cover files are checked in the catalog process and again by cache location in the desktop.

Download asks before resolving a magnet or joining a swarm. Each release has a dedicated destination under the chosen folder. One row shows the leading transfer across all tabs, and Ctrl+J opens the full queue. Closing the window asks every helper to stop, then waits for them to exit. On restart the queue stays paused until the user resumes. Review installer scans only the completed transfer’s folder and carries the title and artwork into Install.

Steam is available for store searches, covers and matching existing installers or library entries. It uses a fixed English and US store setting. No account or key is involved.
- Lookups go to `api.steampowered.com` and artwork comes from `shared.steamstatic.com`. Addresses are built from an
  app number and a checked file name, over HTTPS, with time and size limits.
- Games Steam marks as adults-only sexual content or frequent nudity are left out.
- Steam artwork is cached in `$XDG_CACHE_HOME/nazorashi/steam` and FitGirl artwork in `$XDG_CACHE_HOME/nazorashi/covers`. Saving a game copies its cover to
  `$XDG_DATA_HOME/nazorashi/covers`, so clearing the cache leaves the library intact.
- Details come from `IStoreBrowseService/GetItems` when the details page opens. Descriptions are read as plain headings,
  paragraphs and list items. Markup, embedded images and scripts are dropped, and length is capped.
- At most 16 screenshots marked for all ages are shown. Names are checked before they become addresses or cache files.
  Previews load with the page. Full-size images load for the open screenshot and its two neighbours, which are the only ones kept in memory.
- A result already in the library opens that game's details instead of adding it twice.

## Game details

The game menu opens Launch options in the edit dialog. The `launch` and `cwd` fields default to empty strings for older library entries. The engine validates launch syntax and prepares the command. When the working directory is blank the game starts beside its executable.

Remove from library only forgets a record. Uninstall first requests a plan from the engine. The dialog shows the target and defaults to Cancel. The engine checks the confirmation token against the current plan before starting the uninstaller or moving files to Trash. While that action runs the library disables changes to that game.

## Library

Import games asks the engine for installed games, or looks through a chosen folder, including ROMs. Games already in the library are left out. Selected games are added one at a time. Stop keeps those already added.

Collections come from the engine's library metadata. The filter appears once a game in the library belongs to one, and an empty collection disappears. Back up saves stores the save folder and the backup location, then copies. Restore names both places and defaults to Cancel. Move game shows the engine's plan before anything moves. While a game moves or its saves are copied, changes to that game are disabled and closing the window hides it until the work ends.

## Keys

Arrows and Enter on the shelf, type to search, Ctrl+F find, Ctrl+N add, Ctrl+O choose an installer,
Ctrl+D favorite, Ctrl+I import, Ctrl+L collections, Ctrl+B back up saves, Ctrl+E or F2 edit, Delete remove, F5 refresh, Ctrl+1 to Ctrl+3 switch tabs, Ctrl+Q quit.
In Discover, Enter searches, Down moves to the results and Enter uses the chosen one.
Alt+Enter opens Steam details. There, Up, Down, Page Up, Page Down, Home and End scroll, and Esc returns to the results.
In a screenshot, Left and Right step, + and - zoom, arrow keys pan while zoomed, and Esc returns to its preview.

## Closing

Closing the window while a game, installer or uninstaller runs hides it. The app leaves once that ends, so playtime is saved.
Once the window is really going, `mark_closed` is set first. Programs, pickers and pictures that finish after that
release what they hold and leave the destroyed widgets alone.
