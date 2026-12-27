# Nazorashi design rules

Nazorashi is a game library with the calm of a good developer tool: a quiet frame, dense lists, precise type, and game artwork as the hero. Keep its own palette, artwork and name. Don’t copy another app’s.

Colors, type and button styles live in `desk/app/src/palette.blood`. Shared controls live in `desk/app/src/controls.blood`, floating surfaces in `desk/app/src/overlays.blood`, the window frame in `desk/app/src/frame.blood`, and icon names in `desk/app/src/icons.blood`. Use them instead of drawing new ones.

`design_tests.blood` checks contrast on plain ground, button names and heights, the main button, the border and artwork rules, and instant keyboard selection. It can’t see overlapping labels, text over artwork that only appears at runtime or artwork that moves on a key press, so look for those yourself.

## Layout

- Put content straight on the panel, or group related rows in one bordered group. A border may group related rows or mark one object, such as a cover, the continue card, a table or an empty state. Never nest one bordered group inside another, and don’t build a panel out of cards. Use shadows for things that float.
- Never place text on artwork. Titles, labels and controls sit beside, below or above a picture; fallback artwork may carry its own generated title.
- The sidebar holds Search, Library with its count, Add games, Collections, the five most recently played games and Settings. It does not list the whole library. A narrow window reaches the same sidebar as a drawer from the top bar and with Ctrl+B.
- Every screen has the 52-point top bar: its name or breadcrumb on the left, its own actions on the right.
- Give each step one main action. Make the others quieter, and leave out actions that can’t work.
- If something missing blocks the main task, name it and offer a way forward before the player presses the button.
- Show progress where the action started. Keep the search, selection and scroll position across refreshes, and don’t reorder the shelf while ratings arrive.
- Keep titles and actions readable over any picture in both themes. Reserve space for images before they load.
- Cap the width of settings, lists and forms so a label stays near its control.

## Color and type

- Use vermilion only for Play, selection, a favorite’s star, switches that are on, running state and the sun in the artwork. Other main actions and progress bars are ink.
- Never show a color without its meaning in words.
- Use Geist Serif for game titles and a screen’s one large heading, Geist Mono for numbers, dates, paths and key hints, and Geist for the rest.
- Use the bundled Lucide icons from `assets/fonts/lucide.ttf`, named in `desk/app/src/icons.blood`. Keep them centered and sharp at 14, 16 and 18 points, including on a big screen.

## Words and data

- Use plain, short sentences in sentence case. Skip slogans, tips, praise and subtitles that repeat the heading.
- An error names the step that failed, what was left behind and how to recover.
- Never show invented data. Keep unknown playtime, missing artwork and unavailable details different from real values.
- Show a percentage only when the full size is known.

## Care with the player’s files

- Import nothing unasked. Leave a possible game unticked, say why it was recognized, and keep the player’s ticks when looking again.
- Ask before anything that deletes files or could lose progress. Name what is affected and focus the safe choice.
- Keep removing a library entry separate from deleting files.

## Motion

- Anything the keyboard triggers is instant. Pointer actions may move for 150 to 300 ms without bounce.
- Never delay the first frame, block a click or run anything while the window is idle.
- When the desktop turns animations off, drop movement but keep state changes and focus.
- `ui` can’t scale a control, so don’t imitate it by resizing text. It also skips an entrance when the parent appears in the same frame, so keep the parent mounted.

## Look at the app

Try both themes, narrow and wide windows, an empty and a large library, long titles, missing artwork, no network and only the keyboard.
