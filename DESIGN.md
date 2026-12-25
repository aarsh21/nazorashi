# Nazorashi design rules

Nazorashi is a game library with the calm of a good developer tool: a quiet frame, dense lists, precise type, and game artwork as the hero. It keeps its own identity through the vermilion accent and the sun-and-hill mark. The window is drawn with Blood’s `ui`, and the colors, faces and sizes live in `desk/app/src/palette.blood`.

## Frame

The window is a deep neutral canvas. The current screen is one inset panel, 8 pt from the window’s top, right and bottom edges, with a radius of 10 and one hairline border. Clip content to the panel and let artwork fill it up to the rounded edge.

A 248 pt sidebar sits directly on the canvas without a border. From top to bottom it holds:

1. The mark and name.
2. A search row that opens the command palette and shows `Ctrl K` in mono.
3. Library, Add games and Settings.
4. The games, most recent first, as 30 pt rows with a radius of 6, a tiny cover, the title, and a dot while running.

Below 960 pt of window width, hide the sidebar and show the same navigation in a slim top row. Ctrl+B toggles the sidebar.

The command palette opens with Ctrl+K as a floating sheet near the top of the window, about 600 pt wide. It has one field, then matching games and actions. Arrows move, Enter runs and Escape closes.

## Color

| Role | Dark | Light |
| --- | --- | --- |
| Canvas | `0A0A0A` | `F5F5F5` |
| Panel | `141414` | `FFFFFF` |
| Raised | `1C1C1C` | |
| Ink | `EDEDED` | `171717` |
| Soft ink | `A0A0A0` | `666666` |
| Hairline | white at 9% | black at 10% |

Use vermilion only for Play, selection, a favorite’s star, switches that are on, and running state. The sun in the mark and in placeholder artwork is vermilion too. Every other main action, such as Install, Save or Try again, is ink on the panel, and so is every progress bar.

ProtonDB tiers have their own colors, used only in a small round mark. Always put the tier’s name beside the mark, so color never carries the rating alone.

| Tier | Dark | Light |
| --- | --- | --- |
| Native | `6DBB8A` | `2C7F4E` |
| Platinum | `8FC1EA` | `3F7CAE` |
| Gold | `E0AE3C` | `A97908` |
| Silver | `B3B8BF` | `7C838B` |
| Bronze | `B9794A` | `8C5126` |
| Borked | `C07FD0` | `87409A` |

## Type

| Face | Use |
| --- | --- |
| Geist Serif | Game titles and the one large heading of a screen, 40 to 72 pt. It has one weight, regular. |
| Geist | Everything else. 13 to 14 pt in controls and lists. |
| Geist Mono | Playtime, counts, dates, sizes, versions, paths and key hints. 12 to 12.5 pt. |

## Controls

Controls are 32 to 36 pt tall with a radius of 8. Play is 44 pt, the top row’s buttons in a narrow window are 30 pt, and the choices inside segments are 28 pt with a radius of 6. Do not put cards or boxes around sections inside the panel. A hairline between groups is enough. Reserve shadows for things that float, such as the command palette, dialogs and messages. Make the full target interactive and keep keyboard focus unmistakable.

There is one button, in `chrome.blood`, with four weights from `palette.blood`: Play, main, secondary with a quiet fill, and plain text. Its width follows its label. Keyboard focus draws a ring with the button set 3 pt inside it, so it shows on any fill. Focused rows get the same ring, because a fill alone looks like selection. Use the shared field, switch row, choice row, segments and `meter` instead of drawing new ones. Line text up on the 32 pt gutter and let a control’s hover fill hang outside it.

## One next action

Give one action visual priority at each step. A selected game offers Play. An empty library offers Add games. A setup file shows what will be installed and where, offers Install, then its progress, then the installed game.

A game’s page puts Play and the star first, then Edit, Game settings, Save backups and Manage as plain text. Manage holds the less common tools, one row each, with Uninstall and Remove from library last, below a hairline. After a failed start, say why between Play and those actions, with Open log beside it.

