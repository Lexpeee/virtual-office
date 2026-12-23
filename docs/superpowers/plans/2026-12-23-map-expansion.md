# Bigger office: kitchen, computer room, TV lounge (plan for approval)

**Status:** waiting for your approval. Nothing here has been built.
Separate from the [helper chat plan](2026-12-23-helper-chat.md); either can go first.

## What you will get

```
+----------------+-----------+---------+
| Studio         | Meeting   | Kitchen |   existing rooms stay put;
| 5 desks, lounge| room      |  (new)  |   kitchen is added on the right
+-----  ---------+-----------+--    ---+
| Computer room  |      TV lounge      |   new floor
| (new, 4 desks)        (new)          |
+-----  -------------------------------+
| Park (moves down, and gets wider)    |
+--------------------------------------+
```

- Desks go from 5 to 9, so up to 9 helpers can sit (8 if you claim one).
- Your claimed desk stays yours.
- The TV is a still picture. It does not play anything.

## One trade-off

The map grows from 768×576 to 1024×832. In a window where the office area is
smaller than that, you no longer see the whole map at once: the view follows
you, as it does now when zoomed in. If you want everything visible on a small
screen, say so and I will add a further zoom-out step (the art gets small and
less sharp).

## Exact layout

32 × 26 tiles. `.` wood, `m` carpet, `k` kitchen tile (new), `#` wall.

| Rows | Contents |
|---|---|
| 0–1 | wall |
| 2–9 | studio and meeting room as now; kitchen floor at x 24–30. Door in column 23 at rows 6–7 |
| 10–11 | wall, openings at x 6–7 (studio) and x 26–27 (kitchen) |
| 12–17 | computer room x 1–13 (`.`), wall x 14 open at rows 14–15, TV lounge x 15–30 (`m`) |
| 18–19 | wall, opening at x 6–7 |
| 20–24 | park (old rows 12–16, moved down 8, extended to x 30) |
| 25 | wall |

New furniture (tile x, y):

| Room | Items |
|---|---|
| Kitchen | fridge (24,2); counter with sink and coffee machine, 4 wide (25,2); dining table 3×2 (26,5); chairs facing down (26–28,4) and up (26–28,7) |
| Computer room | desks at (2,13), (9,13), (2,16), (9,16), each with a chair one tile below; plants in free corners |
| TV lounge | TV 3 wide on the wall (21,12); sofa seen from behind, 3 wide (21,15); two plants; arcade-free, no other items |
| Park | existing trees, benches and flowers moved down 8; a few more trees on x 24–30 |

## Build steps

### 1. Art and map

File: `models/office/draw.lua`

- Set `W, H = 32, 26` and replace the layout with the table above.
- New floor `k`, new kinds `fridge`, `counter`, `dining`, `tv`, `sofa_back`.
  Desks and chairs reuse the existing art.
- Add the four desks **after** the existing five in the placement list, so desk
  numbers 0–4 keep their meaning.
- Shift the park by 8 rows, including its hand-placed pixel positions (lily pads,
  reeds, flowers), and check the windows, rugs and door frames.
- The script already fails if any floor tile cannot be reached.
- Run it, then copy `ground.png`, `objects.png`, `map.json` to `sdk/assets/office/`
  and to `demo/public/office/office/`.
- Look at `preview.png` and fix anything that looks wrong before going on.

### 2. Code that assumes the old map

- `sdk/src/index.js`: move the elder from (8,14) to (8,22).
- `sdk/test/movement.test.js`: expect 9 desks and the new elder position; desk 0
  stays at (2,3).
- `sdk/index.d.ts`: desks are numbered 0 to 8.
- `docs/helper-tracking.md`: nine desks.

### 3. Check

- `npm test` and `npm run build` pass.
- In the browser: walk into every new room, sit at a new desk and claim it,
  reload and confirm it is still yours, zoom in and out.
