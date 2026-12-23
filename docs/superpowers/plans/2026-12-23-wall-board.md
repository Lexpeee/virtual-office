# Wall board: every helper's task and progress (plan for approval)

**Status:** waiting for your approval. Nothing here has been built.

## What you will get

A board on the office wall (the back wall of the studio, where the bookshelf
and clock are now) listing every helper that is busy or finished recently:

```
+----------------------------------+
| HELPERS                          |
| ● Full-screen office   Editing…  |
| ● Dot check            Reading…  |
| ✓ Test bubbles         Done      |
+----------------------------------+
```

- One row per helper. Busy rows first, then finished ones, newest first.
- A busy row shows the task title and the current step, cut to fit.
- Finished rows stay until the helper leaves (10 minutes, as now).
- At most 5 rows; the rest show as "+ N more".

## Choices I made (say if you want them different)

1. **A drawn board, not a web panel.** It sits in the map, so you see it as
   you walk past. The side panel already lists helpers in text; the wall board
   is the picture version. Trade-off: five rows is the most that fit on a
   wall-sized board, so more helpers than that are summarised.
2. **Same data as the desk screens.** Task and step only, from the tracking
   script. Nothing new is saved, and no prompts, answers or file contents.
3. **Read-only.** Clicking it does nothing in this plan.

## Build steps

### 1. Row text (test first)

File: `sdk/src/desks.js` (next to `screenLines`).

- `boardRows(coworkers)` returns up to 5 rows `{ title, status, busy }`,
  busy first, plus `more` (the number left out).
- Reuse `screenLines` for the text so the cut-off rule is the same.
- Tests in `sdk/test/desks.test.js`: busy before finished; at most 5 rows;
  `more` counts the rest.

### 2. Draw the board (engine)

File: `sdk/src/engine.js`.

- `setBoard(rows, more)`; drawn each frame at a fixed spot on the studio wall,
  as a dark panel with the same pixel font as the desk screens.
- Drawn in the scenery pass (like desk screens) so characters walk in front of it.
- Needs one wall tile free. Pick it in `models/office/draw.lua` only if the
  studio wall has no free space; otherwise place it over the existing wall art.

### 3. Connect (index)

File: `sdk/src/index.js`. Call `engine.setBoard` where the desk screens are
set, on every list update.

### 4. Check

- Tests and build pass.
- In the browser with three fake helper records (busy, busy, done): rows
  show in order; a fourth and fifth row fit; a sixth shows "+ 1 more".

## Not in this plan

- Clicking a row, history, progress numbers, sorting by anything but state.
