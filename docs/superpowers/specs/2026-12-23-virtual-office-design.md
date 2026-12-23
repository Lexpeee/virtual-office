# Virtual Office: design for your approval

## What we are making, and why

A small pixel-art office, like Gather, that you walk around in your web browser. It has desks, a meeting room and a park with a pond. It moves like Pokemon Emerald: square by square, with solid walls. We borrow the *feel* only; the art and the map are original.

This is the first step ("start with that"): get one person walking around a nice office before adding anything bigger. The office picture and map are already done, and so are the characters' animations.

## Goals

- Walk, run, jump and sit anywhere the floor allows.
- Walls, the pond and furniture stop you. Chairs and flowers do not.
- You are the red-sweater character, with a floating name tag saying **John**.
- The elder stands in the park as a coworker.
- A chat panel.

## Not doing now (non-goals)

- No other real people, server or accounts.
- No map or wall editor.
- No sound, video calls or phone touch controls.

## Things we must avoid (anti-goals)

- Typing in chat must never move your character.
- No blurry or stretched pixels.
- No borrowed Pokemon or Gather art.
- No big toolbox to learn just to run a small project.

## Limits (constraints)

- Runs in a desktop web browser, with a keyboard.
- Uses no extra downloaded libraries.
- You start it with a tiny local web server (one command). Double-clicking the file will not work.

## Ways we could build it

| Option | Good and bad | Choice |
|---|---|---|
| 1. Solo, plain browser code | Simple, nothing to install | **Chosen** |
| 2. Live multiplayer | Real coworkers, but needs a server and hosting | Later |
| 3. Solo with the Phaser game engine | Ready-made game tools, but more to learn; worth it only if this grows a lot | No |

## Decisions: how it plays

| Key | What happens |
|---|---|
| Arrows or WASD | Walk. A quick tap in a new direction only turns you (my proposal) |
| Shift + direction | Run |
| Space | Jump, facing the way you face |
| C | Sit on the floor, facing the same way. C again or walking stands you up |
| Enter, or click the chat box | Start typing |
| Enter while typing | Send your message |
| Esc | Back to walking |

You turn to face a direction even when something blocks you. While you type, no key moves, jumps or sits.

**My proposal for jump:** you hop on the spot. You do not move to the next square.

## Chat (my proposal)

The Enter and Esc keys above are part of this proposal.

- A panel at the side of the screen.
- Your message also appears in a speech bubble over your head for a few seconds.
- If you are within two squares of the elder, she replies with one of a few ready-made lines. She is not a real person or an AI.
- History is not saved. Refreshing the page clears it.

## Assumption to check

When you said "add walls", I took it to mean **walls that are part of the map**, not a tool for placing walls while you play.

## What the builder decides

How the code is organised inside each file, the panel's colours and fonts, the elder's lines, and small timing tweaks so movement feels right.

## How we will know it works

- [ ] You can reach the desk area, meeting room and park.
- [ ] Walls, desks and other furniture block you from every side, and so does the pond.
- [ ] You appear in front of or behind trees, desks and the elder correctly.
- [ ] Typing `wasd c space` in chat does not move, jump or sit your character.
- [ ] Your name tag stays visible at the edges of the map and window.
- [ ] Pixels stay sharp when the window is resized.

---

## Notes for the builder

### Files and ownership (three parallel builders)

| Builder | Owns |
|---|---|
| Engine: movement, collision, drawing | `app/engine.js` |
| Chat and name tags | `app/chat.js`, `app/chat.css` |
| Integration | `app/index.html`, `app/main.js`, `app/style.css` |

Plain ES modules. Run `python3 -m http.server 8000` from the project root and open `http://localhost:8000/app/`.

### Interfaces

```js
// engine.js
createEngine({ canvas, actors, onFrame }) -> Promise<{ setInputEnabled(bool), resize(width, height) }>
// actors: [{ id:'john', name:'John', sprite:'red-sweater', player:true },
//          { id:'elder', name:'Elder', sprite:'elder', tile:{x:8,y:14}, dir:'front' }]
// onFrame receives [{ id, name, tile:{x,y}, headX, headY }] every frame.
// headX/headY: CSS px relative to the canvas; the bottom-centre point of the name tag.

// chat.js
createChat({ panel, overlay, onSend(text), onFocusChange(focused) })
  -> { addMessage(name, text), showBubble(actorId, text), updateOverlays(actors) }
```

