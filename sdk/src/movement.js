// Pure office rules: movement, collision, animation frames, draw order, camera. No DOM.
// Directions are named like the sprite tags: front = down, back = up.

export const TILE = 32;
export const WALK_MS = 240;
export const RUN_MS = 140;
export const TAP_MS = 100;

export const KEY_DIRS = {
  ArrowUp: 'back', KeyW: 'back',
  ArrowDown: 'front', KeyS: 'front',
  ArrowLeft: 'left', KeyA: 'left',
  ArrowRight: 'right', KeyD: 'right',
};
const DELTA = { back: [0, -1], front: [0, 1], left: [-1, 0], right: [1, 0] };

export function createBlocker(map, actorTiles = []) {
  const taken = new Set(actorTiles.map((t) => `${t.x},${t.y}`));
  return (x, y) =>
    x < 0 || y < 0 || x >= map.width || y >= map.height ||
    map.solid[y][x] === '1' || taken.has(`${x},${y}`);
}

export function createMover({ tile, dir = 'front' }) {
  return {
    tile: { x: tile.x, y: tile.y },
    target: null,
    dir,
    mode: 'idle', // idle | step | jump | sit
    elapsed: 0, // time in the current mode, or facing the current way while idle
    duration: 0,
    running: false,
    half: 1, // which half of the walk/run tag this step plays; flips at every step
    shift: false,
    held: [], // key codes, newest last
    wait: 0, // what is left of the tap window
    turn: null, // direction pressed while busy, applied when the step or jump ends
    action: null, // 'jump' | 'sit' pressed mid-step
  };
}

function setMode(s, mode, duration = 0) {
  s.mode = mode;
  s.duration = duration;
  s.elapsed = 0;
}

function face(s, dir) {
  if (s.dir === dir) return;
  s.dir = dir;
  if (s.mode === 'idle') s.elapsed = 0;
}

// A fresh key press (never a repeat).
export function press(s, code) {
  const dir = KEY_DIRS[code];
  if (!dir) return;
  s.held = s.held.filter((c) => c !== code);
  s.held.push(code);
  s.wait = dir === s.dir ? 0 : TAP_MS;
  if (s.mode === 'sit') setMode(s, 'idle');
  if (s.mode === 'idle') face(s, dir);
  else s.turn = dir;
}

export function release(s, code) {
  const wasNewest = s.held.at(-1) === code;
  s.held = s.held.filter((c) => c !== code);
  // Falling back to an older held key is not a new press, so there is nothing to wait for.
  if (wasNewest && s.held.length) s.wait = 0;
}

export function jump(s) {
  if (s.mode === 'step') s.action = 'jump';
  else if (s.mode === 'idle') setMode(s, 'jump');
}

export function sit(s) {
  if (s.mode === 'step') s.action = 'sit';
  else if (s.mode === 'idle') setMode(s, 'sit');
  else if (s.mode === 'sit') setMode(s, 'idle');
}

export function clear(s) {
  s.held = [];
  s.wait = 0;
  s.turn = null;
  s.action = null;
  s.shift = false;
}

// A step or jump just ended: turn first, then do whatever was buffered.
function finish(s) {
  const code = s.held.at(-1);
  const action = s.action;
  setMode(s, 'idle');
  const dir = code ? KEY_DIRS[code] : s.turn;
  if (dir) face(s, dir);
  s.turn = null;
  s.action = null;
  if (action) setMode(s, action);
}