Omit actions that cannot work. If something missing blocks the main task, name it and offer a way forward. Show progress where the action started. Preserve the search, selection and scroll position across refreshes. Escape dismisses the current layer.

Lead the library and the game page with the game’s wide artwork, and keep its title and actions readable over any picture in both themes. Crossfade from one game’s artwork to the next, and keep the old picture until the new one has loaded. A game without wide artwork gets a sun and hills in its own colors. Covers are images with a title below and no container around them. Reserve space for images before they load. Keep long names readable.

Put a game’s ProtonDB tier on its own quiet line under the title, never over the cover. The game page gives it one line above the facts, with the number of reports, the confidence, and the trending tier when it differs. Only a real tier and Native get a colored mark. Pending is a word without a mark. In the library, leave the line blank for a game without a rating. On its page, say whether ProtonDB has no reports, is still being checked or couldn’t be reached. Call a Linux build Native and never give it a Proton tier. Don’t reorder the shelf while ratings are still arriving.

An empty library fills the panel with one landscape, night in the dark theme and morning in the light one. The heading, one sentence and Add games sit at the bottom left on the 32 pt gutter, straight on the picture’s quiet ground. Crop from the left and the bottom first, and take at most 12% from the sky, so the sun stays whole. Load the picture only when the library is empty, and draw the words and the button without waiting for it. If the picture can’t be read, center the same words on the plain panel. Other empty states stay plain.

## Library, adding games and settings

Import nothing unasked. Leave a possible game unticked, say why it was recognized, and keep the player’s ticks when looking again.

Say what stops an install, such as a missing part, too little space or no Wine, before Install can be pressed. Show a percentage only when the full size is known. Otherwise show the stage, the amount written and the time. When a setup stops or fails, name the step, say what was left behind and keep its path.

Install runs the setup, then adds the game by itself. Ask which program starts the game only when several could. Give each game its own Windows folder by default. Ask before anything that deletes files or could lose progress, name what is affected, and give keyboard focus to the safe choice. Keep removing a library entry separate from deleting files.

Keep settings on one page in one column of rows, with each control on the right edge. Cap the width of settings, lists and forms so a label stays near its control, and leave the rest of a wide panel empty. Save every change at once.

## Words and numbers

Use plain sentence case and short verbs. Skip slogans, tips, praise, scolding and subtitles that repeat the heading. An empty state needs a heading, at most one useful sentence and one action. An error names the step that failed and how to recover.

Show only real library and process state. Keep unknown playtime, missing artwork and unavailable details distinguishable from real values. Never show invented data. Format dates naturally, including Today and Yesterday.

## Motion

Anything the keyboard triggers is instant. Pointer actions may move for 150 to 300 ms on `ui.motion`’s springs without bounce: `LEAD`, `SWIFT`, `GLIDE` and `SETTLE`. Animate only transform and opacity, and let every movement be interrupted. Never scale from zero or ease in.

A held button darkens at once and its face sinks 1.5 pt at the sides and 1 pt at the top and bottom, while its label stays still. `ui` can’t scale a control, so don’t imitate it by resizing text. `ui` also skips an entrance when the parent appears in the same frame, so keep the parent mounted.

Give each screen one signature moment. Never delay the first frame or block a click. Run nothing while the window is idle. When the desktop turns animations off (`enable-animations` in GNOME’s settings, read at start), drop movement and keep state changes and focus.

## Review the running app

- Try an empty library, one game, hundreds of games, long titles, missing artwork and no network.
- Check wide windows and windows below 960 pt, in both themes and with reduced motion.
- Complete the main flows with only the keyboard. Test cancel, repeated actions, a missing file, missing Wine and a failed save.
- Check on Wayland and X11. Verify assistive technology separately before claiming support.
- Remove anything that competes with the next action. If a flourish slows a common task, simplify it.