- `panel` and `overlay` are elements created by `index.html`; `overlay` sits exactly over the canvas.
- Tags and bubbles are HTML elements in `overlay`, owned by `chat.js`. The engine draws neither. Clamp both inside the overlay.
- `chat.js` handles Enter, Esc and click. Enter when not focused focuses the box; Enter while focused calls `onSend`, clears the box and keeps focus; empty messages are ignored. `setInputEnabled(false)` also clears held keys.
- The player starts at `spawn`, facing front. `main.js` passes the `onFrame` actors to `updateOverlays`, and calls `resize` with CSS pixels when the window changes.
- The page lives in `app/`, so assets load from `../models/...`.
- `main.js` passes `onFocusChange` to `setInputEnabled(!focused)`, adds sent messages, shows the bubble (4 s), and owns the elder's lines. Near means both x and y differ by at most 2 tiles; she replies after about 1 s.

### Assets (paths from the project root)

- `models/office/ground.png` (768x576, walls included), `objects.png`, `map.json`.
- `models/characters/<sprite>/animations/<sprite>-sheet.png` and `.json`.
- Do not use `preview.png`, the `*-48-sheet` files or `64x64/`. `preview.png` shows the intended look only.

### map.json

`{ tile:32, width:24, height:18, spawn:{x:7,y:6}, solid, kinds, objects }`

- `solid`: 18 strings of 24 characters; `solid[y][x] === "1"` blocks. Furniture and pond are already included.
- `kinds[name]`: `{sx, sw, sh, h, up, solid}`. Source rect is `(sx, 0, sw, sh)`; width in tiles is `sw/32`.
- `objects`: `{kind, x, y}`.
- The elder is not in the map. Make her tile solid at runtime.

### Drawing

- Object position `(x*32, y*32-up)`; sort key `(y+h)*32`, or `y*32` if `solid:false`.
- Character frames are 48x48, anchored by the feet: draw at `(px-8, py-17)`, where `(px,py)` is the tile's top-left, interpolated while moving. Sort key `py+32`. Characters win ties; objects that tie keep their `map.json` order. Draw a soft oval contact shadow under each character. See the mock-up code at the end of `models/office/draw.lua`.
- Name tag anchor in world pixels: `(px+16, py-15)`.
- Integer scale: `max(1, floor(min(viewW/384, viewH/288)))`. `imageSmoothingEnabled=false`, CSS `image-rendering: pixelated`. Camera follows the player in whole pixels, clamped to the map; centre the map if the view is larger.

### Animation

- Sheet JSON: `frames` is an array; `meta.frameTags` has inclusive `from`/`to`. Use each frame's `frame` rect (tags wrap across rows).
- Tags: `{idle,walk,run,jump,sit}-{front,back,left,right}`; down = front, up = back.
- Frame counts differ: run has 8 frames (red sweater) and 6 (elder). Never hard-code them.
- Use JSON durations for idle, sit and jump. Jump plays once; its lift is already in the art, so add no offset.
- Starting step times (tunable): walk 240 ms per tile, run 140 ms. Each tile plays half the walk/run tag, alternating halves; this replaces the JSON durations.

### Input

- Use `event.code`. The last direction pressed wins. A new direction released within 100 ms only turns.
- A step always finishes before turning, jumping or sitting. Space or C pressed mid-step is remembered (latest only) and happens when the step ends.
- Space or C during a jump, and Space while sitting, are ignored. After a jump, walking resumes if a direction is still held. Ignore key repeat for Space and C.
- Only a new direction press stands you up (then acts normally); a direction already held when C was pressed does not.
- `preventDefault` on arrows and Space in game mode. Ignore keys held with Cmd or Ctrl.
- Clear held keys on chat focus and on window blur.
- Render all chat and name text with `textContent`, never `innerHTML`.