// env: { isBlocked(x, y), jumpMs(dir) }
export function update(s, ms, env) {
  let left = ms;
  for (;;) {
    if (s.mode === 'step' || s.mode === 'jump') {
      if (s.mode === 'jump') s.duration = env.jumpMs(s.dir);
      const used = Math.min(left, s.duration - s.elapsed);
      s.elapsed += used;
      s.wait = Math.max(0, s.wait - used);
      left -= used;
      if (s.elapsed < s.duration) return;
      if (s.mode === 'step') {
        s.tile = s.target;
        s.target = null;
      }
      finish(s);
      continue;
    }

    const code = s.mode === 'idle' ? s.held.at(-1) : null;
    if (code) {
      face(s, KEY_DIRS[code]);
      const used = Math.min(left, s.wait);
      s.wait -= used;
      s.elapsed += used;
      left -= used;
      const [dx, dy] = DELTA[s.dir];
      const target = { x: s.tile.x + dx, y: s.tile.y + dy };
      if (s.wait <= 0 && !env.isBlocked(target.x, target.y)) {
        s.target = target;
        s.running = s.shift;
        s.half ^= 1;
        setMode(s, 'step', s.running ? RUN_MS : WALK_MS);
        if (left > 0) continue;
        return;
      }
    } else {
      s.wait = Math.max(0, s.wait - left);
    }
    s.elapsed += left;
    return;
  }
}

// Position in tiles, interpolated during a step.
export function position(s) {
  if (s.mode !== 'step') return { x: s.tile.x, y: s.tile.y };
  const t = s.elapsed / s.duration;
  return {
    x: s.tile.x + (s.target.x - s.tile.x) * t,
    y: s.tile.y + (s.target.y - s.tile.y) * t,
  };
}

// A desk is two tiles wide; its chair sits below the left one. Ids follow map order.
export function desksOf(map) {
  return map.objects
    .filter((o) => o.kind.startsWith('desk'))
    .map(({ x, y }, desk) => ({ desk, x, y, seat: { x, y: y + 1 } }));
}

// The desk whose chair is on, or right next to, this tile.
export function deskNear(desks, tile) {
  const far = (d) => Math.abs(d.seat.x - tile.x) + Math.abs(d.seat.y - tile.y);
  return desks.filter((d) => far(d) <= 1).sort((a, b) => far(a) - far(b))[0] ?? null;
}

export function findTag(sheet, name) {
  const tag = sheet.meta.frameTags.find((t) => t.name === name);
  if (!tag) throw new Error(`Office SDK: sprite sheet has no "${name}" tag`);
  return tag;
}

export function tagDuration(sheet, name) {
  const { from, to } = findTag(sheet, name);
  let total = 0;
  for (let i = from; i <= to; i++) total += sheet.frames[i].duration;
  return total;
}

// Index into sheet.frames for what the mover is doing now.
export function animFrame(s, sheet) {
  const kind = s.mode === 'step' ? (s.running ? 'run' : 'walk') : s.mode;
  const name = `${kind}-${s.dir}`;
  const { from, to } = findTag(sheet, name);
  if (s.mode === 'step') {
    const half = Math.max(1, Math.floor((to - from + 1) / 2));
    const i = Math.min(half - 1, Math.floor((s.elapsed / s.duration) * half));
    return Math.min(to, from + s.half * half + i);
  }
  let t = s.mode === 'jump' ? s.elapsed : s.elapsed % tagDuration(sheet, name);
  for (let i = from; i < to; i++) {
    t -= sheet.frames[i].duration;
    if (t < 0) return i;
  }
  return to;
}

// Items are map objects {y (tiles), h, solid, n} or characters {char: true, py (pixels), n}.
const depth = (d) => (d.char ? d.py + TILE : (d.solid ? d.y + d.h : d.y) * TILE);

export function drawOrder(items) {
  return items.sort((a, b) => depth(a) - depth(b) || !!a.char - !!b.char || a.n - b.n);
}

// The largest zoom that shows the whole map, stepping in whole screen pixels so
// the art stays even. Never below 1, so small views stay readable and scroll.
export function scaleFor(viewW, viewH, mapW, mapH, dpr = 1) {
  return Math.max(1, Math.floor(Math.min(viewW / mapW, viewH / mapH) * dpr) / dpr);
}

// Camera position on one axis, in whole world pixels.
export function cameraAxis(centre, view, size) {
  if (view >= size) return -Math.floor((view - size) / 2);
  return Math.max(0, Math.min(size - view, Math.round(centre - view / 2)));
}
