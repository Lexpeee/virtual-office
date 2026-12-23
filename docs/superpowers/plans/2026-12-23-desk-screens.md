# Desk screens: show each helper's task on its desk (plan for approval)

**Status:** waiting for your approval. Nothing here has been built.

## What you will see

Each desk that has a helper sitting at it gets a small dark screen on the desk.
The screen shows the helper's task title, and under it the current step, for
example:

```
+--------------------+
| Full-screen office |
| Editing styles.js  |
+--------------------+
```

- Busy helper: the screen is lit (green text) and shows the task and the step.
- Finished helper: the screen shows the task with "Done" in grey, until the
  helper leaves the desk.
- Empty desk: no screen, as now.
- Long text is cut short with "…" so it fits the screen. The full title stays
  in the chat log, as it is now.

## What it shows, and what it never shows

Only what the tracking script already saves: the task title (up to 80
characters, from the helper's own name) and the step (kind of work and file
name). No prompts, answers, file contents or commands. That is the same rule
as the speech bubbles.

## Choices I made (say if you want them different)

1. **Drawn in the canvas, not new pixel art.** The screen is drawn by the
   engine each frame, in a pixel-style font the size of the screen. This needs no
   new art files and can change text without redrawing the map.
   Trade-off: it is a drawn label, not a picture of a monitor, so it is less
   detailed than art would be.
2. **Only on desks with a helper seated.** Screens are not on your own desk
   and not on empty desks.
3. **Text, not a list.** The wall board you liked in the brainstorm is a
   separate, later feature. This plan does only the desk screens.

## Build steps

### 1. Pure text rule (test first)

File: `sdk/src/desks.js` (already holds desk seating logic).

- Add `screenLines(coworker)` returning `[title, status]`:
  - `title`: `coworker.task || 'Working'`, cut to 22 characters with "…".
  - `status`: the step when busy (cut to 22 characters), `'Done'` when finished.
- Test in `sdk/test/desks.test.js`:
  - a busy helper with task and step gives both lines;
  - a long title is cut to 22 characters and ends with "…";
  - a finished helper gives `'Done'`;
  - a helper with no task gives `'Working'`.

### 2. Draw the screen (engine)

File: `sdk/src/engine.js`.

- Engine gets `setScreens(list)` where `list` is `[{desk, lines, busy}]`.
- Each frame, for each entry, draw a dark rectangle the width of the desk top,
  placed on the desk, and the two lines in a small pixel font. Text colour:
  green when busy, grey when done.
- Clear the list when the desk is empty.

### 3. Connect to coworkers (index)

File: `sdk/src/index.js`.

- Where `setCoworkers` sets desks, also call `engine.setScreens` with
  `screenLines` for each seated coworker.
- Re-run on every list update, so text changes within the 2-second poll.

### 4. Check

- `npm test` and `npm run build` pass.
- In the browser, with a fake helper record set to busy: the screen shows the
  task and step; change the step and the screen updates; set it to done and it
  shows Done; remove the record and the desk is empty.

## Not in this plan

- The wall board with all tasks, progress numbers, or history.
- Sound.
- Showing anything beyond title and step.
