# Finished helpers leave the office at once (plan for approval)

**Status:** waiting for your approval. Nothing here has been built.

## What you will see

Today a helper that has finished stays in the office for 10 minutes, shown as
Available. With this change it leaves as soon as it finishes: its character
walks out of the room (or simply disappears), and its desk is free straight away.

## Choices I made (say if you want them different)

1. **Leaves at once, no walk-out animation.** The character disappears. A walk
   to the door would need a path through the office, which adds more work than
   the change is worth. Trade-off: it vanishes rather than leaving.
2. **The chime and the "All done" line still happen.** They happen when the
   helper finishes, so nothing is lost. The chat log keeps the line.
3. **The 10-minute rule goes for finished helpers only.** Busy helpers still stay
   up to 2 hours, so a crashed session can't hold a desk forever.

## Build steps

### 1. Server rule (test first)

File: `demo/src/app/api/helpers/route.ts`.

- A finished helper is left out of the list. Busy helpers keep their 2-hour
  limit.
- Route test: a finished helper is not in the response; a busy one is.
  (The demo has no test runner yet; check it by hand with `curl` and say so in the report,
  or add the test to `sdk/test` if the route logic moves to a file.)

### 2. Docs

File: `docs/helper-tracking.md`. Change "leaves 10 minutes later" to "leaves
as soon as it finishes". Keep the 2-hour note for busy helpers.

### 3. Check

- Build passes.
- In the browser with a fake busy record set to done: the character leaves
  within about 2 seconds (the poll), and its desk is free.

## Not in this plan

- A walk-out animation, or changing how long the chat log keeps lines.
