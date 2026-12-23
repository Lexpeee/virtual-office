# Office sound: keyboard while busy, a chime when done (plan for approval)

**Status:** waiting for your approval. Nothing here has been built.

## What you will hear

- While a helper is busy: a soft keyboard clatter, quiet, about one short tick
  every half second at that helper's desk. It fades with distance from the
  player, so only nearby desks are loud.
- When a helper finishes: one short two-note chime.
- A sound button next to the music-note button turns all of it off. It starts
  **off**, so nothing plays until you turn it on.

## Choices I made (say if you want them different)

1. **Off by default.** Browsers only play sound after you click something, and
   a clatter on every visit is annoying. The button turns it on.
2. **Made in code, no sound files.** The browser's built-in sound generator
   makes the tick and the chime. Nothing to download, nothing to license.
   Trade-off: it sounds synthetic, not like a real keyboard.
3. **Distance fade, not stereo.** Simple and enough for one room.

## Build steps

### 1. Volume rule (test first)

File: `sdk/src/desks.js`.

- `soundVolume(distanceTiles)` returns 0 at 8 or more tiles, 1 at 0, linear
  in between.
- Tests in `sdk/test/desks.test.js` for 0, 4 and 8 tiles.

### 2. Sounds (new small module)

File: `sdk/src/sound.js` (new, one job: make the tick and the chime).

- `createSound()` returns `{ tick(volume), chime(), setOn(bool), destroy() }`.
  Creates the audio context only on first `setOn(true)`.
- Tests: a fake audio context is passed in, so the test checks that nothing
  plays while off.

### 3. Connect (engine and index)

- Engine tells index which busy helpers are within 8 tiles of the player each
  frame, with their distance. That is one new return value from the frame loop,
  next to `people` and `plates`.
- Index plays a tick on a timer for each busy helper in range, and a chime when
  the announce code sees busy turn to done. The announce code already does that
  check, so the chime goes there.
- Sound button in `.po-zoom`, next to the bell, with `aria-pressed` like the bell.

### 4. Check

- Tests and build pass.
- In the browser with a busy fake helper: turn sound on, walk near and away,
  hear the tick get quieter; set it done and hear the chime once.

## Not in this plan

- Stereo, music, per-helper sounds, a volume slider.
