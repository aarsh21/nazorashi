# Nazorashi design rules

Adapted from Open Factor’s guidance on page structure, everyday interactions, typography, touch and motion. Nazorashi owns its colors, artwork and type choices. Keep them in its shared styles. Use the native Linux theme for light and dark preferences.

## The page is the surface

Place content on the page. Group related items with aligned text, size, space and at most one hairline. Avoid outlines on controls, boxes around sections, nested fills and decorative shadows. Reserve elevation for floating controls, dialogs and menus. Keep keyboard focus unmistakable.

Let one edge-to-edge area carry the screen’s subject. In the library, lead with the selected game’s wide artwork, running up behind the header, and keep its title and actions readable over any picture in both themes. In the installer, lead with the current step. Use the player’s own titles and artwork. Covers are images with a title below, without a second container around them.

Keep a common text gutter and let selection feedback reach the edges of a row. Let layouts reflow as windows narrow or text grows. Keep names readable, offer the full value when truncated and reserve space for images and changing numbers.

## Artwork and type

Use a single object to explain an empty screen. The cartridge belongs to the library, the disc to installation and the lens to search. The three share a mountain print and translucent red details. Leave space around them and keep them crisp on both light and dark surfaces. Once the player has games, give their covers priority.

Use a clean sans serif with a restrained change of weight for titles. Keep the baseline and alignment consistent as the screen changes. Avoid handwritten headings, oversized instructional diagrams and repeated calls to action.

## One next action

Open a game’s details in place of the results, not over them. Lead with its title, then its screenshots, then the text. Reserve each screenshot’s space before it loads, and show the preview at once while the full image arrives.

Give one action visual priority at each step. A selected game offers Play. An empty library offers Add game. An installer advances from choosing a file to running setup to adding the installed game. Keep occasional actions easy to find in a quiet row or menu.

Omit actions that cannot work. If a missing prerequisite blocks the main task, name it and offer a way forward. Show progress where the action started. Preserve the current query, selection and scroll position across refreshes. Avoid modal stacks. Escape should dismiss the current layer and return focus to its trigger.

Keep active transfers visible across tabs in one quiet row. Show the game title, measured progress, speed and peer count. Offer Pause during a transfer, Resume while paused and Review installer on completion. Confirm the destination before connecting to peers. Never start an installer from a completed download without an explicit action. Keep the queue, links, file choice and limits in one Downloads dialog, where Escape steps back before it closes. Offer to clean up installer files only after the game is in the library, and name the exact folder.

## Updates

Never open an update or its notes without being asked. Announce a ready version once, in one toast, and leave a small dot on the mark until it is installed. Hold the toast while a game runs. After a version changes, offer its notes in one toast.

Keep everything about versions in one dialog. Lead with the version, then what changed, then one action: check, download, restart or open the release page. Name whatever blocks a restart and enable the action when it clears. Download in the background, but restart only when the player asks. Once an update is being installed, hold launches and closing until it succeeds or fails.

After a failure, keep the current version working, keep the reason visible and offer the step that recovers. Copies managed by the system name the package manager instead of offering a download.

## Settings

Keep settings on one page with plain text categories and one column of rows. Put each control on the right edge. Save every change at once and return the control to its old value if saving fails. Let a pointer choice of theme sweep the new look out from its preview. Switch at once for the keyboard.

## Library and installation

Install runs the setup and the game is added by itself. Ask which program starts the game only when several could fit. Give each game its own prefix, and keep the choice of another one under Advanced. Say what is happening in honest words: getting Windows ready, following the setup window, then finishing.

Show the estimated download size and available space together at confirmation. Refresh the comparison when the destination changes. Keep file selection available when a smaller download might fit.

If a saved download list cannot be read, preserve the file and tell the user where to find it. Show any limit on saving changes in Downloads until it is resolved.

Keep Stop in the same place as Play while a game runs. Ask before stopping a game or installer, explain what could be lost and give keyboard focus to the option that keeps it running.

Keep games found on the computer to one quiet count that opens the review list. Never raise a notice or import anything unasked. Reserve the count's place so its arrival moves nothing, and keep Add game first in an empty library. Leave a possible game unticked, say why each game was recognized and keep the player's ticks when looking again. Keep automatic looking and saved folders one step inside Import games.

Keep advanced controls close to the action they affect. Show the selected runner and the options that apply to that game. Keep the last launch log available without putting technical output in the main view.

For moves, restores and installer cleanup, show what will change before asking for confirmation. Preserve selections after an error. Only offer cleanup for an installer the user reviewed. Keep game saves, downloaded files and library records distinct.

## Words and numbers

Use one large name or figure to answer the screen’s main question. Keep supporting text quiet, align units with values and use tabular figures for time and changing counts. Format dates naturally, including Today and Yesterday. Use the user’s locale for numbers and plurals.

Use plain sentence case and short verbs. Skip subtitles that repeat the heading, tips, slogans, praise and scolding. An empty state needs a heading, at most one useful sentence and one action. An error should identify the failed step and how to recover. Keep technical output available on request.

Use actual library and process state. Unknown playtime, missing art and unavailable metadata must remain distinguishable from real values. Preserve entered values when a save fails. Confirm success only after persistence succeeds. Reflect edits everywhere immediately and offer undo for reversible changes. Keep removing a library entry separate from deleting game files.

## Input and motion

Use native controls, dialogs, keyboard shortcuts and accessible names. Make the full target interactive. Give drag and drop a keyboard and file chooser equivalent. Keep search, active filters and Clear easy to find. Loading results should never move focus or replace newer input.

Anything the keyboard triggers is immediate: arrow keys, typing, Enter, Escape and tab shortcuts never animate. Pointer actions and rare moments can be expressive. Give each screen one signature moment, such as artwork arriving after an import, a game page rising beneath its hero, or a new theme sweeping across the window.

Things arrive and leave with `cubic-bezier(.23,1,.32,1)` over 180–260 ms and leave a little faster. Things that move on screen use `cubic-bezier(.77,0,.175,1)` over 250 ms. Large surfaces use `cubic-bezier(.32,.72,0,1)` over 350–450 ms. A press scales to .97 over 140 ms. Keep timed progress linear. Never scale from zero or ease in.

Use one entrance per container. When several items arrive together, stagger only the first eight, with shrinking gaps and under 300 ms in total. Motion can always be interrupted, never blocks a click and never delays the first frame. Animate only transform and opacity, and run nothing while the window is idle. When animations are off, drop movement and keep state changes, focus, progress and short fades.

## Review the running app

- Try an empty library, one game, many games, long titles, missing art and an offline catalog.
- Check small and large windows, both themes, normal and enlarged text, right-to-left layout and reduced motion.
- Complete the main flows with a keyboard. Test cancel, repeated actions, a missing file, missing Wine and a failed save.
- Check on X11 and Wayland. Verify assistive technology separately before claiming support.
- Remove anything that competes with the next action. If a flourish slows a common task, simplify it.
