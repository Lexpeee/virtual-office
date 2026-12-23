# Office SDK + Next.js test app: Implementation Plan

**Goal:** the solo office as a reusable package (`sdk/`), tried out in a Next.js app (`demo/`) in this folder.

**Spec:** `docs/superpowers/specs/2026-12-23-virtual-office-design.md`. Play rules, drawing, animation and input notes there apply unchanged. This plan **replaces** its "Files and ownership", "Interfaces" and "serve with python" notes. No portal integration.

## Global constraints

- `sdk/` is plain browser ES modules (`.js`), no dependencies, no TypeScript build. Types in `sdk/index.d.ts`.
- Importing the package must not touch `window`/`document` (Next.js renders on the server too).
- `destroy()` removes every listener, frame loop, timer and DOM node, also when called before loading finishes (React strict mode mounts twice).
- Keyboard works only while focus is inside the office box. The host page's keys and styles are untouched: listeners on the box, CSS classes prefixed `po-`.
- Chat and names use `textContent` only.
- Not a git repo: no commits, no `git init`.

## Files

| File | Owner |
|---|---|
| `sdk/src/engine.js`, `sdk/src/movement.js`, `sdk/test/movement.test.js` | Engine helper |
| `sdk/src/chat.js`, `sdk/src/styles.js`, `sdk/test/chat.test.js` | Chat helper |
| `sdk/src/index.js`, `sdk/index.d.ts`, `sdk/package.json`, `sdk/assets/`, root `package.json`, `demo/` | Main session |

## Interfaces

```js
// sdk/src/engine.js
createEngine({ canvas, keyTarget, assetBaseUrl, actors, onFrame })
  -> Promise<{ setInputEnabled(bool), resize(cssWidth, cssHeight), destroy() }>
// actors: [{ id, name, sprite:'red-sweater', player:true },
//          { id, name, sprite:'elder', tile:{x,y}, dir:'front' }]
// onFrame(list) every frame: [{ id, name, tile:{x,y}, headX, headY }]  headX/Y = CSS px in the canvas
// assets: `${assetBaseUrl}/office/{ground.png,objects.png,map.json}`,
//         `${assetBaseUrl}/characters/<sprite>-sheet.{png,json}`
// Key listeners on keyTarget (keydown bubbles from children); clear held keys on
// keyTarget focus leaving it, window blur, and setInputEnabled(false).

// sdk/src/movement.js: pure rules (turn, step, block, run, jump, sit, input buffering), no DOM.

// sdk/src/chat.js
createChat({ keyTarget, panel, overlay, onSend(text), onFocusChange(focused), onEscape() })
  -> { addMessage(name, text), showBubble(actorId, text), updateOverlays(actors), destroy() }
// Enter on keyTarget focuses the box; Enter in the box sends (trimmed, non-empty), keeps focus;
// Escape blurs then calls onEscape. Bubble lasts 4 s. Tags/bubbles clamp inside overlay.

// sdk/src/styles.js
export const css  // string; all selectors start with .po-
// DOM made by index.js: .po-office(tabindex=0) > .po-stage(canvas.po-canvas, .po-overlay) + .po-panel

// sdk/src/index.js
createOffice(container, { assetBaseUrl='/office', user={name:'John',sprite:'red-sweater'}, onMessage(text) })
  -> { destroy(), ready: Promise<void>, say(actorId, text) }
```

## Tasks

- [ ] **1. Engine** (`node --test sdk/test`): tap turns without moving; wall/furniture/pond/elder tile blocks from all four sides; Shift runs; C sits, new direction stands; Space during jump ignored; input disabled ignores keys; object/character y-sort.
- [ ] **2. Chat:** empty/whitespace not sent; focus reports `onFocusChange`; Escape calls `onEscape`; text `<b>` shows literally; `destroy()` clears timers.
- [ ] **3. SDK shell + Next.js app:** `createOffice` joins 1 and 2, elder canned replies within 2 tiles after ~1 s; `demo/` renders it from a client component; `npm run build -w demo` passes.
- [ ] **4. Browser check:** walk, block, jump, sit, chat typing does not move, name tag, no console errors, remount leaves one office.

## Review Focus

- Destroy before assets load leaves nothing running.
- Clicking outside the office while holding an arrow stops the walk.
- A missing asset shows an error message in the box, not a blank one.
- Arrow keys/Space elsewhere on the host page still scroll and type.
- A very narrow container still shows the player.
